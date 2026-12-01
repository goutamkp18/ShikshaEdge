# ShikshaEdge — SQL Migration Execution Order

Execute these scripts in the **Supabase SQL Editor** in exact order:

1. `supabase_schema_and_policies.sql` — Base 8 RLS policies on `student_profiles`, `student_attempts`, `classrooms`, and `classroom_students`.
2. `supabase_v2_bundles_and_isolation.sql` — `content_bundles` table, `curriculum-bundles` storage bucket + policies, `content_class_id`, `trg_prevent_student_class_tampering`, and `trg_enforce_academic_attempt_class`.
3. `supabase_fix_bundle_hashes.sql` — (Historical v1.0.0 hash sync, if deploying v1.0.0).
4. `supabase_v2_1_classroom_and_sync.sql` — Classroom RPCs (`validate_classroom_code`, `enroll_student_in_classroom`, `join_existing_student_classroom`) + `v1.1.0` bundle catalogue upsert.
5. `supabase_demo_classrooms.sql` — Optional temporary demo classrooms (`Class-3-EDU`..`Class-7-EDU`) after creating `demo.teacher@shikshaedge.edu` in **Authentication -> Users**.
