-- ==============================================================================
-- ShikshaEdge — 05: Database Views (classroom_mastery)
-- ==============================================================================
-- NOTE: classroom_mastery is defined in the Teacher Dashboard base migration
-- and respects RLS via underlying student_profiles, student_attempts,
-- classrooms, and classroom_students policies.
-- Do not recreate with SECURITY DEFINER; keep SECURITY INVOKER (default).
-- ==============================================================================

-- Verification query (read-only):
SELECT table_schema, table_name, view_definition
FROM information_schema.views
WHERE table_schema = 'public' AND table_name = 'classroom_mastery';
