-- ShikshaEdge v1.2.1 Trilingual Curriculum Publication SQL
-- All 5 v1.2.1 curriculum ZIPs have been uploaded & SHA-256 verified in private bucket `curriculum-bundles`.
-- Preserves existing v1.2.0 curriculum rows as a rollback option until v1.2.1 passes live testing.
-- Preserves all existing v1.2.0 audio bundle records and private Storage RLS policies.

BEGIN;

INSERT INTO public.content_bundles (
  bundle_id,
  class_id,
  version,
  storage_path,
  file_size_bytes,
  sha256_hash,
  chapter_count,
  question_count,
  revision_page_count,
  audio_count,
  curriculum_coverage,
  included_subjects,
  status
) VALUES
(
  'bundle_class_03_v1.2.1',
  'class_3',
  '1.2.1',
  'class_03/v1.2.1/class_03.zip',
  156839,
  'ddb7f99f8f823d8b5210b80dcf96bdacf68043f4d409d2845bb0c9dd3c995c89',
  26,
  390,
  26,
  0,
  'Complete: Mathematics (Parts 1 & 2), EVS (Parts 1 & 2); Part 1 Only: English (SL), Kannada (FL)',
  '["Mathematics", "Environmental Studies", "English (SL)", "Kannada (FL)"]',
  'published'
),
(
  'bundle_class_04_v1.2.1',
  'class_4',
  '1.2.1',
  'class_04/v1.2.1/class_04.zip',
  75201,
  '96d1597764c155415ef92f96ae7072d266d1dae20113921ff9c0d86d8d4f11f5',
  12,
  180,
  12,
  0,
  'Part 1 Only (Partial Annual Syllabus: Mathematics, EVS, English SL, Kannada FL)',
  '["Mathematics", "Environmental Studies", "English (SL)", "Kannada (FL)"]',
  'published'
),
(
  'bundle_class_05_v1.2.1',
  'class_5',
  '1.2.1',
  'class_05/v1.2.1/class_05.zip',
  74703,
  '04c29b87503060bae00e29f53f070002a5b9cbf156181ed01664c647ff28ae18',
  12,
  180,
  12,
  0,
  'Part 1 Only (Partial Annual Syllabus: Mathematics, EVS, English SL, Kannada FL)',
  '["Mathematics", "Environmental Studies", "English (SL)", "Kannada (FL)"]',
  'published'
),
(
  'bundle_class_06_v1.2.1',
  'class_6',
  '1.2.1',
  'class_06/v1.2.1/class_06.zip',
  74023,
  'fd7608d0708acd91503ba1d65eee3ea62ea123c2a4b16e34868ffb5ebb81e253',
  11,
  165,
  11,
  0,
  'Part 1 Only (Partial Annual Syllabus: Maths, Science, Social Science, English TL, Kannada FL, Hindi TL)',
  '["Mathematics", "Science", "Social Science", "English (TL)", "Kannada (FL)", "Hindi (TL)"]',
  'published'
),
(
  'bundle_class_07_v1.2.1',
  'class_7',
  '1.2.1',
  'class_07/v1.2.1/class_07.zip',
  73309,
  'c83eb4b81bd1ea52da52ae9f1f11bfccaae7e1249fdd5f767883a67ef8918f20',
  11,
  165,
  11,
  0,
  'Part 1 Only (Partial Annual Syllabus: Maths, Science, Social Science, English SL, Kannada FL, Hindi TL)',
  '["Mathematics", "Science", "Social Science", "English (SL)", "Kannada (FL)", "Hindi (TL)"]',
  'published'
)
ON CONFLICT (bundle_id) DO UPDATE SET
  storage_path = EXCLUDED.storage_path,
  file_size_bytes = EXCLUDED.file_size_bytes,
  sha256_hash = EXCLUDED.sha256_hash,
  chapter_count = EXCLUDED.chapter_count,
  question_count = EXCLUDED.question_count,
  revision_page_count = EXCLUDED.revision_page_count,
  audio_count = EXCLUDED.audio_count,
  curriculum_coverage = EXCLUDED.curriculum_coverage,
  included_subjects = EXCLUDED.included_subjects,
  status = 'published';

COMMIT;

-- Optional rollback-cleanup AFTER live v1.2.1 testing succeeds:
-- UPDATE public.content_bundles
-- SET status = 'archived'
-- WHERE version = '1.2.0' AND status = 'published';
