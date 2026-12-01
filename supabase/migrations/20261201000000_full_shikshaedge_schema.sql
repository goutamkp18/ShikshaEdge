-- Complete ShikshaEdge Database Schema (Standalone & Idempotent)
-- Creates all base tables, functions, triggers, RLS policies, and mobile offline-sync/QR/BKT extensions.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Shared updated_at trigger function
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public'
AS $function$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.bump_record_version()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public'
AS $function$
BEGIN
  NEW.version := COALESCE(OLD.version, 1) + 1;
  RETURN NEW;
END;
$function$;

-- 1. Schools
CREATE TABLE IF NOT EXISTS public.schools (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (length(TRIM(BOTH FROM name)) >= 2 AND length(TRIM(BOTH FROM name)) <= 200),
  normalized_name text GENERATED ALWAYS AS (lower(regexp_replace(TRIM(BOTH FROM name), '\s+', ' ', 'g'))) STORED,
  location text CHECK (location IS NULL OR length(location) <= 200),
  normalized_location text GENERATED ALWAYS AS (lower(coalesce(regexp_replace(TRIM(BOTH FROM location), '\s+', ' ', 'g'), ''))) STORED,
  district text CHECK (district IS NULL OR length(district) <= 100),
  state text CHECK (state IS NULL OR length(state) <= 100),
  school_type text CHECK (school_type IS NULL OR length(school_type) <= 60),
  contact_number text CHECK (contact_number IS NULL OR (length(TRIM(BOTH FROM contact_number)) >= 7 AND length(TRIM(BOTH FROM contact_number)) <= 20)),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.schools
  ADD COLUMN IF NOT EXISTS location text,
  ADD COLUMN IF NOT EXISTS district text,
  ADD COLUMN IF NOT EXISTS state text,
  ADD COLUMN IF NOT EXISTS school_type text,
  ADD COLUMN IF NOT EXISTS contact_number text;

CREATE UNIQUE INDEX IF NOT EXISTS idx_schools_normalized_name_location
  ON public.schools (normalized_name, normalized_location);

DROP TRIGGER IF EXISTS trg_schools_updated_at ON public.schools;
CREATE TRIGGER trg_schools_updated_at
  BEFORE UPDATE ON public.schools
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- 2. Teacher Profiles & Roles
CREATE TABLE IF NOT EXISTS public.teacher_profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL CHECK (length(TRIM(BOTH FROM full_name)) >= 2),
  email text NOT NULL UNIQUE,
  school_name text NOT NULL CHECK (length(TRIM(BOTH FROM school_name)) >= 2),
  school_location text CHECK (school_location IS NULL OR length(school_location) <= 200),
  contact_number text CHECK (contact_number IS NULL OR (length(TRIM(BOTH FROM contact_number)) >= 7 AND length(TRIM(BOTH FROM contact_number)) <= 20)),
  district text CHECK (district IS NULL OR length(district) <= 100),
  state text CHECK (state IS NULL OR length(state) <= 100),
  school_type text CHECK (school_type IS NULL OR length(school_type) <= 60),
  grades_taught integer[] CHECK (grades_taught IS NULL OR (cardinality(grades_taught) >= 1 AND grades_taught <@ ARRAY[3,4,5,6,7,8]::integer[])),
  school_id uuid REFERENCES public.schools(id) ON DELETE SET NULL,
  role text NOT NULL DEFAULT 'pending_teacher' CHECK (role IN ('pending_teacher', 'teacher', 'admin')),
  is_approved boolean NOT NULL DEFAULT false,
  approval_status text NOT NULL DEFAULT 'pending' CHECK (approval_status IN ('pending', 'approved', 'rejected', 'suspended')),
  approved_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  approved_at timestamptz,
  rejected_at timestamptz,
  rejection_reason text CHECK (rejection_reason IS NULL OR length(rejection_reason) <= 500),
  version integer NOT NULL DEFAULT 1,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.teacher_profiles
  ADD COLUMN IF NOT EXISTS school_location text,
  ADD COLUMN IF NOT EXISTS contact_number text,
  ADD COLUMN IF NOT EXISTS district text,
  ADD COLUMN IF NOT EXISTS state text,
  ADD COLUMN IF NOT EXISTS school_type text,
  ADD COLUMN IF NOT EXISTS grades_taught integer[],
  ADD COLUMN IF NOT EXISTS school_id uuid REFERENCES public.schools(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS role text NOT NULL DEFAULT 'pending_teacher',
  ADD COLUMN IF NOT EXISTS is_approved boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS approval_status text NOT NULL DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS approved_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS approved_at timestamptz,
  ADD COLUMN IF NOT EXISTS rejected_at timestamptz,
  ADD COLUMN IF NOT EXISTS rejection_reason text,
  ADD COLUMN IF NOT EXISTS version integer NOT NULL DEFAULT 1;

CREATE INDEX IF NOT EXISTS idx_teacher_profiles_approved_by ON public.teacher_profiles (approved_by);
CREATE INDEX IF NOT EXISTS idx_teacher_profiles_school_id ON public.teacher_profiles (school_id);
CREATE INDEX IF NOT EXISTS idx_teacher_profiles_approval_status ON public.teacher_profiles (approval_status);

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.teacher_profiles tp
    WHERE tp.id = (SELECT auth.uid())
      AND tp.role = 'admin'
      AND tp.is_approved = true
      AND tp.approval_status = 'approved'
  );
$function$;

CREATE OR REPLACE FUNCTION public.is_approved_teacher()
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.teacher_profiles tp
    WHERE tp.id = (SELECT auth.uid())
      AND tp.role IN ('teacher', 'admin')
      AND tp.is_approved = true
      AND tp.approval_status = 'approved'
  );
$function$;

CREATE OR REPLACE FUNCTION public.sync_teacher_school_link()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_school_id uuid;
  v_name text;
  v_loc text;
BEGIN
  v_name := NULLIF(TRIM(BOTH FROM COALESCE(NEW.school_name, '')), '');
  v_loc := NULLIF(TRIM(BOTH FROM COALESCE(NEW.school_location, '')), '');

  IF v_name IS NOT NULL AND length(v_name) >= 2 THEN
    INSERT INTO public.schools (name, location, district, state, school_type)
    VALUES (v_name, v_loc, NEW.district, NEW.state, NEW.school_type)
    ON CONFLICT (normalized_name, normalized_location)
    DO UPDATE SET
      district = COALESCE(EXCLUDED.district, public.schools.district),
      state = COALESCE(EXCLUDED.state, public.schools.state),
      school_type = COALESCE(EXCLUDED.school_type, public.schools.school_type),
      updated_at = now()
    RETURNING id INTO v_school_id;

    NEW.school_id := v_school_id;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    NEW.version := COALESCE(OLD.version, 1) + 1;
  END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.prevent_teacher_privilege_escalation()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  IF auth.uid() IS NOT NULL THEN
    IF NEW.role IS DISTINCT FROM OLD.role
       OR NEW.is_approved IS DISTINCT FROM OLD.is_approved
       OR NEW.approval_status IS DISTINCT FROM OLD.approval_status
       OR NEW.approved_by IS DISTINCT FROM OLD.approved_by
       OR NEW.approved_at IS DISTINCT FROM OLD.approved_at
       OR NEW.rejected_at IS DISTINCT FROM OLD.rejected_at
       OR NEW.rejection_reason IS DISTINCT FROM OLD.rejection_reason THEN
      IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'Unauthorized: teacher role and approval status can only be modified by an administrator.';
      END IF;
    END IF;
  END IF;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_teacher_profiles_updated_at ON public.teacher_profiles;
CREATE TRIGGER trg_teacher_profiles_updated_at
  BEFORE UPDATE ON public.teacher_profiles
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_teacher_profiles_sync_school ON public.teacher_profiles;
CREATE TRIGGER trg_teacher_profiles_sync_school
  BEFORE INSERT OR UPDATE ON public.teacher_profiles
  FOR EACH ROW EXECUTE FUNCTION public.sync_teacher_school_link();

DROP TRIGGER IF EXISTS trg_prevent_teacher_privilege_escalation ON public.teacher_profiles;
CREATE TRIGGER trg_prevent_teacher_privilege_escalation
  BEFORE UPDATE ON public.teacher_profiles
  FOR EACH ROW EXECUTE FUNCTION public.prevent_teacher_privilege_escalation();

ALTER TABLE public.schools ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teacher_profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins and affiliated users can view schools" ON public.schools;
CREATE POLICY "Admins and affiliated users can view schools"
  ON public.schools FOR SELECT TO authenticated
  USING (
    public.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.teacher_profiles tp
      WHERE tp.id = (SELECT auth.uid()) AND tp.school_id = schools.id
    )
  );

DROP POLICY IF EXISTS "Admins can manage schools" ON public.schools;
CREATE POLICY "Admins can manage schools"
  ON public.schools FOR ALL TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "Teachers can view own profile" ON public.teacher_profiles;
CREATE POLICY "Teachers can view own profile"
  ON public.teacher_profiles FOR SELECT TO authenticated
  USING ((id = (SELECT auth.uid())) OR public.is_admin());

DROP POLICY IF EXISTS "Teachers can update own basic profile" ON public.teacher_profiles;
CREATE POLICY "Teachers can update own basic profile"
  ON public.teacher_profiles FOR UPDATE TO authenticated
  USING (id = (SELECT auth.uid()))
  WITH CHECK (id = (SELECT auth.uid()));

-- 3. Classrooms (Grades 3-8)
CREATE TABLE IF NOT EXISTS public.classrooms (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  teacher_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  name text NOT NULL CHECK (length(TRIM(BOTH FROM name)) >= 2 AND length(TRIM(BOTH FROM name)) <= 100),
  grade integer NOT NULL CHECK (grade >= 3 AND grade <= 8),
  section text CHECK (section IS NULL OR length(TRIM(BOTH FROM section)) <= 20),
  academic_year text NOT NULL CHECK (length(TRIM(BOTH FROM academic_year)) >= 4 AND length(TRIM(BOTH FROM academic_year)) <= 20),
  description text CHECK (description IS NULL OR length(description) <= 500),
  classroom_code text NOT NULL UNIQUE,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'archived')),
  archived_at timestamptz,
  deleted_at timestamptz,
  version integer NOT NULL DEFAULT 1,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.classrooms
  ADD COLUMN IF NOT EXISTS teacher_id uuid REFERENCES auth.users(id) ON DELETE RESTRICT,
  ADD COLUMN IF NOT EXISTS name text,
  ADD COLUMN IF NOT EXISTS grade integer,
  ADD COLUMN IF NOT EXISTS section text,
  ADD COLUMN IF NOT EXISTS academic_year text,
  ADD COLUMN IF NOT EXISTS description text,
  ADD COLUMN IF NOT EXISTS classroom_code text,
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'active',
  ADD COLUMN IF NOT EXISTS archived_at timestamptz,
  ADD COLUMN IF NOT EXISTS deleted_at timestamptz,
  ADD COLUMN IF NOT EXISTS version integer NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS created_at timestamptz NOT NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();

CREATE INDEX IF NOT EXISTS idx_classrooms_teacher_id ON public.classrooms (teacher_id);
CREATE INDEX IF NOT EXISTS idx_classrooms_grade ON public.classrooms (grade);
CREATE INDEX IF NOT EXISTS idx_classrooms_status ON public.classrooms (status);

CREATE OR REPLACE FUNCTION public.generate_unique_classroom_code(p_grade integer)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'extensions'
AS $function$
DECLARE
  v_chars CONSTANT text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  v_suffix text;
  v_code text;
  v_bytes bytea;
  v_i integer;
  v_attempts integer := 0;
BEGIN
  IF p_grade IS NULL OR p_grade < 3 OR p_grade > 8 THEN
    RAISE EXCEPTION 'ShikshaEdge supports only Grades 3 through 8.';
  END IF;

  LOOP
    v_attempts := v_attempts + 1;
    IF v_attempts > 50 THEN
      RAISE EXCEPTION 'Unable to generate a unique classroom code.';
    END IF;

    v_bytes := extensions.gen_random_bytes(4);
    v_suffix := '';
    FOR v_i IN 0..3 LOOP
      v_suffix := v_suffix || substr(v_chars, (get_byte(v_bytes, v_i) % length(v_chars)) + 1, 1);
    END LOOP;

    v_code := 'SE-G' || p_grade::text || '-' || v_suffix;
    EXIT WHEN NOT EXISTS (SELECT 1 FROM public.classrooms WHERE classroom_code = v_code);
  END LOOP;

  RETURN v_code;
END;
$function$;

CREATE OR REPLACE FUNCTION public.ensure_classroom_code_on_insert()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  IF NEW.classroom_code IS NULL OR length(TRIM(BOTH FROM NEW.classroom_code)) = 0 THEN
    NEW.classroom_code := public.generate_unique_classroom_code(NEW.grade);
  ELSE
    NEW.classroom_code := upper(TRIM(BOTH FROM NEW.classroom_code));
  END IF;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.prevent_classroom_immutable_fields()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public'
AS $function$
BEGIN
  IF NEW.teacher_id IS DISTINCT FROM OLD.teacher_id THEN
    RAISE EXCEPTION 'Classroom ownership cannot be reassigned.';
  END IF;
  IF NEW.classroom_code IS DISTINCT FROM OLD.classroom_code THEN
    RAISE EXCEPTION 'Classroom code cannot be modified after creation.';
  END IF;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_classrooms_updated_at ON public.classrooms;
CREATE TRIGGER trg_classrooms_updated_at
  BEFORE UPDATE ON public.classrooms
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_classrooms_bump_version ON public.classrooms;
CREATE TRIGGER trg_classrooms_bump_version
  BEFORE UPDATE ON public.classrooms
  FOR EACH ROW EXECUTE FUNCTION public.bump_record_version();

DROP TRIGGER IF EXISTS trg_classrooms_ensure_code ON public.classrooms;
CREATE TRIGGER trg_classrooms_ensure_code
  BEFORE INSERT ON public.classrooms
  FOR EACH ROW EXECUTE FUNCTION public.ensure_classroom_code_on_insert();

DROP TRIGGER IF EXISTS trg_prevent_classroom_immutable_fields ON public.classrooms;
CREATE TRIGGER trg_prevent_classroom_immutable_fields
  BEFORE UPDATE ON public.classrooms
  FOR EACH ROW EXECUTE FUNCTION public.prevent_classroom_immutable_fields();

ALTER TABLE public.classrooms ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Teachers can view own classrooms" ON public.classrooms;
CREATE POLICY "Teachers can view own classrooms"
  ON public.classrooms FOR SELECT TO authenticated
  USING ((teacher_id = (SELECT auth.uid())) AND public.is_approved_teacher());

DROP POLICY IF EXISTS "Approved teachers can create own classrooms" ON public.classrooms;
CREATE POLICY "Approved teachers can create own classrooms"
  ON public.classrooms FOR INSERT TO authenticated
  WITH CHECK ((teacher_id = (SELECT auth.uid())) AND public.is_approved_teacher() AND grade >= 3 AND grade <= 8);

DROP POLICY IF EXISTS "Approved teachers can update own classrooms" ON public.classrooms;
CREATE POLICY "Approved teachers can update own classrooms"
  ON public.classrooms FOR UPDATE TO authenticated
  USING ((teacher_id = (SELECT auth.uid())) AND public.is_approved_teacher())
  WITH CHECK ((teacher_id = (SELECT auth.uid())) AND public.is_approved_teacher() AND grade >= 3 AND grade <= 8);

DROP POLICY IF EXISTS "Approved teachers can delete own empty classrooms" ON public.classrooms;
CREATE POLICY "Approved teachers can delete own empty classrooms"
  ON public.classrooms FOR DELETE TO authenticated
  USING ((teacher_id = (SELECT auth.uid())) AND public.is_approved_teacher());

-- 4. Student Profiles & Classroom Enrollments
CREATE TABLE IF NOT EXISTS public.student_profiles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  full_name text NOT NULL,
  grade integer CHECK (grade IS NULL OR (grade >= 3 AND grade <= 8)),
  student_code text,
  school_id uuid REFERENCES public.schools(id) ON DELETE SET NULL,
  created_by_teacher_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  version integer NOT NULL DEFAULT 1
);

ALTER TABLE public.student_profiles
  ADD COLUMN IF NOT EXISTS full_name text,
  ADD COLUMN IF NOT EXISTS grade integer,
  ADD COLUMN IF NOT EXISTS student_code text,
  ADD COLUMN IF NOT EXISTS school_id uuid REFERENCES public.schools(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS created_by_teacher_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS created_at timestamptz NOT NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS version integer NOT NULL DEFAULT 1;

CREATE UNIQUE INDEX IF NOT EXISTS idx_student_profiles_student_code
  ON public.student_profiles (student_code) WHERE student_code IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_student_profiles_created_by_teacher_id
  ON public.student_profiles (created_by_teacher_id);

CREATE OR REPLACE FUNCTION public.ensure_student_code_on_insert()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'extensions'
AS $function$
DECLARE
  v_chars CONSTANT text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  v_suffix text := '';
  v_bytes bytea;
  v_i integer;
  v_code text;
BEGIN
  IF NEW.student_code IS NULL OR length(TRIM(BOTH FROM NEW.student_code)) = 0 THEN
    LOOP
      v_bytes := extensions.gen_random_bytes(6);
      v_suffix := '';
      FOR v_i IN 0..5 LOOP
        v_suffix := v_suffix || substr(v_chars, (get_byte(v_bytes, v_i) % length(v_chars)) + 1, 1);
      END LOOP;
      v_code := 'STU-' || v_suffix;
      EXIT WHEN NOT EXISTS (SELECT 1 FROM public.student_profiles WHERE student_code = v_code);
    END LOOP;
    NEW.student_code := v_code;
  ELSE
    NEW.student_code := upper(TRIM(BOTH FROM NEW.student_code));
  END IF;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_student_profiles_updated_at ON public.student_profiles;
CREATE TRIGGER trg_student_profiles_updated_at
  BEFORE UPDATE ON public.student_profiles
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_student_profiles_bump_version ON public.student_profiles;
CREATE TRIGGER trg_student_profiles_bump_version
  BEFORE UPDATE ON public.student_profiles
  FOR EACH ROW EXECUTE FUNCTION public.bump_record_version();

DROP TRIGGER IF EXISTS trg_student_profiles_ensure_code ON public.student_profiles;
CREATE TRIGGER trg_student_profiles_ensure_code
  BEFORE INSERT ON public.student_profiles
  FOR EACH ROW EXECUTE FUNCTION public.ensure_student_code_on_insert();

CREATE TABLE IF NOT EXISTS public.classroom_students (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  classroom_id uuid NOT NULL REFERENCES public.classrooms(id) ON DELETE RESTRICT,
  student_id uuid NOT NULL REFERENCES public.student_profiles(id) ON DELETE RESTRICT,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'inactive')),
  enrolled_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  version integer NOT NULL DEFAULT 1,
  UNIQUE (classroom_id, student_id)
);

ALTER TABLE public.classroom_students
  ADD COLUMN IF NOT EXISTS classroom_id uuid REFERENCES public.classrooms(id) ON DELETE RESTRICT,
  ADD COLUMN IF NOT EXISTS student_id uuid REFERENCES public.student_profiles(id) ON DELETE RESTRICT,
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'active',
  ADD COLUMN IF NOT EXISTS enrolled_at timestamptz NOT NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS version integer NOT NULL DEFAULT 1;

CREATE INDEX IF NOT EXISTS idx_classroom_students_classroom_id ON public.classroom_students (classroom_id);
CREATE INDEX IF NOT EXISTS idx_classroom_students_student_id ON public.classroom_students (student_id);

DROP TRIGGER IF EXISTS trg_classroom_students_updated_at ON public.classroom_students;
CREATE TRIGGER trg_classroom_students_updated_at
  BEFORE UPDATE ON public.classroom_students
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_classroom_students_bump_version ON public.classroom_students;
CREATE TRIGGER trg_classroom_students_bump_version
  BEFORE UPDATE ON public.classroom_students
  FOR EACH ROW EXECUTE FUNCTION public.bump_record_version();

ALTER TABLE public.student_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.classroom_students ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Read student profiles for self or owning teacher" ON public.student_profiles;
CREATE POLICY "Read student profiles for self or owning teacher"
  ON public.student_profiles FOR SELECT TO authenticated
  USING (
    (id = (SELECT auth.uid()))
    OR (
      public.is_approved_teacher()
      AND (
        created_by_teacher_id = (SELECT auth.uid())
        OR EXISTS (
          SELECT 1 FROM public.classroom_students cs
          JOIN public.classrooms c ON c.id = cs.classroom_id
          WHERE cs.student_id = student_profiles.id AND c.teacher_id = (SELECT auth.uid())
        )
      )
    )
  );

DROP POLICY IF EXISTS "Approved teachers can create student profiles" ON public.student_profiles;
CREATE POLICY "Approved teachers can create student profiles"
  ON public.student_profiles FOR INSERT TO authenticated
  WITH CHECK (
    public.is_approved_teacher()
    AND created_by_teacher_id = (SELECT auth.uid())
    AND (grade IS NULL OR (grade >= 3 AND grade <= 8))
  );

DROP POLICY IF EXISTS "Approved teachers can update managed student profiles" ON public.student_profiles;
CREATE POLICY "Approved teachers can update managed student profiles"
  ON public.student_profiles FOR UPDATE TO authenticated
  USING (
    public.is_approved_teacher()
    AND (
      created_by_teacher_id = (SELECT auth.uid())
      OR EXISTS (
        SELECT 1 FROM public.classroom_students cs
        JOIN public.classrooms c ON c.id = cs.classroom_id
        WHERE cs.student_id = student_profiles.id AND c.teacher_id = (SELECT auth.uid())
      )
    )
  )
  WITH CHECK (public.is_approved_teacher() AND (grade IS NULL OR (grade >= 3 AND grade <= 8)));

DROP POLICY IF EXISTS "View classroom enrollments for self or owning teacher" ON public.classroom_students;
CREATE POLICY "View classroom enrollments for self or owning teacher"
  ON public.classroom_students FOR SELECT TO authenticated
  USING (
    (student_id = (SELECT auth.uid()))
    OR (
      public.is_approved_teacher()
      AND EXISTS (
        SELECT 1 FROM public.classrooms c
        WHERE c.id = classroom_students.classroom_id AND c.teacher_id = (SELECT auth.uid())
      )
    )
  );

DROP POLICY IF EXISTS "Owning teachers can insert classroom enrollments" ON public.classroom_students;
CREATE POLICY "Owning teachers can insert classroom enrollments"
  ON public.classroom_students FOR INSERT TO authenticated
  WITH CHECK (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_students.classroom_id AND c.teacher_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS "Owning teachers can update classroom enrollments" ON public.classroom_students;
CREATE POLICY "Owning teachers can update classroom enrollments"
  ON public.classroom_students FOR UPDATE TO authenticated
  USING (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_students.classroom_id AND c.teacher_id = (SELECT auth.uid())
    )
  )
  WITH CHECK (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_students.classroom_id AND c.teacher_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS "Owning teachers can delete classroom enrollments" ON public.classroom_students;
CREATE POLICY "Owning teachers can delete classroom enrollments"
  ON public.classroom_students FOR DELETE TO authenticated
  USING (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_students.classroom_id AND c.teacher_id = (SELECT auth.uid())
    )
  );

-- 5. Student Progress (Attempts, BKT Mastery, QR Transfers)
CREATE TABLE IF NOT EXISTS public.student_attempts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  classroom_id uuid REFERENCES public.classrooms(id) ON DELETE RESTRICT,
  student_id uuid NOT NULL REFERENCES public.student_profiles(id) ON DELETE RESTRICT,
  topic text,
  score numeric CHECK (score IS NULL OR (score >= 0 AND score <= 100)),
  is_correct boolean,
  attempted_at timestamptz NOT NULL DEFAULT now(),
  synced_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.student_attempts
  ADD COLUMN IF NOT EXISTS classroom_id uuid REFERENCES public.classrooms(id) ON DELETE RESTRICT,
  ADD COLUMN IF NOT EXISTS student_id uuid REFERENCES public.student_profiles(id) ON DELETE RESTRICT,
  ADD COLUMN IF NOT EXISTS topic text,
  ADD COLUMN IF NOT EXISTS score numeric,
  ADD COLUMN IF NOT EXISTS is_correct boolean,
  ADD COLUMN IF NOT EXISTS attempted_at timestamptz NOT NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS synced_at timestamptz NOT NULL DEFAULT now();

CREATE TABLE IF NOT EXISTS public.classroom_mastery (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  classroom_id uuid NOT NULL REFERENCES public.classrooms(id) ON DELETE RESTRICT,
  student_id uuid REFERENCES public.student_profiles(id) ON DELETE RESTRICT,
  mastery_score numeric NOT NULL CHECK (mastery_score >= 0 AND mastery_score <= 100),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.qr_transfers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  teacher_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  classroom_id uuid REFERENCES public.classrooms(id) ON DELETE SET NULL,
  student_id uuid REFERENCES public.student_profiles(id) ON DELETE SET NULL,
  student_name text NOT NULL CHECK (length(TRIM(BOTH FROM student_name)) >= 2),
  student_code text,
  grade integer CHECK (grade IS NULL OR (grade >= 3 AND grade <= 8)),
  bkt_mastery_score numeric(5,2) CHECK (bkt_mastery_score IS NULL OR (bkt_mastery_score >= 0 AND bkt_mastery_score <= 100)),
  topics_json jsonb NOT NULL DEFAULT '[]'::jsonb,
  payload_json jsonb NOT NULL DEFAULT '{}'::jsonb,
  checksum text,
  scanned_at timestamptz NOT NULL DEFAULT now(),
  synced_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.student_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.qr_transfers ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relname = 'classroom_mastery' AND c.relkind = 'r'
  ) THEN
    ALTER TABLE public.classroom_mastery ENABLE ROW LEVEL SECURITY;

    DROP POLICY IF EXISTS "Teachers can read mastery for own classrooms" ON public.classroom_mastery;
    CREATE POLICY "Teachers can read mastery for own classrooms"
      ON public.classroom_mastery FOR SELECT TO authenticated
      USING (
        public.is_approved_teacher()
        AND EXISTS (
          SELECT 1 FROM public.classrooms c
          WHERE c.id = classroom_mastery.classroom_id AND c.teacher_id = (SELECT auth.uid())
        )
      );

    DROP POLICY IF EXISTS "Teachers can upsert mastery for own classrooms" ON public.classroom_mastery;
    CREATE POLICY "Teachers can upsert mastery for own classrooms"
      ON public.classroom_mastery FOR INSERT TO authenticated
      WITH CHECK (
        public.is_approved_teacher()
        AND EXISTS (
          SELECT 1 FROM public.classrooms c
          WHERE c.id = classroom_mastery.classroom_id AND c.teacher_id = (SELECT auth.uid())
        )
      );
  END IF;
END $$;

DROP POLICY IF EXISTS "Read student attempts for self or owning teacher" ON public.student_attempts;
CREATE POLICY "Read student attempts for self or owning teacher"
  ON public.student_attempts FOR SELECT TO authenticated
  USING (
    (student_id = (SELECT auth.uid()))
    OR (
      public.is_approved_teacher()
      AND EXISTS (
        SELECT 1 FROM public.classrooms c
        WHERE c.id = student_attempts.classroom_id AND c.teacher_id = (SELECT auth.uid())
      )
    )
  );

DROP POLICY IF EXISTS "Teachers can insert student attempts for own classrooms" ON public.student_attempts;
CREATE POLICY "Teachers can insert student attempts for own classrooms"
  ON public.student_attempts FOR INSERT TO authenticated
  WITH CHECK (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = student_attempts.classroom_id AND c.teacher_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS "Teachers can view own qr transfers" ON public.qr_transfers;
CREATE POLICY "Teachers can view own qr transfers"
  ON public.qr_transfers FOR SELECT TO authenticated
  USING ((teacher_id = (SELECT auth.uid()) AND public.is_approved_teacher()) OR public.is_admin());

DROP POLICY IF EXISTS "Approved teachers can insert own qr transfers" ON public.qr_transfers;
CREATE POLICY "Approved teachers can insert own qr transfers"
  ON public.qr_transfers FOR INSERT TO authenticated
  WITH CHECK (teacher_id = (SELECT auth.uid()) AND public.is_approved_teacher());

-- 6. Approval Email Logs & Audit Logs
CREATE TABLE IF NOT EXISTS public.approval_email_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  teacher_id uuid NOT NULL UNIQUE REFERENCES public.teacher_profiles(id) ON DELETE CASCADE,
  recipient_email text NOT NULL,
  subject text NOT NULL,
  status text NOT NULL CHECK (status IN ('sending', 'sent', 'failed')),
  provider text NOT NULL DEFAULT 'resend',
  provider_message_id text,
  attempt_count integer NOT NULL DEFAULT 1 CHECK (attempt_count >= 1),
  error_message text,
  triggered_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  last_attempt_at timestamptz NOT NULL DEFAULT now(),
  sent_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

DROP TRIGGER IF EXISTS trg_approval_email_logs_updated_at ON public.approval_email_logs;
CREATE TRIGGER trg_approval_email_logs_updated_at
  BEFORE UPDATE ON public.approval_email_logs
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

ALTER TABLE public.approval_email_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can view approval email logs" ON public.approval_email_logs;
CREATE POLICY "Admins can view approval email logs"
  ON public.approval_email_logs FOR SELECT TO authenticated
  USING (public.is_admin());

CREATE TABLE IF NOT EXISTS public.audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  actor_role text,
  action text NOT NULL CHECK (length(TRIM(BOTH FROM action)) >= 2),
  entity_type text NOT NULL CHECK (length(TRIM(BOTH FROM entity_type)) >= 2),
  entity_id uuid,
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can view all audit logs" ON public.audit_logs;
CREATE POLICY "Admins can view all audit logs"
  ON public.audit_logs FOR SELECT TO authenticated
  USING (public.is_admin());

DROP POLICY IF EXISTS "Users can view own audit logs" ON public.audit_logs;
CREATE POLICY "Users can view own audit logs"
  ON public.audit_logs FOR SELECT TO authenticated
  USING (actor_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "Authenticated users can insert own audit logs" ON public.audit_logs;
CREATE POLICY "Authenticated users can insert own audit logs"
  ON public.audit_logs FOR INSERT TO authenticated
  WITH CHECK (actor_id = (SELECT auth.uid()));

-- 7. Admin RPCs & Email Claim Function
CREATE OR REPLACE FUNCTION public.admin_reject_teacher(p_teacher_id uuid, p_reason text DEFAULT NULL::text)
RETURNS teacher_profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_admin_id uuid := auth.uid();
  v_target public.teacher_profiles;
  v_updated public.teacher_profiles;
BEGIN
  IF v_admin_id IS NULL OR NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized: administrator privileges required.';
  END IF;

  SELECT * INTO v_target FROM public.teacher_profiles WHERE id = p_teacher_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Teacher profile not found.'; END IF;
  IF v_target.role = 'admin' THEN RAISE EXCEPTION 'Administrator accounts cannot be rejected.'; END IF;

  UPDATE public.teacher_profiles
  SET
    role = 'pending_teacher',
    is_approved = false,
    approval_status = 'rejected',
    approved_by = v_admin_id,
    rejected_at = now(),
    rejection_reason = NULLIF(trim(COALESCE(p_reason, '')), '')
  WHERE id = p_teacher_id
  RETURNING * INTO v_updated;

  INSERT INTO public.audit_logs (actor_id, actor_role, action, entity_type, entity_id, details)
  VALUES (v_admin_id, 'admin', 'teacher_rejected', 'teacher_profile', p_teacher_id,
    jsonb_build_object('reason', v_updated.rejection_reason, 'email', v_updated.email));

  RETURN v_updated;
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_set_teacher_suspension(p_teacher_id uuid, p_suspend boolean, p_reason text DEFAULT NULL::text)
RETURNS teacher_profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_admin_id uuid := auth.uid();
  v_target public.teacher_profiles;
  v_updated public.teacher_profiles;
BEGIN
  IF v_admin_id IS NULL OR NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized: administrator privileges required.';
  END IF;
  IF p_teacher_id = v_admin_id THEN
    RAISE EXCEPTION 'You cannot suspend your own administrator account.';
  END IF;

  SELECT * INTO v_target FROM public.teacher_profiles WHERE id = p_teacher_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Teacher profile not found.'; END IF;
  IF v_target.role = 'admin' THEN RAISE EXCEPTION 'Administrator accounts cannot be suspended.'; END IF;

  IF p_suspend THEN
    UPDATE public.teacher_profiles
    SET is_approved = false, approval_status = 'suspended', approved_by = v_admin_id,
        rejection_reason = NULLIF(trim(COALESCE(p_reason, '')), '')
    WHERE id = p_teacher_id RETURNING * INTO v_updated;
  ELSE
    UPDATE public.teacher_profiles
    SET role = 'teacher', is_approved = true, approval_status = 'approved',
        approved_by = v_admin_id, approved_at = COALESCE(approved_at, now()), rejection_reason = NULL
    WHERE id = p_teacher_id RETURNING * INTO v_updated;
  END IF;

  INSERT INTO public.audit_logs (actor_id, actor_role, action, entity_type, entity_id, details)
  VALUES (v_admin_id, 'admin', CASE WHEN p_suspend THEN 'teacher_suspended' ELSE 'teacher_reinstated' END,
    'teacher_profile', p_teacher_id, jsonb_build_object('reason', v_updated.rejection_reason, 'email', v_updated.email));

  RETURN v_updated;
END;
$function$;

CREATE OR REPLACE FUNCTION public.claim_approval_email_send(p_teacher_id uuid, p_recipient_email text, p_subject text, p_admin_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_existing public.approval_email_logs;
  v_claimed public.approval_email_logs;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Forbidden: internal service-role helper only.';
  END IF;

  INSERT INTO public.approval_email_logs (
    teacher_id, recipient_email, subject, status, provider, attempt_count, error_message, triggered_by, last_attempt_at
  )
  VALUES (
    p_teacher_id, p_recipient_email, p_subject, 'sending', 'resend', 1, NULL, p_admin_id, now()
  )
  ON CONFLICT (teacher_id) DO UPDATE
    SET
      recipient_email = EXCLUDED.recipient_email,
      subject = EXCLUDED.subject,
      status = 'sending',
      attempt_count = public.approval_email_logs.attempt_count + 1,
      error_message = NULL,
      triggered_by = p_admin_id,
      last_attempt_at = now()
    WHERE public.approval_email_logs.status = 'failed'
       OR (public.approval_email_logs.status = 'sending' AND public.approval_email_logs.last_attempt_at < now() - interval '2 minutes')
  RETURNING * INTO v_claimed;

  IF FOUND THEN
    RETURN jsonb_build_object('claimed', true, 'log', to_jsonb(v_claimed));
  END IF;

  SELECT * INTO v_existing FROM public.approval_email_logs WHERE teacher_id = p_teacher_id;
  RETURN jsonb_build_object('claimed', false, 'log', to_jsonb(v_existing));
END;
$function$;

REVOKE ALL ON FUNCTION public.claim_approval_email_send(uuid, text, text, uuid) FROM PUBLIC, anon, authenticated;

-- 8. Explicit Data API table privileges for authenticated users (enforced by RLS)
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT SELECT ON public.schools TO authenticated;
GRANT SELECT, UPDATE ON public.teacher_profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.classrooms TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.student_profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.classroom_students TO authenticated;
GRANT SELECT, INSERT ON public.student_attempts TO authenticated;
GRANT SELECT, INSERT ON public.qr_transfers TO authenticated;
GRANT SELECT ON public.approval_email_logs TO authenticated;
GRANT SELECT, INSERT ON public.audit_logs TO authenticated;
