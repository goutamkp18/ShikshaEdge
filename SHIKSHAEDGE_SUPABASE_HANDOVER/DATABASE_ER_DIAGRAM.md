# ShikshaEdge — Database Entity-Relationship Diagram

```mermaid
erDiagram
    AUTH_USERS ||--o{ CLASSROOMS : "owns (teacher_id)"
    AUTH_USERS ||--o{ STUDENT_PROFILES : "owns (owner_id)"
    CLASSROOMS ||--o{ CLASSROOM_STUDENTS : "has"
    STUDENT_PROFILES ||--o{ CLASSROOM_STUDENTS : "enrolled_in"
    STUDENT_PROFILES ||--o{ STUDENT_ATTEMPTS : "submits"

    CLASSROOMS {
        uuid id PK
        uuid teacher_id FK
        text name
        text class_id
        text section
        text code
        boolean is_active
        timestamptz created_at
    }

    CLASSROOM_STUDENTS {
        uuid classroom_id FK
        uuid student_id FK
    }

    STUDENT_PROFILES {
        uuid id PK
        uuid owner_id FK
        text name
        text class_id
        text preferred_language
        text avatar_id
        text classroom_code
        timestamptz created_at
        timestamptz last_active_at
    }

    STUDENT_ATTEMPTS {
        uuid id PK
        uuid student_id FK
        text question_id
        text topic_id
        text skill_id
        text selected_option_id
        boolean is_correct
        text difficulty
        double mastery_before
        double mastery_after
        text content_class_id
        timestamptz answered_at
        timestamptz created_at
    }

    CONTENT_BUNDLES {
        text bundle_id PK
        text class_id
        text version
        text storage_path
        bigint file_size_bytes
        text sha256_hash
        integer chapter_count
        integer question_count
        integer revision_page_count
        integer audio_count
        text status
    }
```
