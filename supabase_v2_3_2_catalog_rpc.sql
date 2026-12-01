-- ==============================================================================
-- ShikshaEdge 2.3.2 — Safe Read-Only Resource Catalog RPC (All Grades 3-7)
-- ==============================================================================
-- Returns non-sensitive descriptive metadata for all 5 published curriculum
-- bundles and all 5 published optional audio bundles so the Learning Resources
-- and Offline Audio Packs screens can display the full 5-grade catalog while
-- keeping unauthorized grades locked and Storage downloads strictly restricted
-- to approved classroom members.
-- ==============================================================================

CREATE OR REPLACE FUNCTION public.get_published_resource_catalog()
RETURNS JSONB
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT jsonb_build_object(
    'curriculum', COALESCE(
      (
        SELECT jsonb_agg(
          jsonb_build_object(
            'bundle_id', cb.bundle_id,
            'class_id', cb.class_id,
            'version', cb.version,
            'storage_path', cb.storage_path,
            'file_size_bytes', cb.file_size_bytes,
            'sha256_hash', cb.sha256_hash,
            'chapter_count', cb.chapter_count,
            'question_count', cb.question_count,
            'revision_page_count', cb.revision_page_count,
            'audio_count', cb.audio_count,
            'curriculum_coverage', cb.curriculum_coverage,
            'included_subjects', cb.included_subjects,
            'status', cb.status
          )
          ORDER BY cb.class_id ASC
        )
        FROM public.content_bundles cb
        WHERE cb.status = 'published'
      ),
      '[]'::jsonb
    ),
    'audio', COALESCE(
      (
        SELECT jsonb_agg(
          jsonb_build_object(
            'bundle_id', ab.bundle_id,
            'class_id', ab.class_id,
            'version', ab.version,
            'compatible_curriculum_version', ab.compatible_curriculum_version,
            'storage_path', ab.storage_path,
            'file_size_bytes', ab.file_size_bytes,
            'extracted_size_bytes', ab.extracted_size_bytes,
            'sha256_hash', ab.sha256_hash,
            'audio_count', ab.audio_count,
            'supported_languages', ab.supported_languages,
            'status', ab.status
          )
          ORDER BY ab.class_id ASC
        )
        FROM public.audio_bundles ab
        WHERE ab.status = 'published'
      ),
      '[]'::jsonb
    )
  );
$$;

REVOKE ALL ON FUNCTION public.get_published_resource_catalog() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_published_resource_catalog() TO authenticated, service_role;

-- Rollback:
--   DROP FUNCTION IF EXISTS public.get_published_resource_catalog();
