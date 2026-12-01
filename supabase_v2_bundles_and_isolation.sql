-- ==============================================================================
-- ShikshaEdge 2.0 — Bundle Catalogue, Storage & Academic Isolation Migration
-- ==============================================================================
-- Preserves all existing 8 RLS policies, student_profiles, student_attempts,
-- classrooms, and classroom_students without weakening security.
-- ==============================================================================

-- 1. Content Bundles Catalogue Table
CREATE TABLE IF NOT EXISTS public.content_bundles (
  bundle_id TEXT PRIMARY KEY,
  class_id TEXT NOT NULL CHECK (class_id IN ('class_3', 'class_4', 'class_5', 'class_6', 'class_7')),
  version TEXT NOT NULL,
  storage_path TEXT NOT NULL,
  file_size_bytes BIGINT NOT NULL CHECK (file_size_bytes > 0),
  sha256_hash TEXT NOT NULL,
  chapter_count INTEGER NOT NULL DEFAULT 0,
  question_count INTEGER NOT NULL DEFAULT 0,
  revision_page_count INTEGER NOT NULL DEFAULT 0,
  audio_count INTEGER NOT NULL DEFAULT 0,
  curriculum_coverage TEXT NOT NULL,
  included_subjects JSONB NOT NULL DEFAULT '[]'::jsonb,
  status TEXT NOT NULL DEFAULT 'published' CHECK (status IN ('draft', 'published', 'archived')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.content_bundles ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.content_bundles FROM anon;
GRANT SELECT ON TABLE public.content_bundles TO authenticated;
GRANT ALL ON TABLE public.content_bundles TO service_role;

DROP POLICY IF EXISTS "Students read published bundles" ON public.content_bundles;
CREATE POLICY "Students read published bundles"
  ON public.content_bundles
  FOR SELECT
  TO authenticated
  USING (status = 'published');

-- 2. Supabase Storage Bucket ('curriculum-bundles') & Policies
INSERT INTO storage.buckets (id, name, public)
VALUES ('curriculum-bundles', 'curriculum-bundles', false)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Authenticated users read curriculum bundles" ON storage.objects;
CREATE POLICY "Authenticated users read curriculum bundles"
  ON storage.objects
  FOR SELECT
  TO authenticated
  USING (bucket_id = 'curriculum-bundles');

-- Uploads, updates, and deletions remain restricted to service_role (admins).

-- 3. Compatible Migration on student_attempts for Class Attribution
ALTER TABLE public.student_attempts
  ADD COLUMN IF NOT EXISTS content_class_id TEXT;

-- 4. Prevent Students from Arbitrarily Changing Authoritative Primary Class
CREATE OR REPLACE FUNCTION public.prevent_student_class_tampering()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  IF NEW.class_id IS DISTINCT FROM OLD.class_id THEN
    IF current_setting('request.jwt.claim.role', true) = 'authenticated' THEN
      RAISE EXCEPTION 'Primary academic class cannot be modified directly by student. Use authorized promotion workflow.'
        USING ERRCODE = '42501';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_prevent_student_class_tampering ON public.student_profiles;
CREATE TRIGGER trg_prevent_student_class_tampering
  BEFORE UPDATE ON public.student_profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_student_class_tampering();

-- 5. Backend Enforcement: Reject Exploration Attempts & Spoofed Payloads
CREATE OR REPLACE FUNCTION public.enforce_academic_attempt_class()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_primary_class TEXT;
  v_trusted_class TEXT;
BEGIN
  SELECT class_id INTO v_primary_class
  FROM public.student_profiles
  WHERE id = NEW.student_id;

  IF v_primary_class IS NULL THEN
    RAISE EXCEPTION 'Student profile not found for student_id %', NEW.student_id
      USING ERRCODE = '23503';
  END IF;

  -- Derive trusted curriculum class from stable question_id namespace
  IF NEW.question_id LIKE 'c03_%' THEN
    v_trusted_class := 'class_3';
  ELSIF NEW.question_id LIKE 'c04_%' THEN
    v_trusted_class := 'class_4';
  ELSIF NEW.question_id LIKE 'c05_%' THEN
    v_trusted_class := 'class_5';
  ELSIF NEW.question_id LIKE 'c06_%' OR NEW.question_id LIKE 'q_%' THEN
    v_trusted_class := 'class_6';
  ELSIF NEW.question_id LIKE 'c07_%' THEN
    v_trusted_class := 'class_7';
  ELSE
    v_trusted_class := NEW.content_class_id;
  END IF;

  -- Reject payload spoofing if client-supplied content_class_id disagrees
  IF NEW.content_class_id IS NOT NULL AND v_trusted_class IS NOT NULL AND NEW.content_class_id <> v_trusted_class THEN
    RAISE EXCEPTION 'Attempt content_class_id (%) does not match curriculum question class (%)', NEW.content_class_id, v_trusted_class
      USING ERRCODE = '42501';
  END IF;

  -- Reject exploration attempts (must match student's authoritative primary class)
  IF v_trusted_class IS NOT NULL AND v_trusted_class <> v_primary_class THEN
    RAISE EXCEPTION 'Exploration attempts (%) cannot be synchronized to academic records (primary class %)', v_trusted_class, v_primary_class
      USING ERRCODE = '42501';
  END IF;

  IF NEW.content_class_id IS NULL THEN
    NEW.content_class_id := v_trusted_class;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_enforce_academic_attempt_class ON public.student_attempts;
CREATE TRIGGER trg_enforce_academic_attempt_class
  BEFORE INSERT ON public.student_attempts
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_academic_attempt_class();

-- 6. Seed Published Bundle Metadata (Real Sizes & SHA-256 Hashes)
INSERT INTO public.content_bundles (
  bundle_id, class_id, version, storage_path, file_size_bytes, sha256_hash,
  chapter_count, question_count, revision_page_count, audio_count,
  curriculum_coverage, included_subjects, status
) VALUES
  ('bundle_class_03_v1', 'class_3', '1.0.0', 'class_03/v1.0.0/class_03.zip', 118504,
   '848363293f53fe5245b173bdcabaf907d2b1b97b8efb10808b11625adc2bc333',
   26, 390, 26, 0,
   'Complete: Mathematics (Parts 1 & 2), EVS (Parts 1 & 2); Part 1 Only: English (SL), Kannada (FL)',
   '["Mathematics", "Environmental Studies", "English (SL)", "Kannada (FL)"]'::jsonb, 'published'),
  ('bundle_class_04_v1', 'class_4', '1.0.0', 'class_04/v1.0.0/class_04.zip', 56951,
   '9f159459234e26dcde5a6caff3d30533868cf8e09c97834606f1e9ae94bee419',
   12, 180, 12, 0,
   'Part 1 Only (Partial Annual Syllabus: Mathematics, EVS, English SL, Kannada FL)',
   '["Mathematics", "Environmental Studies", "English (SL)", "Kannada (FL)"]'::jsonb, 'published'),
  ('bundle_class_05_v1', 'class_5', '1.0.0', 'class_05/v1.0.0/class_05.zip', 56714,
   '822241a8d53c861e9ceda577d356993e0b01300e12e294e003fc07719ecdc628',
   12, 180, 12, 0,
   'Part 1 Only (Partial Annual Syllabus: Mathematics, EVS, English SL, Kannada FL)',
   '["Mathematics", "Environmental Studies", "English (SL)", "Kannada (FL)"]'::jsonb, 'published'),
  ('bundle_class_06_v1', 'class_6', '1.0.0', 'class_06/v1.0.0/class_06.zip', 55821,
   'ac27119c5bc4131a1980901d27a529f9d943d7096d414bb1a6594117bfee2511',
   11, 165, 11, 0,
   'Part 1 Only (Partial Annual Syllabus: Maths, Science, Social Science, English TL, Kannada FL, Hindi TL)',
   '["Mathematics", "Science", "Social Science", "English (TL)", "Kannada (FL)", "Hindi (TL)"]'::jsonb, 'published'),
  ('bundle_class_07_v1', 'class_7', '1.0.0', 'class_07/v1.0.0/class_07.zip', 55376,
   '7c2854d6e273074dc7f6f6dded19fc8a69128588f4c694df6e2d543269c920d3',
   11, 165, 11, 0,
   'Part 1 Only (Partial Annual Syllabus: Maths, Science, Social Science, English SL, Kannada FL, Hindi TL)',
   '["Mathematics", "Science", "Social Science", "English (SL)", "Kannada (FL)", "Hindi (TL)"]'::jsonb, 'published')
ON CONFLICT (bundle_id) DO UPDATE SET
  version = EXCLUDED.version,
  storage_path = EXCLUDED.storage_path,
  file_size_bytes = EXCLUDED.file_size_bytes,
  sha256_hash = EXCLUDED.sha256_hash,
  chapter_count = EXCLUDED.chapter_count,
  question_count = EXCLUDED.question_count,
  revision_page_count = EXCLUDED.revision_page_count,
  audio_count = EXCLUDED.audio_count,
  curriculum_coverage = EXCLUDED.curriculum_coverage,
  included_subjects = EXCLUDED.included_subjects,
  status = EXCLUDED.status;
