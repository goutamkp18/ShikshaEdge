-- ============================================================================
-- Fix Postgres 42P17: infinite recursion in RLS policies for classrooms
-- Drops any legacy cross-referencing policies on classrooms, classroom_students,
-- and classroom_join_requests, and replaces them with SECURITY DEFINER helpers.
-- ============================================================================

-- 1. SECURITY DEFINER helper functions (bypass RLS inside policy checks)
CREATE OR REPLACE FUNCTION public.is_approved_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
      FROM public.teacher_profiles tp
     WHERE tp.id = auth.uid()
       AND tp.role = 'admin'
       AND tp.approval_status = 'approved'
  );
$$;

CREATE OR REPLACE FUNCTION public.is_teacher_of_classroom(p_classroom_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
      FROM public.classrooms c
     WHERE c.id = p_classroom_id
       AND c.teacher_id = auth.uid()
  );
$$;

CREATE OR REPLACE FUNCTION public.is_owner_of_student(p_student_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
      FROM public.student_profiles sp
     WHERE sp.id = p_student_id
       AND (sp.owner_id = auth.uid() OR sp.id = auth.uid())
  );
$$;

-- 2. Drop ALL existing policies on classrooms, classroom_students, classroom_join_requests
DO $$
DECLARE
  pol record;
BEGIN
  FOR pol IN
    SELECT schemaname, tablename, policyname
      FROM pg_policies
     WHERE schemaname = 'public'
       AND tablename IN ('classrooms', 'classroom_students', 'classroom_join_requests')
  LOOP
    EXECUTE format(
      'DROP POLICY IF EXISTS %I ON %I.%I',
      pol.policyname,
      pol.schemaname,
      pol.tablename
    );
  END LOOP;
END $$;

-- 3. Recreate non-recursive policies
ALTER TABLE public.classrooms ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.classroom_students ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.classroom_join_requests ENABLE ROW LEVEL SECURITY;

CREATE POLICY classrooms_teacher_manage ON public.classrooms
  FOR ALL
  TO authenticated
  USING (teacher_id = auth.uid() OR public.is_approved_admin())
  WITH CHECK (teacher_id = auth.uid() OR public.is_approved_admin());

CREATE POLICY classrooms_student_discover ON public.classrooms
  FOR SELECT
  TO authenticated
  USING (is_active = true AND deleted_at IS NULL);

CREATE POLICY classroom_students_select ON public.classroom_students
  FOR SELECT
  TO authenticated
  USING (
    public.is_teacher_of_classroom(classroom_id)
    OR public.is_owner_of_student(student_id)
    OR public.is_approved_admin()
  );

CREATE POLICY join_requests_select ON public.classroom_join_requests
  FOR SELECT
  TO authenticated
  USING (
    public.is_teacher_of_classroom(classroom_id)
    OR public.is_owner_of_student(student_id)
    OR public.is_approved_admin()
  );

CREATE POLICY join_requests_student_insert ON public.classroom_join_requests
  FOR INSERT
  TO authenticated
  WITH CHECK (public.is_owner_of_student(student_id));

CREATE POLICY join_requests_update ON public.classroom_join_requests
  FOR UPDATE
  TO authenticated
  USING (
    public.is_teacher_of_classroom(classroom_id)
    OR public.is_owner_of_student(student_id)
    OR public.is_approved_admin()
  )
  WITH CHECK (
    public.is_teacher_of_classroom(classroom_id)
    OR public.is_owner_of_student(student_id)
    OR public.is_approved_admin()
  );
