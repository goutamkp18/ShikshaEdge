-- ==============================================================================
-- ShikshaEdge 2.3.1 — Incremental Security Patch
-- ==============================================================================
-- Safe, non-destructive incremental patch for live Supabase database:
--   1. Protects student_profiles immutable/server-managed fields (owner_id,
--      username, class_id, classroom_code, created_at) from direct client tampering.
--   2. Adds safe update_student_profile(...) RPC for permitted fields only.
--   3. Adds server-side brute-force rate limiting (5 attempts -> 15m lockout) and
--      uniform error responses on authenticate_student_username(...).
--   4. Preserves all existing students, teachers, classroom_students,
--      student_attempts, content_bundles, audio_bundles, and private Storage.
-- ==============================================================================

-- 1. Rate-limiting table for student username authentication (server-only)
CREATE TABLE IF NOT EXISTS public.student_auth_attempts (
  username_lower TEXT PRIMARY KEY,
  failed_attempts INTEGER NOT NULL DEFAULT 0,
  locked_until TIMESTAMPTZ,
  last_attempt_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

REVOKE ALL ON TABLE public.student_auth_attempts FROM PUBLIC, anon, authenticated;
GRANT ALL ON TABLE public.student_auth_attempts TO service_role;
ALTER TABLE public.student_auth_attempts ENABLE ROW LEVEL SECURITY;

-- 2. Trigger: prevent direct client modification of protected student_profiles fields
CREATE OR REPLACE FUNCTION public.protect_student_profile_fields()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_trusted BOOLEAN := (current_setting('shikshaedge.trusted_rpc', true) = 'on');
  v_role TEXT := coalesce(current_setting('request.jwt.claim.role', true), '');
BEGIN
  IF v_role = 'authenticated' AND NOT v_trusted THEN
    IF TG_OP = 'INSERT' THEN
      IF NEW.classroom_code IS NOT NULL AND length(trim(NEW.classroom_code)) > 0 THEN
        RAISE EXCEPTION 'Classroom membership cannot be self-assigned.'
          USING ERRCODE = '42501';
      END IF;
    ELSIF TG_OP = 'UPDATE' THEN
      IF NEW.owner_id IS DISTINCT FROM OLD.owner_id THEN
        RAISE EXCEPTION 'Account ownership cannot be modified directly.'
          USING ERRCODE = '42501';
      END IF;
      IF NEW.username IS DISTINCT FROM OLD.username THEN
        RAISE EXCEPTION 'Username cannot be modified directly.'
          USING ERRCODE = '42501';
      END IF;
      IF NEW.class_id IS DISTINCT FROM OLD.class_id THEN
        RAISE EXCEPTION 'Primary academic class cannot be modified directly by student.'
          USING ERRCODE = '42501';
      END IF;
      IF NEW.classroom_code IS DISTINCT FROM OLD.classroom_code THEN
        RAISE EXCEPTION 'Classroom code cannot be modified directly without teacher approval.'
          USING ERRCODE = '42501';
      END IF;
      IF NEW.created_at IS DISTINCT FROM OLD.created_at THEN
        RAISE EXCEPTION 'Creation timestamp is immutable.'
          USING ERRCODE = '42501';
      END IF;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_protect_student_profile_fields ON public.student_profiles;
CREATE TRIGGER trg_protect_student_profile_fields
  BEFORE INSERT OR UPDATE ON public.student_profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.protect_student_profile_fields();

-- 3. Safe RPC for editing permitted student contact/school/preference fields
CREATE OR REPLACE FUNCTION public.update_student_profile(
  p_student_id UUID,
  p_name TEXT,
  p_phone_number TEXT,
  p_school_name TEXT,
  p_school_address TEXT,
  p_district TEXT,
  p_state TEXT,
  p_preferred_language TEXT DEFAULT 'en',
  p_avatar_id TEXT DEFAULT 'avatar_owl'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_lang TEXT;
  v_updated INT;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Authentication required.');
  END IF;

  IF length(trim(coalesce(p_name, ''))) = 0 THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Full name is required.');
  END IF;

  v_lang := CASE WHEN p_preferred_language IN ('en', 'kn', 'hi') THEN p_preferred_language ELSE 'en' END;

  UPDATE public.student_profiles
  SET name = trim(p_name),
      phone_number = nullif(trim(coalesce(p_phone_number, '')), ''),
      school_name = nullif(trim(coalesce(p_school_name, '')), ''),
      school_address = nullif(trim(coalesce(p_school_address, '')), ''),
      district = nullif(trim(coalesce(p_district, '')), ''),
      state = nullif(trim(coalesce(p_state, '')), ''),
      preferred_language = v_lang,
      avatar_id = coalesce(nullif(trim(p_avatar_id), ''), avatar_id),
      last_active_at = now(),
      updated_at = now()
  WHERE id = p_student_id
    AND owner_id = v_uid;

  GET DIAGNOSTICS v_updated = ROW_COUNT;
  IF v_updated = 0 THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Student profile not found.');
  END IF;

  RETURN jsonb_build_object('success', true, 'student_id', p_student_id);
END;
$$;

REVOKE ALL ON FUNCTION public.update_student_profile(UUID, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_student_profile(UUID, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT) TO authenticated, service_role;

-- 4. Update authenticate_student_username with rate limiting & trusted_rpc flag
CREATE OR REPLACE FUNCTION public.authenticate_student_username(
  p_username TEXT,
  p_password TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_uname_lower TEXT;
  v_attempt RECORD;
  v_cred RECORD;
  v_profile RECORD;
  v_new_failures INT;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Authentication session required.');
  END IF;

  v_uname_lower := lower(trim(coalesce(p_username, '')));
  IF v_uname_lower = '' OR coalesce(p_password, '') = '' THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Username and password are required.');
  END IF;

  SELECT failed_attempts, locked_until
  INTO v_attempt
  FROM public.student_auth_attempts
  WHERE username_lower = v_uname_lower;

  IF FOUND AND v_attempt.locked_until IS NOT NULL AND v_attempt.locked_until > now() THEN
    RETURN jsonb_build_object(
      'success', false,
      'error_message', 'Too many failed login attempts. Please try again in 15 minutes.'
    );
  END IF;

  SELECT student_id, password_hash
  INTO v_cred
  FROM public.student_credentials
  WHERE username_lower = v_uname_lower
  LIMIT 1;

  IF NOT FOUND OR v_cred.password_hash <> crypt(p_password, v_cred.password_hash) THEN
    v_new_failures := coalesce(v_attempt.failed_attempts, 0) + 1;
    INSERT INTO public.student_auth_attempts (username_lower, failed_attempts, locked_until, last_attempt_at)
    VALUES (
      v_uname_lower,
      v_new_failures,
      CASE WHEN v_new_failures >= 5 THEN now() + interval '15 minutes' ELSE NULL END,
      now()
    )
    ON CONFLICT (username_lower) DO UPDATE SET
      failed_attempts = v_new_failures,
      locked_until = CASE WHEN v_new_failures >= 5 THEN now() + interval '15 minutes' ELSE NULL END,
      last_attempt_at = now();

    -- Uniform message prevents username enumeration
    RETURN jsonb_build_object('success', false, 'error_message', 'Invalid username or password.');
  END IF;

  DELETE FROM public.student_auth_attempts WHERE username_lower = v_uname_lower;

  PERFORM set_config('shikshaedge.trusted_rpc', 'on', true);

  UPDATE public.student_profiles
  SET owner_id = v_uid,
      last_active_at = now(),
      updated_at = now()
  WHERE id = v_cred.student_id
  RETURNING * INTO v_profile;

  UPDATE public.student_credentials
  SET owner_id = v_uid,
      updated_at = now()
  WHERE student_id = v_cred.student_id;

  RETURN jsonb_build_object(
    'success', true,
    'student', jsonb_build_object(
      'id', v_profile.id,
      'username', v_profile.username,
      'name', v_profile.name,
      'phone_number', v_profile.phone_number,
      'school_name', v_profile.school_name,
      'school_address', v_profile.school_address,
      'district', v_profile.district,
      'state', v_profile.state,
      'class_id', v_profile.class_id,
      'preferred_language', v_profile.preferred_language,
      'avatar_id', v_profile.avatar_id,
      'classroom_code', v_profile.classroom_code
    )
  );
END;
$$;

REVOKE ALL ON FUNCTION public.authenticate_student_username(TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.authenticate_student_username(TEXT, TEXT) TO authenticated, service_role;

-- 5. Update review_classroom_join_request to set trusted_rpc before updating classroom_code
CREATE OR REPLACE FUNCTION public.review_classroom_join_request(
  p_request_id UUID,
  p_decision TEXT,
  p_rejection_reason TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_req RECORD;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Authentication required.');
  END IF;

  IF p_decision NOT IN ('approved', 'rejected') THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Invalid decision.');
  END IF;

  SELECT
    r.id,
    r.student_id,
    r.classroom_id,
    r.status,
    c.teacher_id,
    c.class_id AS classroom_class_id,
    c.classroom_code AS classroom_code,
    c.is_active AS classroom_active,
    sp.class_id AS student_class_id
  INTO v_req
  FROM public.classroom_join_requests r
  JOIN public.classrooms c ON c.id = r.classroom_id
  JOIN public.student_profiles sp ON sp.id = r.student_id
  WHERE r.id = p_request_id
  FOR UPDATE OF r;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Join request not found.');
  END IF;

  IF v_req.teacher_id <> v_uid THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Not authorized to review this classroom request.');
  END IF;

  IF v_req.status <> 'pending' THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'This request has already been reviewed.');
  END IF;

  IF p_decision = 'approved' THEN
    IF COALESCE(v_req.classroom_active, true) = false THEN
      RETURN jsonb_build_object('success', false, 'error_message', 'Cannot approve request for an inactive classroom.');
    END IF;

    IF v_req.student_class_id <> v_req.classroom_class_id THEN
      RETURN jsonb_build_object('success', false, 'error_message', 'Student grade does not match classroom grade.');
    END IF;

    PERFORM set_config('shikshaedge.trusted_rpc', 'on', true);

    UPDATE public.classroom_join_requests
    SET status = 'approved',
        reviewed_at = now(),
        reviewed_by = v_uid,
        rejection_reason = NULL
    WHERE id = p_request_id;

    INSERT INTO public.classroom_students (classroom_id, student_id)
    VALUES (v_req.classroom_id, v_req.student_id)
    ON CONFLICT DO NOTHING;

    UPDATE public.student_profiles
    SET classroom_code = v_req.classroom_code,
        last_active_at = now(),
        updated_at = now()
    WHERE id = v_req.student_id;

    RETURN jsonb_build_object('success', true, 'request_id', p_request_id, 'status', 'approved');
  ELSE
    UPDATE public.classroom_join_requests
    SET status = 'rejected',
        reviewed_at = now(),
        reviewed_by = v_uid,
        rejection_reason = nullif(trim(coalesce(p_rejection_reason, '')), '')
    WHERE id = p_request_id;

    RETURN jsonb_build_object('success', true, 'request_id', p_request_id, 'status', 'rejected');
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.review_classroom_join_request(UUID, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.review_classroom_join_request(UUID, TEXT, TEXT) TO authenticated, service_role;

-- ==============================================================================
-- Rollback Strategy (if needed):
--   DROP TRIGGER IF EXISTS trg_protect_student_profile_fields ON public.student_profiles;
--   DROP FUNCTION IF EXISTS public.protect_student_profile_fields();
--   DROP FUNCTION IF EXISTS public.update_student_profile(UUID, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT);
--   DROP TABLE IF EXISTS public.student_auth_attempts;
-- ==============================================================================
