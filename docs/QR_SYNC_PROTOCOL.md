# ShikshaEdge Offline QR Synchronization Protocol (v1.0)

This specification defines the versioned QR payload and multi-QR chunking protocol shared between the **Student** and **Teacher + Admin** Flutter applications.

## 1. Envelope Format (`QrSyncEnvelope`)

```json
{
  "payload_version": "1.0",
  "schema_version": 1,
  "sync_id": "uuid-v4",
  "sender_app": "shikshaedge_student | shikshaedge_teacher",
  "sender_id": "student-uuid-or-teacher-uuid",
  "audience": "teacher | student",
  "school_id": "optional-school-uuid",
  "school_name": "optional-school-name",
  "classroom_id": "classroom-uuid",
  "created_at": "2026-12-02T01:00:00.000Z",
  "expires_at": "2026-12-03T01:00:00.000Z",
  "data_type": "student_learning_sync | teacher_classroom_sync",
  "records": { },
  "integrity_sha256": "<hex sha256 of canonical-key-sorted JSON without integrity_sha256>"
}
```

### Forbidden Fields
Payloads must **never** include `password`, `password_hash`, `access_token`, `refresh_token`, `service_role_key`, `service_role`, or `jwt`.

---

## 2. Student → Teacher (`data_type = "student_learning_sync"`)

`sender_app`: `"shikshaedge_student"`, `audience`: `"teacher"`

```json
"records": {
  "student": {
    "id": "student-uuid",
    "name": "Aarav Sharma",
    "student_identifier": "9876543210",
    "grade": 5,
    "class_id": "class_5",
    "school_id": "school-uuid",
    "school_name": "Pragnya English Medium School",
    "classroom_id": "classroom-uuid",
    "classroom_code": "SE-G5-K7M9"
  },
  "learning_progress": [
    {
      "operation_id": "uuid-v4",
      "record_id": "lesson-progress-id",
      "lesson_id": "lesson-id",
      "is_completed": true,
      "last_slide_index": 8,
      "completed_at": "2026-12-01T10:15:00.000Z",
      "updated_at": "2026-12-01T10:15:00.000Z"
    }
  ],
  "assessments": [
    {
      "operation_id": "uuid-v4",
      "record_id": "attempt-uuid",
      "question_id": "q-101",
      "topic_id": "Fractions",
      "skill_id": "skill-1",
      "selected_option_id": "opt-2",
      "is_correct": true,
      "difficulty": "medium",
      "mastery_before": 0.45,
      "mastery_after": 0.68,
      "answered_at": "2026-12-01T10:20:00.000Z",
      "created_at": "2026-12-01T10:20:00.000Z",
      "content_class_id": "class_5"
    }
  ],
  "topic_mastery": [
    {
      "operation_id": "uuid-v4",
      "record_id": "mastery-id",
      "skill_id": "skill-1",
      "topic": "Fractions",
      "mastery_probability": 0.68,
      "attempts_count": 5,
      "correct_count": 4,
      "last_updated_at": "2026-12-01T10:20:00.000Z"
    }
  ]
}
```

---

## 3. Teacher → Student (`data_type = "teacher_classroom_sync"`)

`sender_app`: `"shikshaedge_teacher"`, `audience`: `"student"`

```json
"records": {
  "classroom": {
    "operation_id": "uuid-v4",
    "record_id": "classroom-uuid",
    "classroom_id": "classroom-uuid",
    "name": "Math 5A",
    "subject": "Mathematics",
    "grade": 5,
    "class_id": "class_5",
    "section": "A",
    "classroom_code": "SE-G5-K7M9",
    "is_active": true,
    "school_id": "school-uuid",
    "school_name": "Pragnya English Medium School",
    "teacher_id": "teacher-uuid",
    "teacher_name": "Kartik",
    "updated_at": "2026-12-01T11:00:00.000Z"
  },
  "join_decisions": [
    {
      "operation_id": "uuid-v4",
      "record_id": "request-uuid",
      "request_id": "request-uuid",
      "student_id": "student-uuid",
      "status": "approved",
      "reviewed_at": "2026-12-01T11:00:00.000Z"
    }
  ]
}
```

---

## 4. Multi-QR Chunk Format (`SE_QR_CHUNK_V1`)

Large envelopes are gzip-compressed, base64url-encoded, and split into ~480-character segments:

```json
{
  "chunk_magic": "SE_QR_CHUNK_V1",
  "sync_id": "uuid-v4",
  "chunk_number": 1,
  "total_chunks": 3,
  "encoding": "gzip_b64",
  "payload_segment": "<base64url-slice>",
  "segment_sha256": "<hex sha256 of payload_segment>",
  "envelope_sha256": "<hex sha256 of full UTF-8 JSON envelope>"
}
```
