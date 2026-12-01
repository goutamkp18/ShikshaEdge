-- ============================================================================
-- ShikshaEdge: Narrowly Scoped Teacher Analytics RLS & Indexes
-- Allows teachers to read student_profiles & student_attempts ONLY for students
-- actively enrolled in classrooms owned by auth.uid().
-- ============================================================================

CREATE OR REPLACE FUNCTION public.is_teacher_of_student(p_student_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
      FROM public.classroom_students cs
      JOIN public.classrooms c ON c.id = cs.classroom_id
     WHERE cs.student_id = p_student_id
       AND cs.status = 'active'
       AND c.teacher_id = auth.uid()
       AND c.deleted_at IS NULL
  );
$$;

CREATE INDEX IF NOT EXISTS idx_student_attempts_student_created
  ON public.student_attempts (student_id, created_at DESC);

ALTER TABLE public.student_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student_profiles ENABLE ROW LEVEL SECURITY;

GRANT SELECT ON public.student_attempts TO authenticated;
GRANT SELECT ON public.student_profiles TO authenticated;

DROP POLICY IF EXISTS student_attempts_teacher_read ON public.student_attempts;
CREATE POLICY student_attempts_teacher_read ON public.student_attempts
  FOR SELECT
  TO authenticated
  USING (
    public.is_owner_of_student(student_id)
    OR public.is_teacher_of_student(student_id)
    OR public.is_approved_admin()
  );

DROP POLICY IF EXISTS student_profiles_teacher_read ON public.student_profiles;
CREATE POLICY student_profiles_teacher_read ON public.student_profiles
  FOR SELECT
  TO authenticated
  USING (
    public.is_owner_of_student(id)
    OR public.is_teacher_of_student(id)
    OR EXISTS (
      SELECT 1
        FROM public.classroom_join_requests jr
        JOIN public.classrooms c ON c.id = jr.classroom_id
       WHERE jr.student_id = student_profiles.id
         AND c.teacher_id = auth.uid()
    )
    OR public.is_approved_admin()
  );
