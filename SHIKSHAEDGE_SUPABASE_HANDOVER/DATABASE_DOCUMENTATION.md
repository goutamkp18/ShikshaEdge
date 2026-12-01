# ShikshaEdge — Database Documentation

- **Supabase Project**: `ckvjmsctfuzhykxxjqbh`
- **Project URL**: `https://ckvjmsctfuzhykxxjqbh.supabase.co`
- **Verification Scope**:
  - **Live-verified**: Anonymous auth (`/auth/v1/signup`), `student_profiles` upsert, `student_attempts` idempotent upsert (`c03_`–`c07_` accepted `201`, cross-class exploration rejected `403`), `content_bundles` REST read, and `validate_classroom_code` RPC status (`404 PGRST202` until `supabase_v2_1_classroom_and_sync.sql` is executed).
  - **Locally inferred from repo SQL**: `classrooms`, `classroom_students`, and `classroom_mastery` view definitions (base tables created by Teacher Dashboard; direct OpenAPI schema inspection requires `service_role`).

## Tables & Relationships
1. **`public.classrooms`**: Teacher-owned classrooms (`id`, `teacher_id`, `name`, `class_id`, `section`, `code`, `is_active`, `created_at`).
2. **`public.classroom_students`**: Enrollment join table (`classroom_id`, `student_id`).
3. **`public.student_profiles`**: Student profiles (`id`, `owner_id`, `name`, `class_id` in `class_3..class_7`, `preferred_language` in `en/kn/hi`, `avatar_id`, `classroom_code`, `created_at`, `last_active_at`). `class_id` is protected from student tampering by `trg_prevent_student_class_tampering`.
4. **`public.student_attempts`**: Idempotent quiz attempts (`id`, `student_id`, `question_id`, `topic_id`, `skill_id`, `selected_option_id`, `is_correct`, `difficulty`, `mastery_before`, `mastery_after`, `content_class_id`, `answered_at`, `created_at`). Exploration attempts are rejected by `trg_enforce_academic_attempt_class` and kept `local_only` in SQLite.
5. **`public.content_bundles`**: Versioned curriculum/audio ZIP catalogue (`v1.0.0`, `v1.1.0`, `v1.2.0`) with SHA-256 checksums and storage paths in `curriculum-bundles`.
