import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/qr_transfer.dart';
import 'package:shiksha_edge/models/school_info.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/student_progress.dart';
import 'package:shiksha_edge/models/teacher_profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ApprovalEmailResult {
  const ApprovalEmailResult({
    required this.teacher,
    required this.emailStatus,
    this.emailError,
  });

  final TeacherProfile teacher;
  final String emailStatus; // sent | already_sent | in_progress | failed
  final String? emailError;
}

class SupabaseRemoteDatasource {
  SupabaseRemoteDatasource(this._client);

  final SupabaseClient _client;

  Session? get currentSession => _client.auth.currentSession;
  User? get currentUser => _client.auth.currentUser;

  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<void> sendPasswordResetEmail(String email) {
    return _client.auth.resetPasswordForEmail(email.trim().toLowerCase());
  }

  Future<AuthResponse?> refreshSession() async {
    if (_client.auth.currentSession == null) return null;
    return _client.auth.refreshSession();
  }

  /// Calls the `check-teacher-login-status` Edge Function when sign-in fails
  /// (for example because unverified pending/rejected teachers have `email_confirm: false`).
  Future<String> checkTeacherLoginStatus(String email) async {
    try {
      final res = await _client.functions.invoke(
        'check-teacher-login-status',
        body: {'email': email.trim().toLowerCase()},
      );
      final data = res.data;
      if (data is Map && data['status'] is String) {
        return data['status'] as String;
      }
    } catch (_) {}
    return 'unknown';
  }

  /// Registers a new teacher via the `register-teacher` Edge Function.
  /// Stores status as `pending` and does NOT send an approval email.
  Future<void> registerTeacher({
    required String fullName,
    required String email,
    required String password,
    required String schoolName,
    String? schoolLocation,
    String? contactNumber,
    String? district,
    String? state,
    String? schoolType,
    List<int> gradesTaught = const [],
  }) async {
    final res = await _client.functions.invoke(
      'register-teacher',
      body: {
        'fullName': fullName.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
        'schoolName': schoolName.trim(),
        if (schoolLocation != null && schoolLocation.trim().isNotEmpty)
          'schoolLocation': schoolLocation.trim(),
        if (contactNumber != null && contactNumber.trim().isNotEmpty)
          'contactNumber': contactNumber.trim(),
        if (district != null && district.trim().isNotEmpty)
          'district': district.trim(),
        if (state != null && state.trim().isNotEmpty) 'state': state.trim(),
        if (schoolType != null && schoolType.trim().isNotEmpty)
          'schoolType': schoolType.trim(),
        if (gradesTaught.isNotEmpty) 'gradesTaught': gradesTaught,
      },
    );

    if (res.status >= 400) {
      final data = res.data;
      final message = (data is Map && data['error'] is String)
          ? data['error'] as String
          : 'Registration failed (HTTP ${res.status}).';
      throw Exception(message);
    }
  }

  Future<TeacherProfile?> fetchCurrentUserProfile(String userId) async {
    final row = await _client
        .from('teacher_profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;
    return TeacherProfile.fromJson(row);
  }

  Future<List<TeacherProfile>> fetchAllTeacherProfiles() async {
    final rows = await _client
        .from('teacher_profiles')
        .select()
        .neq('role', 'admin')
        .order('created_at', ascending: false);
    return rows.map<TeacherProfile>(TeacherProfile.fromJson).toList();
  }

  Future<List<SchoolInfo>> fetchSchools({String? schoolId}) async {
    try {
      var query = _client.from('schools').select();
      if (schoolId != null) {
        query = query.eq('id', schoolId);
      }
      final rows = await query.order('name', ascending: true);
      return rows.map<SchoolInfo>(SchoolInfo.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Admin-only: approves teacher and triggers congratulations email via Edge Function.
  Future<ApprovalEmailResult> adminApproveTeacher(String teacherId) async {
    final res = await _client.functions.invoke(
      'admin-approve-teacher',
      body: {'teacherId': teacherId},
    );
    final data = res.data;
    if (res.status >= 400 || data is! Map<String, dynamic>) {
      final message = (data is Map && data['error'] is String)
          ? data['error'] as String
          : 'Failed to approve teacher (HTTP ${res.status}).';
      throw Exception(message);
    }
    if (data['error'] is String) {
      throw Exception(data['error'] as String);
    }
    final teacherMap = data['teacher'] as Map<String, dynamic>;
    return ApprovalEmailResult(
      teacher: TeacherProfile.fromJson(teacherMap),
      emailStatus: (data['emailStatus'] as String?) ?? 'sent',
      emailError: data['emailError'] as String?,
    );
  }

  /// Admin-only: retries sending the approval email for an already-approved teacher.
  Future<ApprovalEmailResult> adminRetryApprovalEmail(String teacherId) async {
    final res = await _client.functions.invoke(
      'admin-approve-teacher',
      body: {'teacherId': teacherId, 'retryEmailOnly': true},
    );
    final data = res.data;
    if (res.status >= 400 || data is! Map<String, dynamic>) {
      final message = (data is Map && data['error'] is String)
          ? data['error'] as String
          : 'Failed to retry approval email.';
      throw Exception(message);
    }
    final teacherMap = data['teacher'] as Map<String, dynamic>;
    return ApprovalEmailResult(
      teacher: TeacherProfile.fromJson(teacherMap),
      emailStatus: (data['emailStatus'] as String?) ?? 'failed',
      emailError: data['emailError'] as String?,
    );
  }

  /// Admin-only: rejects a teacher request via RPC (never sends approval email).
  Future<TeacherProfile> adminRejectTeacher({
    required String teacherId,
    String? reason,
  }) async {
    final res = await _client.rpc(
      'admin_reject_teacher',
      params: {
        'p_teacher_id': teacherId,
        'p_reason': reason?.trim().isEmpty == true ? null : reason?.trim(),
      },
    );
    return TeacherProfile.fromJson(res as Map<String, dynamic>);
  }

  Future<TeacherProfile> adminSetSuspension({
    required String teacherId,
    required bool suspend,
    String? reason,
  }) async {
    final res = await _client.rpc(
      'admin_set_teacher_suspension',
      params: {
        'p_teacher_id': teacherId,
        'p_suspend': suspend,
        'p_reason': reason?.trim().isEmpty == true ? null : reason?.trim(),
      },
    );
    return TeacherProfile.fromJson(res as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>?> fetchEmailLogForTeacher(String teacherId) async {
    try {
      return await _client
          .from('approval_email_logs')
          .select()
          .eq('teacher_id', teacherId)
          .maybeSingle();
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Classrooms
  // ---------------------------------------------------------------------------

  Future<List<Classroom>> fetchTeacherClassrooms(String teacherId) async {
    final rows = await _client
        .from('classrooms')
        .select()
        .eq('teacher_id', teacherId)
        .isFilter('deleted_at', null)
        .order('grade', ascending: true);
    return rows.map<Classroom>(Classroom.fromJson).toList();
  }

  Future<Classroom?> fetchClassroomById(String id) async {
    final row = await _client
        .from('classrooms')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return Classroom.fromJson(row);
  }

  Future<Classroom> upsertClassroom(Classroom classroom) async {
    final row = await _client
        .from('classrooms')
        .upsert(classroom.toRemoteInsert(), onConflict: 'id')
        .select()
        .single();
    return Classroom.fromJson(row);
  }

  Future<Classroom> updateClassroom(Classroom classroom) async {
    final row = await _client
        .from('classrooms')
        .update(classroom.toRemoteUpdate())
        .eq('id', classroom.id)
        .select()
        .single();
    return Classroom.fromJson(row);
  }

  Future<void> deleteOrArchiveClassroom(String classroomId) async {
    try {
      await _client.from('classrooms').delete().eq('id', classroomId);
    } catch (_) {
      // Fallback to soft archive when dependent student records exist.
      await _client.from('classrooms').update({
        'status': 'archived',
        'archived_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', classroomId);
    }
  }

  // ---------------------------------------------------------------------------
  // Students, Enrollments, BKT Mastery & QR Transfers
  // ---------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> fetchEnrollmentsForClassrooms(
    List<String> classroomIds,
  ) async {
    if (classroomIds.isEmpty) return const [];
    final rows = await _client
        .from('classroom_students')
        .select()
        .inFilter('classroom_id', classroomIds);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<StudentProfile>> fetchTeacherStudents(String teacherId) async {
    final rows = await _client
        .from('student_profiles')
        .select()
        .order('full_name', ascending: true);
    return rows.map<StudentProfile>(StudentProfile.fromJson).toList();
  }

  Future<StudentProfile?> fetchStudentById(String id) async {
    final row = await _client
        .from('student_profiles')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return StudentProfile.fromJson(row);
  }

  Future<StudentProfile> upsertStudent(StudentProfile student) async {
    final row = await _client
        .from('student_profiles')
        .upsert(student.toRemoteUpsert(), onConflict: 'id')
        .select()
        .single();
    return StudentProfile.fromJson(row);
  }

  Future<void> upsertClassroomEnrollment({
    required String id,
    required String classroomId,
    required String studentId,
    required String status,
  }) async {
    await _client.from('classroom_students').upsert(
      {
        'id': id,
        'classroom_id': classroomId,
        'student_id': studentId,
        'status': status,
      },
      onConflict: 'classroom_id,student_id',
    );
  }

  Future<List<StudentAttemptRecord>> fetchStudentAttempts(
    String studentId,
  ) async {
    final rows = await _client
        .from('student_attempts')
        .select()
        .eq('student_id', studentId)
        .order('attempted_at', ascending: true);
    return rows
        .map<StudentAttemptRecord>(StudentAttemptRecord.fromJson)
        .toList();
  }

  Future<QrProgressTransfer> insertQrTransfer(
    QrProgressTransfer transfer,
  ) async {
    final row = await _client
        .from('qr_transfers')
        .upsert(transfer.toRemoteInsert(), onConflict: 'id')
        .select()
        .single();
    return QrProgressTransfer.fromJson(row);
  }

  Future<List<QrProgressTransfer>> fetchTeacherQrTransfers(
    String teacherId,
  ) async {
    try {
      final rows = await _client
          .from('qr_transfers')
          .select()
          .eq('teacher_id', teacherId)
          .order('scanned_at', ascending: false);
      return rows
          .map<QrProgressTransfer>(QrProgressTransfer.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
