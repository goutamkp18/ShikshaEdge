-- ShikshaEdge Mobile Offline-First, BKT Progress, QR Transfers & Schema Compatibility Migration
-- Safe and backwards-compatible with the existing ShikshaEdge Supabase backend.

-- 1. Schools table (normalized shared schools for multiple teachers)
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

CREATE UNIQUE INDEX IF NOT EXISTS idx_schools_normalized_name_location
  ON public.schools (normalized_name, normalized_location);

DROP TRIGGER IF EXISTS trg_schools_updated_at ON public.schools;
CREATE TRIGGER trg_schools_updated_at
  BEFORE UPDATE ON public.schools
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

ALTER TABLE public.schools ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins and affiliated users can view schools" ON public.schools;
CREATE POLICY "Admins and affiliated users can view schools"
  ON public.schools
  FOR SELECT
  TO authenticated
  USING (
    public.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.teacher_profiles tp
      WHERE tp.id = (SELECT auth.uid())
        AND tp.school_id = schools.id
    )
  );

DROP POLICY IF EXISTS "Admins can manage schools" ON public.schools;
CREATE POLICY "Admins can manage schools"
  ON public.schools
  FOR ALL
  TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 2. Extend teacher_profiles (backwards-compatible)
ALTER TABLE public.teacher_profiles
  ADD COLUMN IF NOT EXISTS contact_number text,
  ADD COLUMN IF NOT EXISTS district text,
  ADD COLUMN IF NOT EXISTS state text,
  ADD COLUMN IF NOT EXISTS school_type text,
  ADD COLUMN IF NOT EXISTS grades_taught integer[],
  ADD COLUMN IF NOT EXISTS school_id uuid REFERENCES public.schools(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS version integer NOT NULL DEFAULT 1;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'teacher_profiles_contact_number_check'
  ) THEN
    ALTER TABLE public.teacher_profiles
      ADD CONSTRAINT teacher_profiles_contact_number_check
      CHECK (contact_number IS NULL OR (length(TRIM(BOTH FROM contact_number)) >= 7 AND length(TRIM(BOTH FROM contact_number)) <= 20));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'teacher_profiles_grades_taught_check'
  ) THEN
    ALTER TABLE public.teacher_profiles
      ADD CONSTRAINT teacher_profiles_grades_taught_check
      CHECK (grades_taught IS NULL OR (cardinality(grades_taught) >= 1 AND grades_taught <@ ARRAY[3,4,5,6,7,8]::integer[]));
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_teacher_profiles_approved_by ON public.teacher_profiles (approved_by);
CREATE INDEX IF NOT EXISTS idx_teacher_profiles_school_id ON public.teacher_profiles (school_id);
CREATE INDEX IF NOT EXISTS idx_teacher_profiles_approval_status ON public.teacher_profiles (approval_status);
CREATE INDEX IF NOT EXISTS idx_approval_email_logs_triggered_by ON public.approval_email_logs (triggered_by);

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

DROP TRIGGER IF EXISTS trg_teacher_profiles_sync_school ON public.teacher_profiles;
CREATE TRIGGER trg_teacher_profiles_sync_school
  BEFORE INSERT OR UPDATE ON public.teacher_profiles
  FOR EACH ROW EXECUTE FUNCTION public.sync_teacher_school_link();

UPDATE public.teacher_profiles
SET school_name = school_name
WHERE school_id IS NULL AND school_name IS NOT NULL;

CREATE OR REPLACE FUNCTION public.handle_new_teacher_signup()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_school_name text;
  v_school_location text;
  v_contact_number text;
  v_district text;
  v_state text;
  v_school_type text;
  v_grades integer[];
BEGIN
  IF COALESCE(NEW.raw_user_meta_data ->> 'account_type', '') = 'teacher' THEN
    v_school_name := NULLIF(trim(COALESCE(NEW.raw_user_meta_data ->> 'school_name', '')), '');
    v_school_location := NULLIF(trim(COALESCE(NEW.raw_user_meta_data ->> 'school_location', '')), '');
    v_contact_number := NULLIF(trim(COALESCE(NEW.raw_user_meta_data ->> 'contact_number', '')), '');
    v_district := NULLIF(trim(COALESCE(NEW.raw_user_meta_data ->> 'district', '')), '');
    v_state := NULLIF(trim(COALESCE(NEW.raw_user_meta_data ->> 'state', '')), '');
    v_school_type := NULLIF(trim(COALESCE(NEW.raw_user_meta_data ->> 'school_type', '')), '');

    IF NEW.raw_user_meta_data ? 'grades_taught' AND jsonb_typeof(NEW.raw_user_meta_data -> 'grades_taught') = 'array' THEN
      SELECT array_agg(elem::integer)
      INTO v_grades
      FROM jsonb_array_elements_text(NEW.raw_user_meta_data -> 'grades_taught') AS elem
      WHERE elem ~ '^[3-8]$';
    END IF;

    IF v_school_name IS NULL OR length(v_school_name) < 2 THEN
      RAISE EXCEPTION 'School name is required for teacher registration.';
    END IF;

    INSERT INTO public.teacher_profiles (
      id,
      full_name,
      email,
      school_name,
      school_location,
      contact_number,
      district,
      state,
      school_type,
      grades_taught,
      role,
      is_approved,
      approval_status
    )
    VALUES (
      NEW.id,
      COALESCE(NULLIF(trim(NEW.raw_user_meta_data ->> 'full_name'), ''), split_part(NEW.email, '@', 1)),
      NEW.email,
      v_school_name,
      v_school_location,
      v_contact_number,
      v_district,
      v_state,
      v_school_type,
      v_grades,
      'teacher',
      false,
      'pending'
    )
    ON CONFLICT (id) DO NOTHING;
  END IF;
  RETURN NEW;
END;
$function$;

-- 3. Extend classrooms for offline sync & conflict detection
ALTER TABLE public.classrooms
  ADD COLUMN IF NOT EXISTS version integer NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS deleted_at timestamptz;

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

DROP TRIGGER IF EXISTS trg_classrooms_bump_version ON public.classrooms;
CREATE TRIGGER trg_classrooms_bump_version
  BEFORE UPDATE ON public.classrooms
  FOR EACH ROW EXECUTE FUNCTION public.bump_record_version();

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

DROP TRIGGER IF EXISTS trg_classrooms_ensure_code ON public.classrooms;
CREATE TRIGGER trg_classrooms_ensure_code
  BEFORE INSERT ON public.classrooms
  FOR EACH ROW EXECUTE FUNCTION public.ensure_classroom_code_on_insert();

DROP POLICY IF EXISTS "Approved teachers can delete own empty classrooms" ON public.classrooms;
CREATE POLICY "Approved teachers can delete own empty classrooms"
  ON public.classrooms
  FOR DELETE
  TO authenticated
  USING (
    (teacher_id = (SELECT auth.uid()))
    AND public.is_approved_teacher()
  );

-- 4. Extend student_profiles & classroom_students for teacher-managed offline-first sync
ALTER TABLE public.student_profiles
  ADD COLUMN IF NOT EXISTS student_code text,
  ADD COLUMN IF NOT EXISTS school_id uuid REFERENCES public.schools(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS created_by_teacher_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS version integer NOT NULL DEFAULT 1;

CREATE UNIQUE INDEX IF NOT EXISTS idx_student_profiles_student_code
  ON public.student_profiles (student_code)
  WHERE student_code IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_student_profiles_created_by_teacher_id
  ON public.student_profiles (created_by_teacher_id);

CREATE INDEX IF NOT EXISTS idx_student_profiles_school_id
  ON public.student_profiles (school_id);

DROP TRIGGER IF EXISTS trg_student_profiles_updated_at ON public.student_profiles;
CREATE TRIGGER trg_student_profiles_updated_at
  BEFORE UPDATE ON public.student_profiles
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_student_profiles_bump_version ON public.student_profiles;
CREATE TRIGGER trg_student_profiles_bump_version
  BEFORE UPDATE ON public.student_profiles
  FOR EACH ROW EXECUTE FUNCTION public.bump_record_version();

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

DROP TRIGGER IF EXISTS trg_student_profiles_ensure_code ON public.student_profiles;
CREATE TRIGGER trg_student_profiles_ensure_code
  BEFORE INSERT ON public.student_profiles
  FOR EACH ROW EXECUTE FUNCTION public.ensure_student_code_on_insert();

DROP POLICY IF EXISTS "Read student profiles for self or owning teacher" ON public.student_profiles;
CREATE POLICY "Read student profiles for self or owning teacher"
  ON public.student_profiles
  FOR SELECT
  TO authenticated
  USING (
    (id = (SELECT auth.uid()))
    OR (
      public.is_approved_teacher()
      AND (
        created_by_teacher_id = (SELECT auth.uid())
        OR EXISTS (
          SELECT 1
          FROM public.classroom_students cs
          JOIN public.classrooms c ON c.id = cs.classroom_id
          WHERE cs.student_id = student_profiles.id
            AND c.teacher_id = (SELECT auth.uid())
        )
      )
    )
  );

DROP POLICY IF EXISTS "Approved teachers can create student profiles" ON public.student_profiles;
CREATE POLICY "Approved teachers can create student profiles"
  ON public.student_profiles
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_approved_teacher()
    AND created_by_teacher_id = (SELECT auth.uid())
    AND (grade IS NULL OR (grade >= 3 AND grade <= 8))
  );

DROP POLICY IF EXISTS "Approved teachers can update managed student profiles" ON public.student_profiles;
CREATE POLICY "Approved teachers can update managed student profiles"
  ON public.student_profiles
  FOR UPDATE
  TO authenticated
  USING (
    public.is_approved_teacher()
    AND (
      created_by_teacher_id = (SELECT auth.uid())
      OR EXISTS (
        SELECT 1
        FROM public.classroom_students cs
        JOIN public.classrooms c ON c.id = cs.classroom_id
        WHERE cs.student_id = student_profiles.id
          AND c.teacher_id = (SELECT auth.uid())
      )
    )
  )
  WITH CHECK (
    public.is_approved_teacher()
    AND (grade IS NULL OR (grade >= 3 AND grade <= 8))
  );

ALTER TABLE public.classroom_students
  ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS version integer NOT NULL DEFAULT 1;

DROP TRIGGER IF EXISTS trg_classroom_students_updated_at ON public.classroom_students;
CREATE TRIGGER trg_classroom_students_updated_at
  BEFORE UPDATE ON public.classroom_students
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_classroom_students_bump_version ON public.classroom_students;
CREATE TRIGGER trg_classroom_students_bump_version
  BEFORE UPDATE ON public.classroom_students
  FOR EACH ROW EXECUTE FUNCTION public.bump_record_version();

DROP POLICY IF EXISTS "Owning teachers can insert classroom enrollments" ON public.classroom_students;
CREATE POLICY "Owning teachers can insert classroom enrollments"
  ON public.classroom_students
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_students.classroom_id
        AND c.teacher_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS "Owning teachers can update classroom enrollments" ON public.classroom_students;
CREATE POLICY "Owning teachers can update classroom enrollments"
  ON public.classroom_students
  FOR UPDATE
  TO authenticated
  USING (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_students.classroom_id
        AND c.teacher_id = (SELECT auth.uid())
    )
  )
  WITH CHECK (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_students.classroom_id
        AND c.teacher_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS "Owning teachers can delete classroom enrollments" ON public.classroom_students;
CREATE POLICY "Owning teachers can delete classroom enrollments"
  ON public.classroom_students
  FOR DELETE
  TO authenticated
  USING (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_students.classroom_id
        AND c.teacher_id = (SELECT auth.uid())
    )
  );

-- 5. Allow owning teachers to insert/update BKT mastery & student attempts (for QR progress transfer sync)
DROP POLICY IF EXISTS "Teachers can upsert mastery for own classrooms" ON public.classroom_mastery;
CREATE POLICY "Teachers can upsert mastery for own classrooms"
  ON public.classroom_mastery
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_mastery.classroom_id
        AND c.teacher_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS "Teachers can update mastery for own classrooms" ON public.classroom_mastery;
CREATE POLICY "Teachers can update mastery for own classrooms"
  ON public.classroom_mastery
  FOR UPDATE
  TO authenticated
  USING (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_mastery.classroom_id
        AND c.teacher_id = (SELECT auth.uid())
    )
  )
  WITH CHECK (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = classroom_mastery.classroom_id
        AND c.teacher_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS "Teachers can insert student attempts for own classrooms" ON public.student_attempts;
CREATE POLICY "Teachers can insert student attempts for own classrooms"
  ON public.student_attempts
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_approved_teacher()
    AND EXISTS (
      SELECT 1 FROM public.classrooms c
      WHERE c.id = student_attempts.classroom_id
        AND c.teacher_id = (SELECT auth.uid())
    )
  );

-- 6. QR Code-Based Progress Transfers table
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

CREATE INDEX IF NOT EXISTS idx_qr_transfers_teacher_id ON public.qr_transfers (teacher_id);
CREATE INDEX IF NOT EXISTS idx_qr_transfers_classroom_id ON public.qr_transfers (classroom_id);
CREATE INDEX IF NOT EXISTS idx_qr_transfers_student_id ON public.qr_transfers (student_id);
CREATE INDEX IF NOT EXISTS idx_qr_transfers_scanned_at ON public.qr_transfers (scanned_at DESC);

ALTER TABLE public.qr_transfers ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Teachers can view own qr transfers" ON public.qr_transfers;
CREATE POLICY "Teachers can view own qr transfers"
  ON public.qr_transfers
  FOR SELECT
  TO authenticated
  USING (
    (teacher_id = (SELECT auth.uid()) AND public.is_approved_teacher())
    OR public.is_admin()
  );

DROP POLICY IF EXISTS "Approved teachers can insert own qr transfers" ON public.qr_transfers;
CREATE POLICY "Approved teachers can insert own qr transfers"
  ON public.qr_transfers
  FOR INSERT
  TO authenticated
  WITH CHECK (
    teacher_id = (SELECT auth.uid())
    AND public.is_approved_teacher()
  );

-- 7. Audit logs table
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

CREATE INDEX IF NOT EXISTS idx_audit_logs_actor_id ON public.audit_logs (actor_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_entity ON public.audit_logs (entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON public.audit_logs (created_at DESC);

ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can view all audit logs" ON public.audit_logs;
CREATE POLICY "Admins can view all audit logs"
  ON public.audit_logs
  FOR SELECT
  TO authenticated
  USING (public.is_admin());

DROP POLICY IF EXISTS "Users can view own audit logs" ON public.audit_logs;
CREATE POLICY "Users can view own audit logs"
  ON public.audit_logs
  FOR SELECT
  TO authenticated
  USING (actor_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "Authenticated users can insert own audit logs" ON public.audit_logs;
CREATE POLICY "Authenticated users can insert own audit logs"
  ON public.audit_logs
  FOR INSERT
  TO authenticated
  WITH CHECK (actor_id = (SELECT auth.uid()));

REVOKE ALL ON FUNCTION public.claim_approval_email_send(uuid, text, text, uuid) FROM PUBLIC, anon, authenticated;
