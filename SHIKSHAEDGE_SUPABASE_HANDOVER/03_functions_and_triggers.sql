-- ==============================================================================
-- ShikshaEdge — 03: Functions, Triggers, and Classroom Enrollment RPCs
-- ==============================================================================
-- Includes:
--   - prevent_student_class_tampering() + trg_prevent_student_class_tampering
--   - enforce_academic_attempt_class() + trg_enforce_academic_attempt_class (v2.0)
--   - validate_classroom_code(p_code) (v2.1)
--   - enroll_student_in_classroom(...) (v2.1)
--   - join_existing_student_classroom(...) (v2.1)
-- ==============================================================================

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

-- See supabase_v2_bundles_and_isolation.sql for trg_enforce_academic_attempt_class
-- and supabase_v2_1_classroom_and_sync.sql for the full v2.1 RPC definitions.
