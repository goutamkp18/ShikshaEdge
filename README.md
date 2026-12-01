# ShikshaEdge – Offline-First Teacher & Admin Mobile Application (Flutter)

Standalone Flutter/Dart Android application for **ShikshaEdge** (Grades 3–8), featuring both the **Teacher Portal** and **Admin Portal** with SQLite offline-first persistence, secure session restoration, Bayesian Knowledge Tracing (BKT) progress analytics, QR code-based student progress transfer, and Supabase synchronization.

## Architecture

- **Clean Modular Structure**:
  - `lib/core/` – Configuration (`--dart-define`), Material 3 theme, GoRouter role-based routing, connectivity monitoring, encrypted session storage (`flutter_secure_storage`), SQLite (`sqflite`), and centralized `SyncEngine` with FIFO queue & conflict resolution.
  - `lib/models/` – `TeacherProfile`, `SchoolInfo`, `Classroom`, `StudentProfile`, `TopicMastery` & `BktCalculator`, `QrProgressTransfer` & `QrPayloadParser`, `SyncOperation`, `AuthSessionState`.
  - `lib/data/remote/` – `SupabaseRemoteDatasource` (Auth, Postgres, RPCs, Edge Functions).
  - `lib/repositories/` – `AuthRepository`, `TeacherRepository`, `AdminRepository` (UI never calls Supabase or SQLite directly).
  - `lib/features/` – Authentication, Admin Portal, Teacher Portal (Dashboard, Classrooms, Students & BKT, QR Scanner & Transfers, Profile), and Sync Center.

## Setup & Configuration

1. **Supabase Backend**:
   - Connects to the ShikshaEdge Supabase project (`https://zxmvzjezhewngabfcjzk.supabase.co`).
   - Apply the backwards-compatible SQL migration in `supabase/migrations/20261201000001_mobile_offline_sync_schools_students_audit.sql` to add `schools`, `qr_transfers`, `audit_logs`, `contact_number`, `district`, `state`, `school_type`, `grades_taught`, and offline sync/RLS support.
   - Deploy updated Edge Functions in `supabase/functions/register-teacher` and `supabase/functions/admin-approve-teacher` (requires `RESEND_API_KEY` secret in Supabase Edge Function Secrets for approval emails).
2. **Environment Defines**:
   ```bash
   flutter run \
     --dart-define=SUPABASE_URL=https://zxmvzjezhewngabfcjzk.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=<your-publishable-or-anon-key>
   ```
3. **Run Analysis & Tests**:
   ```bash
   flutter pub get
   flutter analyze
   flutter test
   ```
