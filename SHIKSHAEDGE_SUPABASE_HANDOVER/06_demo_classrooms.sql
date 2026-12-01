-- ==============================================================================
-- ShikshaEdge — 06: Temporary Demo Classrooms (No Private Credentials)
-- ==============================================================================
-- Prerequisite: Create demo.teacher@shikshaedge.edu in Supabase Dashboard ->
-- Authentication -> Users (Auto Confirm enabled).
-- Creates: Class-3-EDU..Class-7-EDU without modifying other teachers' rows.
-- Full idempotent script: see D:\ShikshaEdge\supabase_demo_classrooms.sql
-- ==============================================================================
SELECT c.id, c.name, c.class_id, c.section, c.code, c.is_active
FROM public.classrooms c
WHERE upper(c.code) IN ('CLASS-3-EDU', 'CLASS-4-EDU', 'CLASS-5-EDU', 'CLASS-6-EDU', 'CLASS-7-EDU')
ORDER BY c.class_id;
