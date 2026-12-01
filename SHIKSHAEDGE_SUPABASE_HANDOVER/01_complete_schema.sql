-- ==============================================================================
-- ShikshaEdge — 01: Complete PostgreSQL Schema (Handover Reference)
-- Project: ckvjmsctfuzhykxxjqbh (https://ckvjmsctfuzhykxxjqbh.supabase.co)
-- ==============================================================================
-- NOTE ON VERIFICATION:
-- - Tables/columns below are derived from local SQL migrations
--   (supabase_schema_and_policies.sql, supabase_v2_bundles_and_isolation.sql,
--   supabase_v2_1_classroom_and_sync.sql, supabase_demo_classrooms.sql) and
--   verified client/sync payloads in SyncService & BundleManagerService.
-- - Live PostgREST OpenAPI schema requires service_role; live write/read checks
--   confirmed student_profiles, student_attempts, and content_bundles columns.
-- ==============================================================================

-- 1. classrooms (Teacher-owned classrooms; base table created by Teacher Dashboard)
-- Locally inferred / referenced columns:
--   id (UUID PK), teacher_id (UUID NOT NULL REFERENCES auth.users(id)),
--   name (TEXT), class_id (TEXT), code (TEXT), created_at (TIMESTAMPTZ)
-- Added idempotently in v2.1:
ALTER TABLE IF EXISTS public.classrooms
  ADD COLUMN IF NOT EXISTS section TEXT;

ALTER TABLE IF EXISTS public.classrooms
  ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT true;

-- 2. classroom_students (Join table linking classrooms <-> student_profiles)
-- Locally inferred / referenced columns:
--   classroom_id (UUID REFERENCES public.classrooms(id)),
--   student_id (UUID REFERENCES public.student_profiles(id))

-- 3. student_profiles (Synced from Flutter app; owned by anonymous auth.uid())
-- Verified via live upsert & SyncService:
--   id (UUID PK), owner_id (UUID NOT NULL DEFAULT auth.uid()),
--   name (TEXT), class_id (TEXT CHECK IN ('class_3'..'class_7')),
--   preferred_language (TEXT: 'en' | 'kn' | 'hi'),
--   avatar_id (TEXT), classroom_code (TEXT),
--   created_at (TIMESTAMPTZ), last_active_at (TIMESTAMPTZ)

-- 4. student_attempts (Idempotent quiz attempts; academic-only)
-- Verified via live upsert & SyncService:
--   id (UUID PK), student_id (UUID REFERENCES public.student_profiles(id)),
--   question_id (TEXT), topic_id (TEXT), skill_id (TEXT),
--   selected_option_id (TEXT), is_correct (BOOLEAN),
--   difficulty (TEXT CHECK IN ('easy', 'medium', 'hard')),
--   mastery_before (DOUBLE PRECISION), mastery_after (DOUBLE PRECISION),
--   content_class_id (TEXT), -- Added in v2.0
--   answered_at (TIMESTAMPTZ NOT NULL), created_at (TIMESTAMPTZ)

-- 5. content_bundles (Curriculum & audio bundle catalogue — v2.0+)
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
