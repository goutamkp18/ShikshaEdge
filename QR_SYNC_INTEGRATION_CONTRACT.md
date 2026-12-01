# ShikshaEdge Offline QR Synchronization — Integration & Handoff Contract

## 1. Shared Protocol Alignment (`v1.0`, `schema_version = 1`)
- **Envelope (`QrSyncEnvelope`)**: `payload_version: "1.0"`, `schema_version: 1`, `sync_id`, `sender_app`, `sender_id`, `audience`, `school_id?`, `school_name?`, `classroom_id`, `created_at` (UTC ISO-8601), `expires_at` (UTC ISO-8601), `data_type`, `records`, `integrity_sha256` (SHA-256 of canonical key-sorted JSON excluding `integrity_sha256`).
- **Chunking (`SE_QR_CHUNK_V1`)**: GZIP-compressed (`encoding: "gzip_b64"`), Base64URL-encoded, split into `480`-character `payload_segment` chunks with `segment_sha256` and `envelope_sha256`.
- **Security**: Forbidden keys (`password`, `password_hash`, `access_token`, `refresh_token`, `service_role_key`, `service_role`, `jwt`, `phone_number`, `elevenlabs_api_key`, `api_key`) are never emitted and are rejected on ingestion. SHA-256 checks payload integrity only, not sender authenticity.

## 2. Student → Teacher (`student_learning_sync`)
- `records.student`: `{ id, name, student_identifier (username or id — never phone), grade, class_id, school_name?, classroom_id, classroom_code? }`
- `records.learning_progress[]`: `{ operation_id, record_id, lesson_id, is_completed, last_slide_index, completed_at?, updated_at }`
- `records.assessments[]`: `{ operation_id, record_id (original attempt UUID), question_id, topic_id, skill_id, selected_option_id, is_correct, difficulty, mastery_before, mastery_after, answered_at, created_at, content_class_id }`
- `records.topic_mastery[]`: `{ operation_id, record_id, skill_id, topic, mastery_probability, attempts_count, correct_count, last_updated_at }`

## 3. Teacher → Student (`teacher_classroom_sync`)
- Student app imports **only** supported fields:
  - `records.classroom` (`name`, `section`) when `classroom_id` matches the student's cached approved classroom.
  - `records.join_decisions` matching an existing local `classroom_join_requests` row for `(request_id, student_id, classroom_id)` (kept provisional until online verification; never bypasses approval or grants new access).
- Unsupported record keys (e.g., `announcements`, `assignments`) are ignored and reported.

## 4. Teammate / Teacher-Side Compatibility Notes
1. **Preserve full assessment fields when queuing to Supabase**: In the teacher app's `QrSyncService.importStudentQrEnvelope`, `insertStudentAttemptIfAbsent` receives `selected_option_id`, `difficulty`, `mastery_before`, and `content_class_id`, but `queuedAssessments.add({...})` currently omits those 4 fields when queuing for Supabase upload. Include them so QR-synced attempts match direct student-synced attempts.
2. **Dual-path deduplication**: Both Path A (Student → Supabase) and Path B (Student → Teacher QR → Supabase) use the exact original attempt UUID (`id` / `record_id`). Ensure `import_student_qr_sync_batch` and direct student sync both upsert `attempts` `ON CONFLICT (id) DO NOTHING` (or `DO UPDATE` without duplicating) and `lesson_progress` `ON CONFLICT (student_id, lesson_id) DO UPDATE` only when `EXCLUDED.updated_at >= lesson_progress.updated_at`.
