-- ============================================================================
-- ShikshaEdge: Classroom Discovery, Join Requests & Strict Validation
-- Compatible with Teacher+Admin App & separate Student App (ckvjmsctfuzhykxxjqbh)
-- ============================================================================

-- 1. Align classrooms table columns for both Teacher and Student apps
ALTER TABLE public.classrooms
  ADD COLUMN IF NOT EXISTS school_id uuid REFERENCES public.schools(id),
  ADD COLUMN IF NOT EXISTS school_name text,
  ADD COLUMN IF NOT EXISTS teacher_name text,
  ADD COLUMN IF NOT EXISTS subject text,
  ADD COLUMN IF NOT EXISTS code text,
  ADD COLUMN IF NOT EXISTS classroom_code text,
  ADD COLUMN IF NOT EXISTS class_id text,
  ADD COLUMN IF NOT EXISTS grade integer,
  ADD COLUMN IF NOT EXISTS is_active boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'active';

-- Backfill any existing rows so both conventions stay populated
UPDATE public.classrooms c
SET
  code = COALESCE(c.code, c.classroom_code),
  classroom_code = COALESCE(c.classroom_code, c.code),
  class_id = COALESCE(c.class_id, CASE WHEN c.grade IS NOT NULL THEN 'class_' || c.grade::text ELSE NULL END),
  grade = COALESCE(
    c.grade,
    CASE
      WHEN c.class_id ~ '^class_[3-8]$' THEN substring(c.class_id from 7)::integer
      ELSE NULL
    END
  ),
  is_active = CASE WHEN c.deleted_at IS NOT NULL THEN false ELSE COALESCE(c.is_active, c.status = 'active') END,
  status = CASE WHEN COALESCE(c.is_active, true) AND c.deleted_at IS NULL THEN 'active' ELSE 'inactive' END,
  school_id = COALESCE(c.school_id, tp.school_id),
  school_name = COALESCE(c.school_name, tp.school_name),
  teacher_name = COALESCE(c.teacher_name, tp.full_name)
FROM public.teacher_profiles tp
WHERE tp.id = c.teacher_id;

-- Trigger to keep code/classroom_code, grade/class_id, and is_active/status synced
CREATE OR REPLACE FUNCTION public.sync_classroom_compat_fields()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_teacher record;
BEGIN
  NEW.classroom_code := UPPER(TRIM(COALESCE(NEW.classroom_code, NEW.code, '')));
  NEW.code := NEW.classroom_code;

  IF NEW.grade IS NULL AND NEW.class_id ~ '^class_[3-8]$' THEN
    NEW.grade := substring(NEW.class_id from 7)::integer;
  ELSIF NEW.grade IS NOT NULL AND NEW.grade BETWEEN 3 AND 8 THEN
    NEW.class_id := 'class_' || NEW.grade::text;
  END IF;

  IF NEW.deleted_at IS NOT NULL THEN
    NEW.is_active := false;
    NEW.status := 'archived';
  ELSIF NEW.is_active IS FALSE OR NEW.status = 'inactive' THEN
    NEW.is_active := false;
    NEW.status := 'inactive';
  ELSE
    NEW.is_active := true;
    NEW.status := 'active';
  END IF;

  IF NEW.school_id IS NULL OR NEW.school_name IS NULL OR NEW.teacher_name IS NULL THEN
    SELECT id, school_id, school_name, full_name
      INTO v_teacher
      FROM public.teacher_profiles
     WHERE id = NEW.teacher_id;

    IF FOUND THEN
      NEW.school_id := COALESCE(NEW.school_id, v_teacher.school_id);
      NEW.school_name := COALESCE(NEW.school_name, v_teacher.school_name);
      NEW.teacher_name := COALESCE(NEW.teacher_name, v_teacher.full_name);
    END IF;
  END IF;

  NEW.updated_at := COALESCE(NEW.updated_at, now());
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_classroom_compat_fields ON public.classrooms;
CREATE TRIGGER trg_sync_classroom_compat_fields
  BEFORE INSERT OR UPDATE ON public.classrooms
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_classroom_compat_fields();

-- 2. Join requests columns & idempotency support
ALTER TABLE public.classroom_join_requests
  ADD COLUMN IF NOT EXISTS operation_id text;

CREATE UNIQUE INDEX IF NOT EXISTS idx_join_requests_operation_id
  ON public.classroom_join_requests (operation_id)
  WHERE operation_id IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS idx_join_requests_unique_pending
  ON public.classroom_join_requests (classroom_id, student_id)
  WHERE status = 'pending';

-- 3. Grants & RLS policies for classrooms, classroom_students, classroom_join_requests
GRANT SELECT, INSERT, UPDATE, DELETE ON public.classrooms TO authenticated;
GRANT SELECT ON public.classroom_students TO authenticated;
GRANT SELECT ON public.classroom_join_requests TO authenticated;

ALTER TABLE public.classrooms ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.classroom_students ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.classroom_join_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS classrooms_teacher_manage ON public.classrooms;
CREATE POLICY classrooms_teacher_manage ON public.classrooms
  FOR ALL
  TO authenticated
  USING (
    teacher_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.teacher_profiles tp
      WHERE tp.id = auth.uid() AND tp.role = 'admin' AND tp.approval_status = 'approved'
    )
  )
  WITH CHECK (
    teacher_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.teacher_profiles tp
      WHERE tp.id = auth.uid() AND tp.role = 'admin' AND tp.approval_status = 'approved'
    )
  );

DROP POLICY IF EXISTS classrooms_student_discover ON public.classrooms;
CREATE POLICY classrooms_student_discover ON public.classrooms
  FOR SELECT
  TO authenticated
  USING (is_active = true AND deleted_at IS NULL);

-- Teachers may read approved enrollments for their own classrooms; mutations go through review_classroom_join_request
DROP POLICY IF EXISTS classroom_students_teacher_read ON public.classroom_students;
CREATE POLICY classroom_students_teacher_read ON public.classroom_students
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_students.classroom_id
        AND c.teacher_id = auth.uid()
    )
    OR EXISTS (
      SELECT 1 FROM public.student_profiles sp
      WHERE sp.id = classroom_students.student_id
        AND (sp.owner_id = auth.uid() OR sp.id = auth.uid())
    )
  );

-- 4. Classroom Discovery RPC for the Student App (school + grade matched)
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
    c.classroom_code,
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
    AND (
      (v_student.school_id IS NOT NULL AND COALESCE(c.school_id, tp.school_id) = v_student.school_id)
      OR (
        v_student.school_id IS NULL
        AND v_student.school_name IS NOT NULL
        AND LOWER(TRIM(COALESCE(c.school_name, tp.school_name, ''))) = LOWER(TRIM(v_student.school_name))
      )
    )
  ORDER BY c.created_at DESC;
END;
$$;

-- 5. Submit join request with strict school & grade validation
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

  IF v_student.school_id IS NOT NULL AND COALESCE(v_classroom.school_id, v_classroom.tp_school_id) IS NOT NULL THEN
    IF v_student.school_id <> COALESCE(v_classroom.school_id, v_classroom.tp_school_id) THEN
      RAISE EXCEPTION 'School mismatch: Student belongs to a different school.';
    END IF;
  ELSIF v_student.school_name IS NOT NULL AND COALESCE(v_classroom.school_name, v_classroom.tp_school_name) IS NOT NULL THEN
    IF LOWER(TRIM(v_student.school_name)) <> LOWER(TRIM(COALESCE(v_classroom.school_name, v_classroom.tp_school_name))) THEN
      RAISE EXCEPTION 'School mismatch: Student belongs to a different school.';
    END IF;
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

-- 6. Teacher Join Requests Fetch RPC
DROP FUNCTION IF EXISTS public.get_teacher_join_requests(text);
CREATE OR REPLACE FUNCTION public.get_teacher_join_requests(
  p_status text DEFAULT NULL
)
RETURNS TABLE (
  id uuid,
  request_id uuid,
  student_id uuid,
  classroom_id uuid,
  status text,
  requested_at timestamptz,
  reviewed_at timestamptz,
  reviewed_by uuid,
  rejection_reason text,
  operation_id text,
  student_name text,
  student_code text,
  phone_number text,
  student_grade integer,
  class_id text,
  school_name text,
  student_school text,
  classroom_name text,
  classroom_section text,
  classroom_code text,
  classroom_grade integer
)
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    jr.id,
    jr.id AS request_id,
    jr.student_id,
    jr.classroom_id,
    jr.status,
    jr.requested_at,
    jr.reviewed_at,
    jr.reviewed_by,
    jr.rejection_reason,
    jr.operation_id,
    COALESCE(sp.full_name, sp.name, 'Student') AS student_name,
    sp.student_code,
    sp.phone_number,
    COALESCE(
      sp.grade,
      CASE
        WHEN sp.class_id ~ '^class_[3-8]$' THEN substring(sp.class_id from 7)::integer
        ELSE NULL
      END
    ) AS student_grade,
    sp.class_id,
    COALESCE(s.name, sp.school_name) AS school_name,
    COALESCE(s.name, sp.school_name) AS student_school,
    c.name AS classroom_name,
    c.section AS classroom_section,
    COALESCE(c.classroom_code, c.code) AS classroom_code,
    COALESCE(
      c.grade,
      CASE
        WHEN c.class_id ~ '^class_[3-8]$' THEN substring(c.class_id from 7)::integer
        ELSE NULL
      END
    ) AS classroom_grade
  FROM public.classroom_join_requests jr
  JOIN public.classrooms c ON c.id = jr.classroom_id
  JOIN public.student_profiles sp ON sp.id = jr.student_id
  LEFT JOIN public.schools s ON s.id = sp.school_id
  WHERE c.teacher_id = auth.uid()
    AND (p_status IS NULL OR jr.status = p_status)
  ORDER BY jr.requested_at DESC;
$$;

-- 7. Teacher Approve / Reject Join Request RPC (with strict validation & idempotency)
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

  -- Idempotency: if this offline operation_id was already applied, return existing row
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

    IF v_student.school_id IS NOT NULL AND COALESCE(v_classroom.school_id, v_classroom.tp_school_id) IS NOT NULL THEN
      IF v_student.school_id <> COALESCE(v_classroom.school_id, v_classroom.tp_school_id) THEN
        RAISE EXCEPTION 'School validation failed: student school does not match classroom school.';
      END IF;
    ELSIF v_student.school_name IS NOT NULL AND COALESCE(v_classroom.school_name, v_classroom.tp_school_name) IS NOT NULL THEN
      IF LOWER(TRIM(v_student.school_name)) <> LOWER(TRIM(COALESCE(v_classroom.school_name, v_classroom.tp_school_name))) THEN
        RAISE EXCEPTION 'School validation failed: student school does not match classroom school.';
      END IF;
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

GRANT EXECUTE ON FUNCTION public.discover_classrooms_for_student(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_classroom_join_request(uuid, uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_teacher_join_requests(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.review_classroom_join_request(uuid, text, text, text) TO authenticated;
