# ShikshaEdge 2.0 — Teacher Dashboard Data Contract

## Overview
Teachers only receive **authorized primary-class academic data** for students enrolled in their classrooms (`classroom_students` + `classrooms.teacher_id = auth.uid()`). Personal exploration across other classes remains 100% local on the student's device and is rejected at both the Android sync queue and Supabase PostgreSQL trigger layers.

## Key Tables & Fields

### 1. `public.student_profiles`
- `id` (UUID, PK)
- `owner_id` (UUID, NOT NULL, `auth.uid()`)
- `name` (TEXT)
- `class_id` (TEXT: `class_3`, `class_4`, `class_5`, `class_6`, `class_7`) — **Authoritative Primary Academic Class** (immutable by student `UPDATE` via `trg_prevent_student_class_tampering`).
- `preferred_language` (`en`, `kn`, `hi`)
- `classroom_code` (TEXT, nullable)
- `last_active_at` (TIMESTAMPTZ)

### 2. `public.student_attempts`
- `id` (UUID, PK) — Idempotent (`ignoreDuplicates: true`)
- `student_id` (UUID, FK -> `student_profiles.id`)
- `question_id` (TEXT) — Namespaced (`c03_*`, `c04_*`, `c05_*`, `c06_*`, `c07_*`)
- `topic_id` (TEXT)
- `skill_id` (TEXT)
- `selected_option_id` (TEXT)
- `is_correct` (BOOLEAN)
- `difficulty` (`easy`, `medium`, `hard`)
- `mastery_before` (DOUBLE PRECISION)
- `mastery_after` (DOUBLE PRECISION)
- `content_class_id` (TEXT) — Added in v2.0; validated on `INSERT` by `trg_enforce_academic_attempt_class` to equal `student_profiles.class_id`.
- `answered_at` (TIMESTAMPTZ)

### 3. `public.content_bundles`
- `bundle_id`, `class_id`, `version`, `storage_path`, `file_size_bytes`, `sha256_hash`, `chapter_count`, `question_count`, `revision_page_count`, `audio_count`, `curriculum_coverage`, `included_subjects`, `status`.

## Teacher Analytics Guarantee
- All rows in `student_attempts` belong strictly to the student's registered primary `class_id` (or legacy Class 6 `q_*` attempts).
- Teachers can compute:
  - **Primary-class accuracy**: `AVG(CASE WHEN is_correct THEN 1.0 ELSE 0.0 END)`
  - **Latest BKT mastery per skill**: Latest `mastery_after` ordered by `answered_at DESC`
  - **Weak academic concepts**: Skills with `mastery_after < 0.40`
  - **Last synchronized academic activity**: `MAX(answered_at)`

## ShikshaEdge 2.1 Classroom Enrollment & Trilingual Updates
- **Mandatory Classroom Enrollment**: New students must verify an active classroom code via `validate_classroom_code` and enroll atomically via `enroll_student_in_classroom` (or `join_existing_student_classroom` for legacy offline profiles). The authoritative `class_id` is assigned server-side from `classrooms.class_id`.
- **Trilingual Adaptive Quizzes (`v1.1.0`)**: All 1,080 quiz questions across Classes 3–7 support `en`, `kn`, and `hi` offline without altering `question_id`, `topic_id`, or `skill_id`. Synced `student_attempts` remain language-agnostic and compatible with existing teacher analytics.
- **Trusted Class Attribution**: `SyncService` resolves `content_class_id` from local SQLite `questions -> topics -> subjects` before upload, keeping exploration-class attempts (`local_only`) isolated from `student_attempts`.
