-- ==============================================================================
-- ShikshaEdge 2.1 — Mandatory Classroom Enrollment, Trilingual & Sync Migration
-- ==============================================================================
-- Preserves all existing 8 RLS policies, v2.0 bundle isolation triggers,
-- student_profiles, student_attempts, classrooms, and classroom_students.
-- ==============================================================================

-- 1. Ensure optional classroom metadata columns exist safely
ALTER TABLE public.classrooms
  ADD COLUMN IF NOT EXISTS section TEXT;

ALTER TABLE public.classrooms
  ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT true;

-- 2. RPC: validate_classroom_code(p_code TEXT)
-- Safely validates a classroom code server-side without exposing classrooms table to students.
CREATE OR REPLACE FUNCTION public.validate_classroom_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_norm_code TEXT;
  v_room RECORD;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('valid', false, 'error_message', 'Authentication required.');
  END IF;

  v_norm_code := upper(regexp_replace(coalesce(p_code, ''), '\s+', '', 'g'));
  IF length(v_norm_code) < 3 THEN
    RETURN jsonb_build_object('valid', false, 'error_message', 'Please enter a valid classroom code.');
  END IF;

  SELECT id, name, class_id, section, code, is_active
  INTO v_room
  FROM public.classrooms
  WHERE upper(regexp_replace(code, '\s+', '', 'g')) = v_norm_code
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('valid', false, 'error_message', 'Classroom code not found. Please check with your teacher.');
  END IF;

  IF COALESCE(v_room.is_active, true) = false THEN
    RETURN jsonb_build_object('valid', false, 'error_message', 'This classroom is currently inactive.');
  END IF;

  IF v_room.class_id NOT IN ('class_3', 'class_4', 'class_5', 'class_6', 'class_7') THEN
    RETURN jsonb_build_object('valid', false, 'error_message', 'Classroom class is outside supported Classes 3–7.');
  END IF;

  RETURN jsonb_build_object(
    'valid', true,
    'classroom_id', v_room.id,
    'classroom_name', v_room.name,
    'class_id', v_room.class_id,
    'section', v_room.section,
    'code', v_room.code
  );
END;
$$;

REVOKE ALL ON FUNCTION public.validate_classroom_code(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.validate_classroom_code(TEXT) TO authenticated, service_role;

-- 3. RPC: enroll_student_in_classroom(...)
-- Atomically creates student_profiles (owned by auth.uid()) + classroom_students membership.
-- Authoritative class_id is forced from classrooms.class_id (never client-supplied).
CREATE OR REPLACE FUNCTION public.enroll_student_in_classroom(
  p_student_id UUID,
  p_name TEXT,
  p_code TEXT,
  p_preferred_language TEXT DEFAULT 'en',
  p_avatar_id TEXT DEFAULT 'avatar_owl'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_norm_code TEXT;
  v_room RECORD;
  v_lang TEXT;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Authentication required.');
  END IF;

  v_norm_code := upper(regexp_replace(coalesce(p_code, ''), '\s+', '', 'g'));
  SELECT id, name, class_id, section, code, is_active
  INTO v_room
  FROM public.classrooms
  WHERE upper(regexp_replace(code, '\s+', '', 'g')) = v_norm_code
  LIMIT 1;

  IF NOT FOUND OR COALESCE(v_room.is_active, true) = false THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Invalid or inactive classroom code.');
  END IF;

  IF v_room.class_id NOT IN ('class_3', 'class_4', 'class_5', 'class_6', 'class_7') THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Unsupported classroom class.');
  END IF;

  v_lang := CASE WHEN p_preferred_language IN ('en', 'kn', 'hi') THEN p_preferred_language ELSE 'en' END;

  INSERT INTO public.student_profiles (
    id, owner_id, name, class_id, preferred_language, avatar_id, classroom_code, created_at, last_active_at
  ) VALUES (
    p_student_id,
    v_uid,
    trim(p_name),
    v_room.class_id,
    v_lang,
    coalesce(nullif(trim(p_avatar_id), ''), 'avatar_owl'),
    v_room.code,
    now(),
    now()
  )
  ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    preferred_language = EXCLUDED.preferred_language,
    avatar_id = EXCLUDED.avatar_id,
    classroom_code = v_room.code,
    last_active_at = now()
  WHERE public.student_profiles.owner_id = v_uid;

  INSERT INTO public.classroom_students (classroom_id, student_id)
  VALUES (v_room.id, p_student_id)
  ON CONFLICT DO NOTHING;

  RETURN jsonb_build_object(
    'success', true,
    'student_id', p_student_id,
    'classroom_id', v_room.id,
    'classroom_name', v_room.name,
    'class_id', v_room.class_id,
    'section', v_room.section,
    'code', v_room.code
  );
END;
$$;

REVOKE ALL ON FUNCTION public.enroll_student_in_classroom(UUID, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.enroll_student_in_classroom(UUID, TEXT, TEXT, TEXT, TEXT) TO authenticated, service_role;

-- 4. RPC: join_existing_student_classroom(...)
-- Links a legacy offline student profile (without classroom membership) to a verified classroom.
CREATE OR REPLACE FUNCTION public.join_existing_student_classroom(
  p_student_id UUID,
  p_name TEXT,
  p_code TEXT,
  p_preferred_language TEXT DEFAULT 'en',
  p_avatar_id TEXT DEFAULT 'avatar_owl'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_norm_code TEXT;
  v_room RECORD;
  v_existing RECORD;
  v_lang TEXT;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Authentication required.');
  END IF;

  v_norm_code := upper(regexp_replace(coalesce(p_code, ''), '\s+', '', 'g'));
  SELECT id, name, class_id, section, code, is_active
  INTO v_room
  FROM public.classrooms
  WHERE upper(regexp_replace(code, '\s+', '', 'g')) = v_norm_code
  LIMIT 1;

  IF NOT FOUND OR COALESCE(v_room.is_active, true) = false THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Invalid or inactive classroom code.');
  END IF;

  SELECT id, owner_id, class_id INTO v_existing
  FROM public.student_profiles
  WHERE id = p_student_id
  LIMIT 1;

  IF FOUND AND v_existing.owner_id <> v_uid THEN
    RETURN jsonb_build_object('success', false, 'error_message', 'Unauthorized student profile ownership.');
  END IF;

  v_lang := CASE WHEN p_preferred_language IN ('en', 'kn', 'hi') THEN p_preferred_language ELSE 'en' END;

  IF NOT FOUND THEN
    INSERT INTO public.student_profiles (
      id, owner_id, name, class_id, preferred_language, avatar_id, classroom_code, created_at, last_active_at
    ) VALUES (
      p_student_id, v_uid, trim(p_name), v_room.class_id, v_lang,
      coalesce(nullif(trim(p_avatar_id), ''), 'avatar_owl'), v_room.code, now(), now()
    );
  ELSE
    UPDATE public.student_profiles
    SET classroom_code = v_room.code,
        class_id = v_room.class_id,
        last_active_at = now()
    WHERE id = p_student_id AND owner_id = v_uid;
  END IF;

  INSERT INTO public.classroom_students (classroom_id, student_id)
  VALUES (v_room.id, p_student_id)
  ON CONFLICT DO NOTHING;

  RETURN jsonb_build_object(
    'success', true,
    'student_id', p_student_id,
    'classroom_id', v_room.id,
    'classroom_name', v_room.name,
    'class_id', v_room.class_id,
    'section', v_room.section,
    'code', v_room.code
  );
END;
$$;

REVOKE ALL ON FUNCTION public.join_existing_student_classroom(UUID, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.join_existing_student_classroom(UUID, TEXT, TEXT, TEXT, TEXT) TO authenticated, service_role;

-- 5. Publish v1.1.0 Trilingual Bundles (Generated programmatically from publication_metadata_v1.1.0.json)
-- NOTE: Run the v1.1.0 Storage upload BEFORE archiving v1.0.0 rows so students always have active bundles.
-- Upload paths in bucket 'curriculum-bundles':
--   class_03/v1.1.0/class_03.zip
--   class_04/v1.1.0/class_04.zip
--   class_05/v1.1.0/class_05.zip
--   class_06/v1.1.0/class_06.zip
--   class_07/v1.1.0/class_07.zip

UPDATE public.content_bundles
SET status = 'archived'
WHERE version = '1.0.0' AND status = 'published';

INSERT INTO public.content_bundles (
  bundle_id, class_id, version, storage_path, file_size_bytes, sha256_hash,
  chapter_count, question_count, revision_page_count, audio_count,
  curriculum_coverage, included_subjects, status
) VALUES
  (
    'bundle_class_03_v1_1', 'class_3', '1.1.0', 'class_03/v1.1.0/class_03.zip', 135328,
    'b3db9159387ad919230bedd60b50e8b22b6c4b14ab1bfd0ee3db66d253278877',
    26, 390, 26, 0,
    'Complete: Mathematics (Parts 1 & 2), EVS (Parts 1 & 2); Part 1 Only: English (SL), Kannada (FL)',
    '["Mathematics", "Environmental Studies", "English (SL)", "Kannada (FL)"]'::jsonb,
    'published'
  ),
  (
    'bundle_class_04_v1_1', 'class_4', '1.1.0', 'class_04/v1.1.0/class_04.zip', 65319,
    '545f7a07c9603e0b0e9b1810943ab34003b27a92947b26f2a32b8e33add69252',
    12, 180, 12, 0,
    'Part 1 Only (Partial Annual Syllabus: Mathematics, EVS, English SL, Kannada FL)',
    '["Mathematics", "Environmental Studies", "English (SL)", "Kannada (FL)"]'::jsonb,
    'published'
  ),
  (
    'bundle_class_05_v1_1', 'class_5', '1.1.0', 'class_05/v1.1.0/class_05.zip', 64930,
    '99b48c7633b6c8ce51fcc81055f981cbba48ac8b65de95a319b7aa081e474c43',
    12, 180, 12, 0,
    'Part 1 Only (Partial Annual Syllabus: Mathematics, EVS, English SL, Kannada FL)',
    '["Mathematics", "Environmental Studies", "English (SL)", "Kannada (FL)"]'::jsonb,
    'published'
  ),
  (
    'bundle_class_06_v1_1', 'class_6', '1.1.0', 'class_06/v1.1.0/class_06.zip', 63697,
    '10f688579cd82946009d3a5cd51f424ee2f6e76e1a272ed465ca1a94c5a7a7d2',
    11, 165, 11, 0,
    'Part 1 Only (Partial Annual Syllabus: Maths, Science, Social Science, English TL, Kannada FL, Hindi TL)',
    '["Mathematics", "Science", "Social Science", "English (TL)", "Kannada (FL)", "Hindi (TL)"]'::jsonb,
    'published'
  ),
  (
    'bundle_class_07_v1_1', 'class_7', '1.1.0', 'class_07/v1.1.0/class_07.zip', 63309,
    '5acef6480a562e3addf587c5376e0c90a130868d8cf80493e850b9f285801b8e',
    11, 165, 11, 0,
    'Part 1 Only (Partial Annual Syllabus: Maths, Science, Social Science, English SL, Kannada FL, Hindi TL)',
    '["Mathematics", "Science", "Social Science", "English (SL)", "Kannada (FL)", "Hindi (TL)"]'::jsonb,
    'published'
  )
ON CONFLICT (bundle_id) DO UPDATE SET
  version = EXCLUDED.version,
  storage_path = EXCLUDED.storage_path,
  file_size_bytes = EXCLUDED.file_size_bytes,
  sha256_hash = EXCLUDED.sha256_hash,
  chapter_count = EXCLUDED.chapter_count,
  question_count = EXCLUDED.question_count,
  revision_page_count = EXCLUDED.revision_page_count,
  curriculum_coverage = EXCLUDED.curriculum_coverage,
  included_subjects = EXCLUDED.included_subjects,
  status = EXCLUDED.status;
