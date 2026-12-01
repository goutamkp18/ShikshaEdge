-- ==============================================================================
-- ShikshaEdge 2.1 — Temporary Demo Classrooms (Classes 3–7)
-- ==============================================================================
-- Prerequisites:
--   1. Create a dedicated demo teacher user in Supabase Dashboard:
--      Authentication -> Users -> Add user -> Create new user
--      Email: demo.teacher@shikshaedge.edu (set a strong password & auto-confirm)
--   2. Run supabase_v2_1_classroom_and_sync.sql first so the RPCs exist.
--
-- Safety:
--   - Does NOT insert directly into auth.users.
--   - Idempotent: Safe to run multiple times; creates zero duplicate rows.
--   - Never modifies classrooms belonging to another teacher; reports conflicts
--     via RAISE WARNING and skips them.
--   - Preserves all existing data, RLS policies, and classroom verification RPCs.
-- ==============================================================================

ALTER TABLE public.classrooms
  ADD COLUMN IF NOT EXISTS section TEXT;

ALTER TABLE public.classrooms
  ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT true;

DO $$
DECLARE
  v_demo_teacher_id UUID;
  v_demo_email TEXT := 'demo.teacher@shikshaedge.edu';
  v_room RECORD;
  v_existing RECORD;
BEGIN
  -- 1. Look up existing demo teacher created via Supabase Authentication
  SELECT id INTO v_demo_teacher_id
  FROM auth.users
  WHERE lower(email) = lower(v_demo_email)
  LIMIT 1;

  IF v_demo_teacher_id IS NULL THEN
    RAISE EXCEPTION
      'Demo teacher account (%) not found in auth.users. Create it first in Supabase Dashboard -> Authentication -> Users, then re-run this script.',
      v_demo_email;
  END IF;

  -- 2. Idempotently create or update demo classrooms without touching other teachers' rows
  FOR v_room IN
    SELECT * FROM (VALUES
      ('Demo Class 3', 'class_3', 'Demo', 'Class-3-EDU'),
      ('Demo Class 4', 'class_4', 'Demo', 'Class-4-EDU'),
      ('Demo Class 5', 'class_5', 'Demo', 'Class-5-EDU'),
      ('Demo Class 6', 'class_6', 'Demo', 'Class-6-EDU'),
      ('Demo Class 7', 'class_7', 'Demo', 'Class-7-EDU')
    ) AS t(name, class_id, section, code)
  LOOP
    SELECT id, teacher_id, name, class_id, code
    INTO v_existing
    FROM public.classrooms
    WHERE upper(regexp_replace(code, '\s+', '', 'g')) = upper(v_room.code)
    LIMIT 1;

    IF NOT FOUND THEN
      INSERT INTO public.classrooms (
        teacher_id,
        name,
        class_id,
        section,
        code,
        is_active
      ) VALUES (
        v_demo_teacher_id,
        v_room.name,
        v_room.class_id,
        v_room.section,
        v_room.code,
        true
      );
      RAISE NOTICE 'Created demo classroom % (%) for %.', v_room.code, v_room.class_id, v_demo_email;
    ELSIF v_existing.teacher_id <> v_demo_teacher_id THEN
      RAISE WARNING
        'CONFLICT: Classroom code "%" already exists (id=%, class_id=%) and belongs to another teacher (teacher_id=%). Skipped without modifying.',
        v_existing.code, v_existing.id, v_existing.class_id, v_existing.teacher_id;
    ELSE
      UPDATE public.classrooms
      SET name = v_room.name,
          class_id = v_room.class_id,
          section = v_room.section,
          is_active = true
      WHERE id = v_existing.id
        AND teacher_id = v_demo_teacher_id;
      RAISE NOTICE 'Updated existing demo classroom % (%) owned by %.', v_room.code, v_room.class_id, v_demo_email;
    END IF;
  END LOOP;
END;
$$;

-- 3. Verification Query: Confirm demo classrooms owned by demo.teacher@shikshaedge.edu
SELECT c.id, c.teacher_id, c.name, c.class_id, c.section, c.code, c.is_active, c.created_at
FROM public.classrooms c
JOIN auth.users u ON u.id = c.teacher_id
WHERE lower(u.email) = 'demo.teacher@shikshaedge.edu'
  AND upper(c.code) IN ('CLASS-3-EDU', 'CLASS-4-EDU', 'CLASS-5-EDU', 'CLASS-6-EDU', 'CLASS-7-EDU')
ORDER BY c.class_id;
