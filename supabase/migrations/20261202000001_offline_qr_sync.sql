-- ============================================================================
-- ShikshaEdge: Offline QR Synchronization Backend Support
-- Idempotent operation tracking, read-only assessment import, and RLS.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.qr_sync_operations (
  operation_id text PRIMARY KEY,
  sync_id uuid NOT NULL,
  teacher_id uuid NOT NULL REFERENCES public.teacher_profiles(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES public.student_profiles(id) ON DELETE CASCADE,
  classroom_id uuid NOT NULL REFERENCES public.classrooms(id) ON DELETE CASCADE,
  record_type text NOT NULL,
  record_id text NOT NULL,
  imported_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.lesson_progress (
  id text PRIMARY KEY,
  student_id uuid NOT NULL REFERENCES public.student_profiles(id) ON DELETE CASCADE,
  classroom_id uuid REFERENCES public.classrooms(id) ON DELETE SET NULL,
  lesson_id text NOT NULL,
  is_completed boolean NOT NULL DEFAULT false,
  last_slide_index integer NOT NULL DEFAULT 0,
  completed_at timestamptz,
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (student_id, lesson_id)
);

ALTER TABLE public.qr_sync_operations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lesson_progress ENABLE ROW LEVEL SECURITY;

GRANT SELECT ON public.qr_sync_operations TO authenticated;
GRANT SELECT ON public.lesson_progress TO authenticated;

DROP POLICY IF EXISTS qr_ops_teacher_read ON public.qr_sync_operations;
CREATE POLICY qr_ops_teacher_read ON public.qr_sync_operations
  FOR SELECT
  TO authenticated
  USING (teacher_id = auth.uid() OR public.is_approved_admin());

DROP POLICY IF EXISTS lesson_progress_read ON public.lesson_progress;
CREATE POLICY lesson_progress_read ON public.lesson_progress
  FOR SELECT
  TO authenticated
  USING (
    public.is_owner_of_student(student_id)
    OR public.is_teacher_of_classroom(classroom_id)
    OR public.is_approved_admin()
  );

DROP FUNCTION IF EXISTS public.import_student_qr_sync_batch(uuid, uuid, uuid, jsonb, jsonb, jsonb);
CREATE OR REPLACE FUNCTION public.import_student_qr_sync_batch(
  p_sync_id uuid,
  p_student_id uuid,
  p_classroom_id uuid,
  p_learning_progress jsonb DEFAULT '[]'::jsonb,
  p_assessments jsonb DEFAULT '[]'::jsonb,
  p_topic_mastery jsonb DEFAULT '[]'::jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_classroom record;
  v_item jsonb;
  v_op_id text;
  v_inserted_learning integer := 0;
  v_inserted_assessments integer := 0;
  v_skipped integer := 0;
  v_avg_mastery double precision;
BEGIN
  SELECT *
    INTO v_classroom
    FROM public.classrooms c
   WHERE c.id = p_classroom_id;

  IF NOT FOUND OR v_classroom.teacher_id <> auth.uid() THEN
    RAISE EXCEPTION 'Unauthorized: teacher does not own classroom %.', p_classroom_id;
  END IF;

  IF NOT EXISTS (
    SELECT 1
      FROM public.classroom_students cs
     WHERE cs.classroom_id = p_classroom_id
       AND cs.student_id = p_student_id
       AND cs.status = 'active'
  ) THEN
    RAISE EXCEPTION 'Unauthorized: student % is not an approved member of classroom %.',
      p_student_id, p_classroom_id;
  END IF;

  -- 1. Learning progress (only overwrite if incoming updated_at is newer)
  FOR v_item IN SELECT * FROM jsonb_array_elements(COALESCE(p_learning_progress, '[]'::jsonb))
  LOOP
    v_op_id := NULLIF(TRIM(v_item->>'operation_id'), '');
    IF v_op_id IS NULL THEN CONTINUE; END IF;

    IF EXISTS (SELECT 1 FROM public.qr_sync_operations WHERE operation_id = v_op_id) THEN
      v_skipped := v_skipped + 1;
      CONTINUE;
    END IF;

    INSERT INTO public.lesson_progress (
      id, student_id, classroom_id, lesson_id, is_completed,
      last_slide_index, completed_at, updated_at
    )
    VALUES (
      v_item->>'id',
      p_student_id,
      p_classroom_id,
      v_item->>'lesson_id',
      COALESCE((v_item->>'is_completed')::boolean, false),
      COALESCE((v_item->>'last_slide_index')::integer, 0),
      NULLIF(v_item->>'completed_at', '')::timestamptz,
      COALESCE(NULLIF(v_item->>'updated_at', '')::timestamptz, now())
    )
    ON CONFLICT (student_id, lesson_id)
    DO UPDATE SET
      is_completed = EXCLUDED.is_completed,
      last_slide_index = EXCLUDED.last_slide_index,
      completed_at = COALESCE(EXCLUDED.completed_at, public.lesson_progress.completed_at),
      updated_at = EXCLUDED.updated_at
    WHERE EXCLUDED.updated_at > public.lesson_progress.updated_at;

    INSERT INTO public.qr_sync_operations (
      operation_id, sync_id, teacher_id, student_id, classroom_id, record_type, record_id
    )
    VALUES (
      v_op_id, p_sync_id, auth.uid(), p_student_id, p_classroom_id, 'learning_progress', v_item->>'id'
    )
    ON CONFLICT (operation_id) DO NOTHING;

    v_inserted_learning := v_inserted_learning + 1;
  END LOOP;

  -- 2. Assessment attempts (strictly append-only; never modify original results)
  FOR v_item IN SELECT * FROM jsonb_array_elements(COALESCE(p_assessments, '[]'::jsonb))
  LOOP
    v_op_id := NULLIF(TRIM(v_item->>'operation_id'), '');
    IF v_op_id IS NULL THEN CONTINUE; END IF;

    IF EXISTS (SELECT 1 FROM public.qr_sync_operations WHERE operation_id = v_op_id) THEN
      v_skipped := v_skipped + 1;
      CONTINUE;
    END IF;

    INSERT INTO public.student_attempts (
      id,
      classroom_id,
      student_id,
      question_id,
      topic_id,
      skill_id,
      selected_option_id,
      is_correct,
      difficulty,
      mastery_before,
      mastery_after,
      content_class_id,
      answered_at,
      created_at,
      topic,
      score,
      attempted_at,
      synced_at
    )
    VALUES (
      (v_item->>'id')::uuid,
      p_classroom_id,
      p_student_id,
      COALESCE(NULLIF(TRIM(v_item->>'question_id'), ''), 'qr_' || (v_item->>'id')),
      NULLIF(TRIM(v_item->>'topic_id'), ''),
      NULLIF(TRIM(v_item->>'skill_id'), ''),
      NULLIF(TRIM(v_item->>'selected_option_id'), ''),
      COALESCE((v_item->>'is_correct')::boolean, false),
      NULLIF(TRIM(v_item->>'difficulty'), ''),
      (v_item->>'mastery_before')::double precision,
      (v_item->>'mastery_after')::double precision,
      NULLIF(TRIM(v_item->>'content_class_id'), ''),
      COALESCE(NULLIF(v_item->>'answered_at', '')::timestamptz, NULLIF(v_item->>'attempted_at', '')::timestamptz, now()),
      COALESCE(NULLIF(v_item->>'created_at', '')::timestamptz, NULLIF(v_item->>'attempted_at', '')::timestamptz, now()),
      COALESCE(NULLIF(TRIM(v_item->>'topic_id'), ''), NULLIF(TRIM(v_item->>'skill_id'), ''), 'General'),
      CASE WHEN (v_item->>'mastery_after') IS NOT NULL
           THEN ((v_item->>'mastery_after')::double precision * 100.0)
           ELSE NULL END,
      COALESCE(NULLIF(v_item->>'attempted_at', '')::timestamptz, NULLIF(v_item->>'answered_at', '')::timestamptz, now()),
      now()
    )
    ON CONFLICT (id) DO NOTHING;

    INSERT INTO public.qr_sync_operations (
      operation_id, sync_id, teacher_id, student_id, classroom_id, record_type, record_id
    )
    VALUES (
      v_op_id, p_sync_id, auth.uid(), p_student_id, p_classroom_id, 'assessment', v_item->>'id'
    )
    ON CONFLICT (operation_id) DO NOTHING;

    v_inserted_assessments := v_inserted_assessments + 1;
  END LOOP;

  -- 3. Update student last_active_at / updated_at
  IF v_inserted_learning > 0 OR v_inserted_assessments > 0 THEN
    UPDATE public.student_profiles
       SET last_active_at = GREATEST(COALESCE(last_active_at, now()), now()),
           updated_at = now()
     WHERE id = p_student_id;
  END IF;

  RETURN jsonb_build_object(
    'sync_id', p_sync_id,
    'learning_imported', v_inserted_learning,
    'assessments_imported', v_inserted_assessments,
    'duplicates_skipped', v_skipped
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.import_student_qr_sync_batch(uuid, uuid, uuid, jsonb, jsonb, jsonb) TO authenticated;
