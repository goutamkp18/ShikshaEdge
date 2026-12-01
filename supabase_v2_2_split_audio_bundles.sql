-- ==============================================================================
-- ShikshaEdge 2.1 — Optional Split Audio Bundles & v1.2.0 Curriculum Migration
-- ==============================================================================
-- Backward Compatibility:
--   - Keeps public.content_bundles exclusively for required curriculum ZIPs so
--     older application versions NEVER accidentally select an audio ZIP.
--   - Adds optional metadata columns to public.content_bundles idempotently.
--   - Creates dedicated public.audio_bundles table for optional audio lectures
--     with identical RLS isolation (authenticated SELECT published only).
--   - Preserves all existing v1.0.0 / v1.1.0 curriculum rows, student data,
--     classroom memberships, and RLS policies.
--
-- Rollback Strategy:
--   1. UPDATE public.content_bundles SET status = 'archived' WHERE version = '1.2.0';
--   2. UPDATE public.content_bundles SET status = 'published' WHERE version = '1.1.0';
--   3. DROP TABLE IF EXISTS public.audio_bundles;
-- ==============================================================================

-- 1. Extend public.content_bundles safely
ALTER TABLE public.content_bundles
  ADD COLUMN IF NOT EXISTS bundle_type TEXT NOT NULL DEFAULT 'curriculum'
  CHECK (bundle_type IN ('curriculum', 'audio'));

ALTER TABLE public.content_bundles
  ADD COLUMN IF NOT EXISTS is_optional BOOLEAN NOT NULL DEFAULT false;

ALTER TABLE public.content_bundles
  ADD COLUMN IF NOT EXISTS extracted_size_bytes BIGINT;

ALTER TABLE public.content_bundles
  ADD COLUMN IF NOT EXISTS supported_languages JSONB NOT NULL DEFAULT '["en","kn","hi"]'::jsonb;

-- 2. Dedicated Optional Audio Bundles Catalogue
CREATE TABLE IF NOT EXISTS public.audio_bundles (
  bundle_id TEXT PRIMARY KEY,
  class_id TEXT NOT NULL CHECK (class_id IN ('class_3', 'class_4', 'class_5', 'class_6', 'class_7')),
  bundle_type TEXT NOT NULL DEFAULT 'audio' CHECK (bundle_type = 'audio'),
  is_optional BOOLEAN NOT NULL DEFAULT true,
  version TEXT NOT NULL,
  compatible_curriculum_version TEXT NOT NULL DEFAULT '1.2.0',
  storage_path TEXT NOT NULL,
  file_size_bytes BIGINT NOT NULL CHECK (file_size_bytes > 0),
  extracted_size_bytes BIGINT NOT NULL CHECK (extracted_size_bytes > 0),
  sha256_hash TEXT NOT NULL,
  audio_count INTEGER NOT NULL CHECK (audio_count > 0),
  supported_languages JSONB NOT NULL DEFAULT '["en","kn","hi"]'::jsonb,
  status TEXT NOT NULL DEFAULT 'published' CHECK (status IN ('draft', 'published', 'archived')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.audio_bundles ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.audio_bundles FROM anon;
GRANT SELECT ON TABLE public.audio_bundles TO authenticated;
GRANT ALL ON TABLE public.audio_bundles TO service_role;

DROP POLICY IF EXISTS "Students read published audio bundles" ON public.audio_bundles;
CREATE POLICY "Students read published audio bundles"
  ON public.audio_bundles
  FOR SELECT
  TO authenticated
  USING (status = 'published');

-- ==============================================================================
-- 3. Publish v1.2.0 Split Curriculum & Optional Audio Metadata
-- NOTE: Upload the 10 ZIPs to Storage bucket 'curriculum-bundles' BEFORE running
-- the INSERT/UPDATE statements below:
--   Curriculum: class_0X/v1.2.0/class_0X.zip
--   Audio:      class_0X/v1.2.0/audio/class_0X_audio.zip
-- ==============================================================================

INSERT INTO public.content_bundles (
  bundle_id, class_id, bundle_type, is_optional, version, storage_path,
  file_size_bytes, extracted_size_bytes, sha256_hash,
  chapter_count, question_count, revision_page_count, audio_count,
  supported_languages, curriculum_coverage, included_subjects, status
) VALUES
  (
    'bundle_class_03_v1_2', 'class_3', 'curriculum', false, '1.2.0', 'class_03/v1.2.0/class_03.zip',
    135346, 1336607, '14771e5076817a75f3306038d1f9b776679e3a2667f3c6047676de0283e597db',
    26, 390, 26, 0, '["en","kn","hi"]'::jsonb,
    'Complete: Mathematics (Parts 1 & 2), EVS (Parts 1 & 2); Part 1 Only: English (SL), Kannada (FL)',
    '["Mathematics", "Environmental Studies", "English (SL)", "Kannada (FL)"]'::jsonb, 'published'
  ),
  (
    'bundle_class_04_v1_2', 'class_4', 'curriculum', false, '1.2.0', 'class_04/v1.2.0/class_04.zip',
    65334, 617540, '0afb72ab18d76ee3b336efdb74cf27ffc006501497084035609f17a4eb18a19b',
    12, 180, 12, 0, '["en","kn","hi"]'::jsonb,
    'Part 1 Only (Partial Annual Syllabus: Mathematics, EVS, English SL, Kannada FL)',
    '["Mathematics", "Environmental Studies", "English (SL)", "Kannada (FL)"]'::jsonb, 'published'
  ),
  (
    'bundle_class_05_v1_2', 'class_5', 'curriculum', false, '1.2.0', 'class_05/v1.2.0/class_05.zip',
    64944, 625011, '9875f8b8b44dc6d8a88a11318aa30769da08c9ba08398c7749f6eab06cf6a7fe',
    12, 180, 12, 0, '["en","kn","hi"]'::jsonb,
    'Part 1 Only (Partial Annual Syllabus: Mathematics, EVS, English SL, Kannada FL)',
    '["Mathematics", "Environmental Studies", "English (SL)", "Kannada (FL)"]'::jsonb, 'published'
  ),
  (
    'bundle_class_06_v1_2', 'class_6', 'curriculum', false, '1.2.0', 'class_06/v1.2.0/class_06.zip',
    63713, 586007, '2fac020747c87efc4bc50ae0250441b3443b4de4f43d3cd99a55ec93992bee44',
    11, 165, 11, 0, '["en","kn","hi"]'::jsonb,
    'Part 1 Only (Partial Annual Syllabus: Maths, Science, Social Science, English TL, Kannada FL, Hindi TL)',
    '["Mathematics", "Science", "Social Science", "English (TL)", "Kannada (FL)", "Hindi (TL)"]'::jsonb, 'published'
  ),
  (
    'bundle_class_07_v1_2', 'class_7', 'curriculum', false, '1.2.0', 'class_07/v1.2.0/class_07.zip',
    63324, 583165, 'de3dadf8cfe3cd20acb36047e1a6302787243e4c925582d50fac4412f1577ec7',
    11, 165, 11, 0, '["en","kn","hi"]'::jsonb,
    'Part 1 Only (Partial Annual Syllabus: Maths, Science, Social Science, English SL, Kannada FL, Hindi TL)',
    '["Mathematics", "Science", "Social Science", "English (SL)", "Kannada (FL)", "Hindi (TL)"]'::jsonb, 'published'
  )
ON CONFLICT (bundle_id) DO UPDATE SET
  version = EXCLUDED.version,
  storage_path = EXCLUDED.storage_path,
  file_size_bytes = EXCLUDED.file_size_bytes,
  extracted_size_bytes = EXCLUDED.extracted_size_bytes,
  sha256_hash = EXCLUDED.sha256_hash,
  audio_count = 0,
  status = EXCLUDED.status;

INSERT INTO public.audio_bundles (
  bundle_id, class_id, version, compatible_curriculum_version, storage_path,
  file_size_bytes, extracted_size_bytes, sha256_hash, audio_count, supported_languages, status
) VALUES
  (
    'bundle_class_03_audio_v1_2', 'class_3', '1.2.0', '1.2.0', 'class_03/v1.2.0/audio/class_03_audio.zip',
    15523608, 15734385, '1aff5df03d42f196302b49f5169ad8245ddeeebbb9bb63f57d9913e0a2d26476',
    78, '["en","kn","hi"]'::jsonb, 'published'
  ),
  (
    'bundle_class_04_audio_v1_2', 'class_4', '1.2.0', '1.2.0', 'class_04/v1.2.0/audio/class_04_audio.zip',
    6801787, 6896548, '0681abc1b5cebacd467a2586142f29e6692e7ef9a67458252f1f811c8a189143',
    36, '["en","kn","hi"]'::jsonb, 'published'
  ),
  (
    'bundle_class_05_audio_v1_2', 'class_5', '1.2.0', '1.2.0', 'class_05/v1.2.0/audio/class_05_audio.zip',
    6809802, 6905533, 'cc10dd9113ed11f7d1c90ac589e858a861cd7c7b34f13050c28c83e9c54785f9',
    36, '["en","kn","hi"]'::jsonb, 'published'
  ),
  (
    'bundle_class_06_audio_v1_2', 'class_6', '1.2.0', '1.2.0', 'class_06/v1.2.0/audio/class_06_audio.zip',
    6881012, 6975145, '2367558c97743f778722a40a70e8cc897596675d744651dd17c9c80df605a788',
    33, '["en","kn","hi"]'::jsonb, 'published'
  ),
  (
    'bundle_class_07_audio_v1_2', 'class_7', '1.2.0', '1.2.0', 'class_07/v1.2.0/audio/class_07_audio.zip',
    7080991, 7177490, 'a60ce29a372d45f0490fdeafdc4ed6a3a7471dd166375ebb0878a797dcbd24c8',
    33, '["en","kn","hi"]'::jsonb, 'published'
  )
ON CONFLICT (bundle_id) DO UPDATE SET
  version = EXCLUDED.version,
  compatible_curriculum_version = EXCLUDED.compatible_curriculum_version,
  storage_path = EXCLUDED.storage_path,
  file_size_bytes = EXCLUDED.file_size_bytes,
  extracted_size_bytes = EXCLUDED.extracted_size_bytes,
  sha256_hash = EXCLUDED.sha256_hash,
  audio_count = EXCLUDED.audio_count,
  status = EXCLUDED.status;
