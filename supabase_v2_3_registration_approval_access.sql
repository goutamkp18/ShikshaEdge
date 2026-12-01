-- ==============================================================================
-- ShikshaEdge 2.3 — Student Registration, Teacher Approval & Resource Access Control
-- ==============================================================================
-- Non-destructive migration:
--   * Preserves all existing student_profiles, classrooms, classroom_students,
--     student_attempts, content_bundles, audio_bundles, and storage objects.
--   * Extends student_profiles with school/phone metadata.
--   * Adds classroom_join_requests with strict RLS + atomic SECURITY DEFINER RPCs.
--   * Enforces backend resource access control on content_bundles, audio_bundles,
--     and curriculum-bundles Storage objects for approved students only.
-- ==============================================================================

-- 1. Enable pgcrypto for server-side bcrypt password hashing
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 2. Extend public.student_profiles safely (phone_number is contact info only; siblings may share)
ALTER TABLE public.student_profiles
  ADD COLUMN IF NOT EXISTS username TEXT;

ALTER TABLE public.student_profiles
  ADD COLUMN IF NOT EXISTS phone_number TEXT;

ALTER TABLE public.student_profiles
  ADD COLUMN IF NOT EXISTS school_name TEXT;

ALTER TABLE public.student_profiles
  ADD COLUMN IF NOT EXISTS school_address TEXT;

ALTER TABLE public.student_profiles
  ADD COLUMN IF NOT EXISTS district TEXT;

ALTER TABLE public.student_profiles
  ADD COLUMN IF NOT EXISTS state TEXT;

ALTER TABLE public.student_profiles
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

DROP INDEX IF EXISTS public.uq_student_profiles_phone_number;

CREATE UNIQUE INDEX IF NOT EXISTS uq_student_profiles_username_lower
  ON public.student_profiles (lower(username))
  WHERE username IS NOT NULL AND username <> '';

-- 2b. Private server-side credential store (never readable by anon, students, or teachers)
CREATE TABLE IF NOT EXISTS public.student_credentials (
  student_id UUID PRIMARY KEY REFERENCES public.student_profiles(id) ON DELETE CASCADE,
  username_lower TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  owner_id UUID NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

REVOKE ALL ON TABLE public.student_credentials FROM PUBLIC, anon, authenticated;
GRANT ALL ON TABLE public.student_credentials TO service_role;
ALTER TABLE public.student_credentials ENABLE ROW LEVEL SECURITY;

-- 2. Create public.classroom_join_requests
CREATE TABLE IF NOT EXISTS public.classroom_join_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID NOT NULL REFERENCES public.student_profiles(id) ON DELETE CASCADE,
  classroom_id UUID NOT NULL REFERENCES public.classrooms(id) ON DELETE CASCADE,
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'approved', 'rejected', 'cancelled')),
  requested_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  reviewed_at TIMESTAMPTZ,
  reviewed_by UUID REFERENCES auth.users(id),
  rejection_reason TEXT
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_classroom_join_requests_pending
  ON public.classroom_join_requests (student_id, classroom_id)
  WHERE status = 'pending';

CREATE INDEX IF NOT EXISTS idx_classroom_join_requests_classroom_status
  ON public.classroom_join_requests (classroom_id, status, requested_at DESC);

CREATE INDEX IF NOT EXISTS idx_classroom_join_requests_student_requested
  ON public.classroom_join_requests (student_id, requested_at DESC);

REVOKE ALL ON TABLE public.classroom_join_requests FROM anon;
GRANT SELECT ON TABLE public.classroom_join_requests TO authenticated;
GRANT ALL ON TABLE public.classroom_join_requests TO service_role;

ALTER TABLE public.classroom_join_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Students read own join requests" ON public.classroom_join_requests;
CREATE POLICY "Students read own join requests"
  ON public.classroom_join_requests FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.student_profiles sp
      WHERE sp.id = classroom_join_requests.student_id
        AND sp.owner_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "Teachers read join requests for own classrooms" ON public.classroom_join_requests;
CREATE POLICY "Teachers read join requests for own classrooms"
  ON public.classroom_join_requests FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_join_requests.classroom_id
        AND c.teacher_id = auth.uid()
    )
  );

-- 3. Allow approved students to read their own classroom_students and classroom info
DROP POLICY IF EXISTS "Students read own memberships" ON public.classroom_students;
CREATE POLICY "Students read own memberships"
  ON public.classroom_students FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.student_profiles sp
      WHERE sp.id = classroom_students.student_id
        AND sp.owner_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "Approved students read their classrooms" ON public.classrooms;
CREATE POLICY "Approved students read their classrooms"
  ON public.classrooms FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.classroom_students cs
      JOIN public.student_profiles sp ON sp.id = cs.student_id
      WHERE cs.classroom_id = classrooms.id
        AND sp.owner_id = auth.uid()
    )
  );

-- 4. Helper: verify approved classroom membership for a user and academic class
CREATE OR REPLACE FUNCTION public.is_approved_student_for_class(
  p_uid UUID,
  p_class_id TEXT
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.student_profiles sp
    JOIN public.classroom_students cs ON cs.student_id = sp.id
    JOIN public.classrooms c ON c.id = cs.classroom_id
    WHERE sp.owner_id = p_uid
      AND sp.class_id = p_class_id
      AND c.class_id = p_class_id
      AND COALESCE(c.is_active, true) = true
  )
  OR EXISTS (
    SELECT 1
    FROM public.classrooms c
    WHERE c.teacher_id = p_uid
  );
$$;

REVOKE ALL ON FUNCTION public.is_approved_student_for_class(UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_approved_student_for_class(UUID, TEXT) TO authenticated, service_role;

-- 5. RPC: register_student_account (creates student profile + hashed credentials WITHOUT classroom membership)
CREATE OR REPLACE FUNCTION public.register_student_account(
  p_student_id UUID,
  p_username TEXT,
  p_password TEXT,
  p_name TEXT,
  p_phone_number TEXT,
  p_school_name TEXT,
  p_school_address TEXT,
  p_district TEXT,
  p_state TEXT,
  p_class_id TEXT,
  p_preferred_language TEXT DEFAULT 'en',
  p_avatar_id TEXT DEFAULT 'avatar_owl'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_lang TEXT;
  v_uname TEXT;
  v_uname_lower TEXT;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Authentication session required.');
  END IF;

  v_uname := trim(coalesce(p_username, ''));
  v_uname_lower := lower(v_uname);
  IF v_uname !~ '^[A-Za-z0-9_.]{3,30}$' THEN
    RETURN jsonb_build_object(
      'success', false,
      'error_message', 'Username must be 3–30 characters using letters, numbers, underscores, or dots.'
    );
  END IF;

  IF length(coalesce(p_password, '')) < 6 THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Password must be at least 6 characters.');
  END IF;

  IF p_class_id NOT IN ('class_3', 'class_4', 'class_5', 'class_6', 'class_7') THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Unsupported grade. Select Grades 3–7.');
  END IF;

  IF length(trim(coalesce(p_name, ''))) = 0
     OR length(trim(coalesce(p_phone_number, ''))) = 0
     OR length(trim(coalesce(p_school_name, ''))) = 0
     OR length(trim(coalesce(p_school_address, ''))) = 0
     OR length(trim(coalesce(p_district, ''))) = 0
     OR length(trim(coalesce(p_state, ''))) = 0 THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'All personal and school fields are required.');
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.student_credentials sc WHERE sc.username_lower = v_uname_lower
  ) OR EXISTS (
    SELECT 1 FROM public.student_profiles sp WHERE lower(sp.username) = v_uname_lower
  ) THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'This username is already taken. Please choose another.');
  END IF;

  v_lang := CASE WHEN p_preferred_language IN ('en', 'kn', 'hi') THEN p_preferred_language ELSE 'en' END;

  INSERT INTO public.student_profiles (
    id, owner_id, username, name, phone_number, school_name, school_address, district, state,
    class_id, preferred_language, avatar_id, classroom_code, created_at, last_active_at, updated_at
  ) VALUES (
    p_student_id,
    v_uid,
    v_uname,
    trim(p_name),
    trim(p_phone_number),
    trim(p_school_name),
    trim(p_school_address),
    trim(p_district),
    trim(p_state),
    p_class_id,
    v_lang,
    coalesce(nullif(trim(p_avatar_id), ''), 'avatar_owl'),
    NULL,
    now(),
    now(),
    now()
  );

  INSERT INTO public.student_credentials (
    student_id, username_lower, password_hash, owner_id, created_at, updated_at
  ) VALUES (
    p_student_id,
    v_uname_lower,
    crypt(p_password, gen_salt('bf', 10)),
    v_uid,
    now(),
    now()
  );

  RETURN jsonb_build_object(
    'success', true,
    'student_id', p_student_id,
    'username', v_uname,
    'class_id', p_class_id
  );
END;
$$;

REVOKE ALL ON FUNCTION public.register_student_account(UUID, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.register_student_account(UUID, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT) TO authenticated, service_role;

-- 5b. RPC: authenticate_student_username (verifies bcrypt hash server-side and binds current auth.uid())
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
  v_cred RECORD;
  v_profile RECORD;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Authentication session required.');
  END IF;

  v_uname_lower := lower(trim(coalesce(p_username, '')));
  IF v_uname_lower = '' OR coalesce(p_password, '') = '' THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Username and password are required.');
  END IF;

  SELECT student_id, password_hash
  INTO v_cred
  FROM public.student_credentials
  WHERE username_lower = v_uname_lower
  LIMIT 1;

  IF NOT FOUND OR v_cred.password_hash <> crypt(p_password, v_cred.password_hash) THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Invalid username or password.');
  END IF;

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

-- 6. RPC: submit_classroom_join_request
CREATE OR REPLACE FUNCTION public.submit_classroom_join_request(
  p_student_id UUID,
  p_code TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_norm_code TEXT;
  v_student RECORD;
  v_room RECORD;
  v_req_id UUID;
  v_req_at TIMESTAMPTZ;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Authentication required.');
  END IF;

  SELECT id, owner_id, class_id
  INTO v_student
  FROM public.student_profiles
  WHERE id = p_student_id AND owner_id = v_uid
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Student profile not found.');
  END IF;

  v_norm_code := upper(regexp_replace(coalesce(p_code, ''), '\s+', '', 'g'));
  IF length(v_norm_code) < 3 THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Invalid classroom code. Please check the code with your teacher.');
  END IF;

  SELECT id, name, class_id, section, code, is_active
  INTO v_room
  FROM public.classrooms
  WHERE upper(regexp_replace(code, '\s+', '', 'g')) = v_norm_code
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Invalid classroom code. Please check the code with your teacher.');
  END IF;

  IF COALESCE(v_room.is_active, true) = false THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'This classroom is not currently accepting join requests.');
  END IF;

  IF v_room.class_id <> v_student.class_id THEN
    RETURN jsonb_build_object(
      'success', false,
      'error_message', format(
        'This classroom is for %s, which does not match your registered grade (%s).',
        upper(replace(v_room.class_id, '_', ' ')),
        upper(replace(v_student.class_id, '_', ' '))
      )
    );
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.classroom_students
    WHERE classroom_id = v_room.id AND student_id = v_student.id
  ) THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'You are already an approved member of this classroom.');
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.classroom_join_requests
    WHERE student_id = v_student.id AND classroom_id = v_room.id AND status = 'pending'
  ) THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'A join request for this classroom is already pending teacher approval.');
  END IF;

  INSERT INTO public.classroom_join_requests (student_id, classroom_id, status)
  VALUES (v_student.id, v_room.id, 'pending')
  RETURNING id, requested_at INTO v_req_id, v_req_at;

  RETURN jsonb_build_object(
    'success', true,
    'request_id', v_req_id,
    'status', 'pending',
    'requested_at', v_req_at,
    'classroom_id', v_room.id,
    'classroom_name', v_room.name,
    'class_id', v_room.class_id,
    'section', v_room.section,
    'code', v_room.code
  );
END;
$$;

REVOKE ALL ON FUNCTION public.submit_classroom_join_request(UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.submit_classroom_join_request(UUID, TEXT) TO authenticated, service_role;

-- 7. RPC: cancel_classroom_join_request
CREATE OR REPLACE FUNCTION public.cancel_classroom_join_request(
  p_request_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_updated INT;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Authentication required.');
  END IF;

  UPDATE public.classroom_join_requests r
  SET status = 'cancelled',
      reviewed_at = now()
  FROM public.student_profiles sp
  WHERE r.id = p_request_id
    AND r.student_id = sp.id
    AND sp.owner_id = v_uid
    AND r.status = 'pending';

  GET DIAGNOSTICS v_updated = ROW_COUNT;
  IF v_updated = 0 THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Pending request not found or already reviewed.');
  END IF;

  RETURN jsonb_build_object('success', true, 'request_id', p_request_id, 'status', 'cancelled');
END;
$$;

REVOKE ALL ON FUNCTION public.cancel_classroom_join_request(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.cancel_classroom_join_request(UUID) TO authenticated, service_role;

-- 8. RPC: get_student_enrollment_state
CREATE OR REPLACE FUNCTION public.get_student_enrollment_state(
  p_student_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_approved JSONB;
  v_latest_req JSONB;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Authentication required.');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.student_profiles
    WHERE id = p_student_id AND owner_id = v_uid
  ) THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Student profile not found.');
  END IF;

  SELECT jsonb_build_object(
    'classroom_id', c.id,
    'classroom_name', c.name,
    'class_id', c.class_id,
    'section', c.section,
    'code', c.code
  )
  INTO v_approved
  FROM public.classroom_students cs
  JOIN public.classrooms c ON c.id = cs.classroom_id
  WHERE cs.student_id = p_student_id
    AND COALESCE(c.is_active, true) = true
  LIMIT 1;

  SELECT jsonb_build_object(
    'request_id', r.id,
    'classroom_id', r.classroom_id,
    'classroom_name', c.name,
    'class_id', c.class_id,
    'section', c.section,
    'code', c.code,
    'status', r.status,
    'requested_at', r.requested_at,
    'reviewed_at', r.reviewed_at,
    'rejection_reason', r.rejection_reason
  )
  INTO v_latest_req
  FROM public.classroom_join_requests r
  JOIN public.classrooms c ON c.id = r.classroom_id
  WHERE r.student_id = p_student_id
  ORDER BY r.requested_at DESC
  LIMIT 1;

  RETURN jsonb_build_object(
    'success', true,
    'approved_classroom', v_approved,
    'latest_request', v_latest_req
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_student_enrollment_state(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_student_enrollment_state(UUID) TO authenticated, service_role;

-- 9. RPC: get_teacher_join_requests (for teacher dashboard)
CREATE OR REPLACE FUNCTION public.get_teacher_join_requests(
  p_status TEXT DEFAULT 'pending'
)
RETURNS TABLE (
  request_id UUID,
  student_id UUID,
  student_name TEXT,
  phone_number TEXT,
  school_name TEXT,
  school_address TEXT,
  district TEXT,
  state TEXT,
  class_id TEXT,
  classroom_id UUID,
  classroom_name TEXT,
  classroom_section TEXT,
  classroom_code TEXT,
  status TEXT,
  requested_at TIMESTAMPTZ,
  reviewed_at TIMESTAMPTZ,
  rejection_reason TEXT
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    r.id AS request_id,
    sp.id AS student_id,
    sp.name AS student_name,
    sp.phone_number,
    sp.school_name,
    sp.school_address,
    sp.district,
    sp.state,
    sp.class_id,
    c.id AS classroom_id,
    c.name AS classroom_name,
    c.section AS classroom_section,
    c.code AS classroom_code,
    r.status,
    r.requested_at,
    r.reviewed_at,
    r.rejection_reason
  FROM public.classroom_join_requests r
  JOIN public.classrooms c ON c.id = r.classroom_id
  JOIN public.student_profiles sp ON sp.id = r.student_id
  WHERE c.teacher_id = auth.uid()
    AND (p_status IS NULL OR r.status = p_status)
  ORDER BY r.requested_at DESC;
$$;

REVOKE ALL ON FUNCTION public.get_teacher_join_requests(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_teacher_join_requests(TEXT) TO authenticated, service_role;

-- 10. RPC: review_classroom_join_request (atomic teacher accept / reject)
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
    c.code AS classroom_code,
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

-- 11. Backend Resource Access Control (approved students only)
DROP POLICY IF EXISTS "Students read published bundles" ON public.content_bundles;
CREATE POLICY "Approved students read published bundles"
  ON public.content_bundles FOR SELECT TO authenticated
  USING (
    status = 'published'
    AND public.is_approved_student_for_class(auth.uid(), class_id)
  );

DROP POLICY IF EXISTS "Authenticated users read published audio bundles" ON public.audio_bundles;
CREATE POLICY "Approved students read published audio bundles"
  ON public.audio_bundles FOR SELECT TO authenticated
  USING (
    status = 'published'
    AND public.is_approved_student_for_class(auth.uid(), class_id)
  );

DROP POLICY IF EXISTS "Authenticated users read curriculum bundles" ON storage.objects;
CREATE POLICY "Approved students read curriculum bundles"
  ON storage.objects
  FOR SELECT
  TO authenticated
  USING (
    bucket_id = 'curriculum-bundles'
    AND (
      (name LIKE 'class_03/%' AND public.is_approved_student_for_class(auth.uid(), 'class_3'))
      OR (name LIKE 'class_04/%' AND public.is_approved_student_for_class(auth.uid(), 'class_4'))
      OR (name LIKE 'class_05/%' AND public.is_approved_student_for_class(auth.uid(), 'class_5'))
      OR (name LIKE 'class_06/%' AND public.is_approved_student_for_class(auth.uid(), 'class_6'))
      OR (name LIKE 'class_07/%' AND public.is_approved_student_for_class(auth.uid(), 'class_7'))
    )
  );

-- 12. Enable Realtime updates for join requests and memberships
DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.classroom_join_requests;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.classroom_students;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
