-- ============================================================================
-- Improve school validation in discover_classrooms_for_student,
-- submit_classroom_join_request, and review_classroom_join_request:
-- 1. Match if school_id matches OR normalized school_name matches
--    (handles separate school_id rows or text-only school_name from Student app).
-- 2. Include both school names in the error message if they differ.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.schools_match(
  p_student_school_id uuid,
  p_student_school_name text,
  p_classroom_school_id uuid,
  p_classroom_school_name text
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_s_name text;
  v_c_name text;
BEGIN
  IF p_student_school_id IS NOT NULL AND p_classroom_school_id IS NOT NULL THEN
    IF p_student_school_id = p_classroom_school_id THEN
      RETURN true;
    END IF;
  END IF;

  SELECT COALESCE(
    NULLIF(TRIM(p_student_school_name), ''),
    (SELECT s.name FROM public.schools s WHERE s.id = p_student_school_id)
  ) INTO v_s_name;

  SELECT COALESCE(
    NULLIF(TRIM(p_classroom_school_name), ''),
    (SELECT s.name FROM public.schools s WHERE s.id = p_classroom_school_id)
  ) INTO v_c_name;

  IF v_s_name IS NULL OR v_c_name IS NULL THEN
    RETURN false;
  END IF;

  RETURN LOWER(REGEXP_REPLACE(TRIM(v_s_name), '\s+', ' ', 'g'))
       = LOWER(REGEXP_REPLACE(TRIM(v_c_name), '\s+', ' ', 'g'));
END;
$$;

DROP FUNCTION IF EXISTS public.discover_classrooms_for_student(uuid);
CREATE OR REPLACE FUNCTION public.discover_classrooms_for_student(
  p_student_id uuid DEFAULT NULL
)
RETURNS TABLE (
  classroom_id uuid,
  name text,
  subject text,
  grade integer,
  class_id text,
  section text,
  classroom_code text,
  teacher_id uuid,
  teacher_name text,
  school_id uuid,
  school_name text,
  is_active boolean,
  academic_year text
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_student record;
  v_student_grade integer;
BEGIN
  SELECT sp.id, sp.school_id, sp.school_name, sp.grade, sp.class_id
    INTO v_student
    FROM public.student_profiles sp
   WHERE (p_student_id IS NULL AND (sp.owner_id = auth.uid() OR sp.id = auth.uid()))
      OR (sp.id = p_student_id AND (sp.owner_id = auth.uid() OR sp.id = auth.uid()))
   LIMIT 1;

  IF NOT FOUND THEN
    RETURN;
  END IF;

  v_student_grade := COALESCE(
    v_student.grade,
    CASE
      WHEN v_student.class_id ~ '^class_[3-8]$' THEN substring(v_student.class_id from 7)::integer
      ELSE NULL
    END
  );

  RETURN QUERY
  SELECT
    c.id AS classroom_id,
    c.name,
    c.subject,
    c.grade,
    c.class_id,
    c.section,
    COALESCE(c.classroom_code, c.code) AS classroom_code,
    c.teacher_id,
    COALESCE(c.teacher_name, tp.full_name) AS teacher_name,
    COALESCE(c.school_id, tp.school_id) AS school_id,
    COALESCE(c.school_name, tp.school_name) AS school_name,
    c.is_active,
    c.academic_year
  FROM public.classrooms c
  LEFT JOIN public.teacher_profiles tp ON tp.id = c.teacher_id
  WHERE c.is_active = true
    AND c.deleted_at IS NULL
    AND v_student_grade IS NOT NULL
    AND c.grade = v_student_grade
    AND public.schools_match(
      v_student.school_id,
      v_student.school_name,
      COALESCE(c.school_id, tp.school_id),
      COALESCE(c.school_name, tp.school_name)
    )
  ORDER BY c.created_at DESC;
END;
$$;

DROP FUNCTION IF EXISTS public.submit_classroom_join_request(uuid, uuid, text);
CREATE OR REPLACE FUNCTION public.submit_classroom_join_request(
  p_student_id uuid,
  p_classroom_id uuid DEFAULT NULL,
  p_classroom_code text DEFAULT NULL
)
RETURNS public.classroom_join_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_student record;
  v_classroom record;
  v_student_grade integer;
  v_classroom_grade integer;
  v_existing public.classroom_join_requests;
  v_created public.classroom_join_requests;
BEGIN
  SELECT sp.*
    INTO v_student
    FROM public.student_profiles sp
   WHERE sp.id = p_student_id
     AND (sp.owner_id = auth.uid() OR sp.id = auth.uid());

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Student profile not found or unauthorized.';
  END IF;

  SELECT c.*, tp.school_id AS tp_school_id, tp.school_name AS tp_school_name
    INTO v_classroom
    FROM public.classrooms c
    LEFT JOIN public.teacher_profiles tp ON tp.id = c.teacher_id
   WHERE (
     (p_classroom_id IS NOT NULL AND c.id = p_classroom_id)
     OR (
       p_classroom_code IS NOT NULL
       AND UPPER(TRIM(COALESCE(c.classroom_code, c.code, ''))) = UPPER(TRIM(p_classroom_code))
     )
   )
   AND c.is_active = true
   AND c.deleted_at IS NULL
   LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active classroom not found for the provided ID or code.';
  END IF;

  v_student_grade := COALESCE(
    v_student.grade,
    CASE
      WHEN v_student.class_id ~ '^class_[3-8]$' THEN substring(v_student.class_id from 7)::integer
      ELSE NULL
    END
  );
  v_classroom_grade := COALESCE(
    v_classroom.grade,
    CASE
      WHEN v_classroom.class_id ~ '^class_[3-8]$' THEN substring(v_classroom.class_id from 7)::integer
      ELSE NULL
    END
  );

  IF v_student_grade IS NULL OR v_classroom_grade IS NULL OR v_student_grade <> v_classroom_grade THEN
    RAISE EXCEPTION 'Grade mismatch: Grade % student cannot join a Grade % classroom.',
      COALESCE(v_student_grade::text, 'unknown'),
      COALESCE(v_classroom_grade::text, 'unknown');
  END IF;

  IF NOT public.schools_match(
    v_student.school_id,
    v_student.school_name,
    COALESCE(v_classroom.school_id, v_classroom.tp_school_id),
    COALESCE(v_classroom.school_name, v_classroom.tp_school_name)
  ) THEN
    RAISE EXCEPTION 'School mismatch: student school (%) does not match classroom school (%).',
      COALESCE(v_student.school_name, v_student.school_id::text, 'none'),
      COALESCE(v_classroom.school_name, v_classroom.tp_school_name, 'none');
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.classroom_students cs
    WHERE cs.classroom_id = v_classroom.id
      AND cs.student_id = v_student.id
      AND cs.status = 'active'
  ) THEN
    RAISE EXCEPTION 'Student is already an approved member of this classroom.';
  END IF;

  SELECT *
    INTO v_existing
    FROM public.classroom_join_requests jr
   WHERE jr.classroom_id = v_classroom.id
     AND jr.student_id = v_student.id
     AND jr.status = 'pending'
   LIMIT 1;

  IF FOUND THEN
    RETURN v_existing;
  END IF;

  INSERT INTO public.classroom_join_requests (
    student_id,
    classroom_id,
    status,
    requested_at
  )
  VALUES (
    v_student.id,
    v_classroom.id,
    'pending',
    now()
  )
  RETURNING * INTO v_created;

  RETURN v_created;
END;
$$;

DROP FUNCTION IF EXISTS public.review_classroom_join_request(uuid, text, text);
DROP FUNCTION IF EXISTS public.review_classroom_join_request(uuid, text, text, text);
CREATE OR REPLACE FUNCTION public.review_classroom_join_request(
  p_request_id uuid,
  p_decision text,
  p_rejection_reason text DEFAULT NULL,
  p_operation_id text DEFAULT NULL
)
RETURNS public.classroom_join_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_req public.classroom_join_requests;
  v_classroom record;
  v_student record;
  v_student_grade integer;
  v_classroom_grade integer;
  v_is_admin boolean := false;
BEGIN
  IF p_decision NOT IN ('approved', 'rejected') THEN
    RAISE EXCEPTION 'Invalid decision: %. Must be approved or rejected.', p_decision;
  END IF;

  IF p_operation_id IS NOT NULL THEN
    SELECT *
      INTO v_req
      FROM public.classroom_join_requests
     WHERE operation_id = p_operation_id
     LIMIT 1;
    IF FOUND THEN
      RETURN v_req;
    END IF;
  END IF;

  SELECT *
    INTO v_req
    FROM public.classroom_join_requests
   WHERE id = p_request_id
   FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Join request not found.';
  END IF;

  SELECT c.*, tp.school_id AS tp_school_id, tp.school_name AS tp_school_name
    INTO v_classroom
    FROM public.classrooms c
    LEFT JOIN public.teacher_profiles tp ON tp.id = c.teacher_id
   WHERE c.id = v_req.classroom_id;

  SELECT EXISTS (
    SELECT 1 FROM public.teacher_profiles tp
    WHERE tp.id = auth.uid() AND tp.role = 'admin' AND tp.approval_status = 'approved'
  ) INTO v_is_admin;

  IF v_classroom.teacher_id <> auth.uid() AND NOT v_is_admin THEN
    RAISE EXCEPTION 'Unauthorized: You do not own this classroom.';
  END IF;

  IF v_req.status <> 'pending' THEN
    RAISE EXCEPTION 'Join request has already been processed (status: %).', v_req.status;
  END IF;

  IF p_decision = 'approved' THEN
    SELECT * INTO v_student FROM public.student_profiles WHERE id = v_req.student_id;

    v_student_grade := COALESCE(
      v_student.grade,
      CASE
        WHEN v_student.class_id ~ '^class_[3-8]$' THEN substring(v_student.class_id from 7)::integer
        ELSE NULL
      END
    );
    v_classroom_grade := COALESCE(
      v_classroom.grade,
      CASE
        WHEN v_classroom.class_id ~ '^class_[3-8]$' THEN substring(v_classroom.class_id from 7)::integer
        ELSE NULL
      END
    );

    IF v_student_grade IS NULL OR v_classroom_grade IS NULL OR v_student_grade <> v_classroom_grade THEN
      RAISE EXCEPTION 'Grade validation failed: student grade (%) does not match classroom grade (%).',
        v_student_grade, v_classroom_grade;
    END IF;

    IF NOT public.schools_match(
      v_student.school_id,
      v_student.school_name,
      COALESCE(v_classroom.school_id, v_classroom.tp_school_id),
      COALESCE(v_classroom.school_name, v_classroom.tp_school_name)
    ) THEN
      RAISE EXCEPTION 'School validation failed: student school (%) does not match classroom school (%).',
        COALESCE(v_student.school_name, v_student.school_id::text, 'none'),
        COALESCE(v_classroom.school_name, v_classroom.tp_school_name, 'none');
    END IF;

    INSERT INTO public.classroom_students (classroom_id, student_id, status, joined_at)
    VALUES (v_req.classroom_id, v_req.student_id, 'active', now())
    ON CONFLICT (classroom_id, student_id)
    DO UPDATE SET status = 'active';
  END IF;

  UPDATE public.classroom_join_requests
     SET status = p_decision,
         reviewed_at = now(),
         reviewed_by = auth.uid(),
         rejection_reason = CASE WHEN p_decision = 'rejected' THEN p_rejection_reason ELSE NULL END,
         operation_id = COALESCE(p_operation_id, operation_id)
   WHERE id = p_request_id
   RETURNING * INTO v_req;

  RETURN v_req;
END;
$$;

GRANT EXECUTE ON FUNCTION public.schools_match(uuid, text, uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.discover_classrooms_for_student(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_classroom_join_request(uuid, uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.review_classroom_join_request(uuid, text, text, text) TO authenticated;
