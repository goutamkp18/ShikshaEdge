# ShikshaEdge — Teacher Dashboard API & Data Contract

## 1. Teacher Authentication
- Teachers sign in via **Supabase Auth** (Email/Password).
- RLS policies filter `classrooms`, `classroom_students`, `student_profiles`, and `student_attempts` by `classrooms.teacher_id = auth.uid()`.

## 2. Classroom Creation & Student Enrollment
- Teachers create rows in `public.classrooms` (`teacher_id = auth.uid()`, `class_id` in `class_3..class_7`, unique `code`).
- Students register in the Flutter app using a mandatory classroom code:
  1. `validate_classroom_code(p_code)` verifies the code server-side.
  2. `enroll_student_in_classroom(...)` atomically creates `student_profiles` (forcing `class_id` from `classrooms.class_id`) and `classroom_students`.
  3. `join_existing_student_classroom(...)` links legacy offline profiles without deleting local data.

## 3. Academic Attempt Synchronization & Analytics
- `SyncService` resolves `content_class_id` from local SQLite (`questions -> topics -> subjects`) and uploads only primary-class attempts (`ignoreDuplicates: true`).
- Exploration attempts stay `local_only` in SQLite and are also blocked server-side by `trg_enforce_academic_attempt_class`.
- Teachers compute accuracy, latest BKT `mastery_after` per `skill_id`, weak concepts (`< 0.40`), and `MAX(answered_at)` from `student_attempts` and `classroom_mastery`.
