import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/config/app_config.dart';
import '../../models/models.dart';
import '../../repositories/student_repository.dart';
import '../connectivity/connectivity_service.dart';
import '../synchronization/sync_service.dart';

class StudentRegistrationResult {
  final Student? student;
  final bool requiresOtpVerification;
  final String normalizedPhone;

  const StudentRegistrationResult({
    this.student,
    required this.requiresOtpVerification,
    required this.normalizedPhone,
  });
}

class ClassroomVerificationResult {
  final bool valid;
  final String? classroomId;
  final String? classroomName;
  final String? classId;
  final String? section;
  final String normalizedCode;
  final String? errorMessage;

  ClassroomVerificationResult({
    required this.valid,
    this.classroomId,
    this.classroomName,
    this.classId,
    this.section,
    required this.normalizedCode,
    this.errorMessage,
  });
}

class ClassroomService {
  final StudentRepository _studentRepo;
  final ConnectivityService _connectivity;
  final SyncService _syncService;
  final Uuid _uuid = const Uuid();

  ClassroomService({
    required StudentRepository studentRepo,
    required ConnectivityService connectivity,
    required SyncService syncService,
  })  : _studentRepo = studentRepo,
        _connectivity = connectivity,
        _syncService = syncService;

  String normalizeCode(String raw) => raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');

  /// Normalizes Indian phone numbers to E.164 (+91XXXXXXXXXX). Returns null if invalid.
  static String? normalizeIndianPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    String tenDigits;
    if (digits.length == 10) {
      tenDigits = digits;
    } else if (digits.length == 11 && digits.startsWith('0')) {
      tenDigits = digits.substring(1);
    } else if (digits.length == 12 && digits.startsWith('91')) {
      tenDigits = digits.substring(2);
    } else {
      return null;
    }
    if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(tenDigits)) {
      return null;
    }
    return '+91$tenDigits';
  }

  Future<SupabaseClient> _createAnonClient() async {
    final isOnline = await _connectivity.checkIsOnline();
    if (!isOnline) {
      throw Exception('Internet connection is required.');
    }
    final url = await AppConfig.getSavedSupabaseUrl();
    final anonKey = await AppConfig.getSavedSupabaseAnonKey();
    if (url == null || anonKey == null) {
      throw Exception('Cloud backend not configured.');
    }
    return SupabaseClient(url, anonKey);
  }

  Future<SupabaseClient> _getAuthenticatedClient() async {
    final isOnline = await _connectivity.checkIsOnline();
    if (!isOnline) {
      throw Exception('Internet connection is required to verify classroom code.');
    }
    final url = await AppConfig.getSavedSupabaseUrl();
    final anonKey = await AppConfig.getSavedSupabaseAnonKey();
    if (url == null || anonKey == null) {
      throw Exception('Cloud backend not configured.');
    }
    final client = SupabaseClient(url, anonKey);
    await _syncService.getOrCreateAuthenticatedUser(client).timeout(
      const Duration(seconds: 15),
      onTimeout: () => throw TimeoutException('Authentication timed out.'),
    );
    return client;
  }

  /// Secure server-side classroom code verification via Supabase RPC
  Future<ClassroomVerificationResult> verifyClassroomCode(String rawCode) async {
    final code = normalizeCode(rawCode);
    if (code.length < 3) {
      return ClassroomVerificationResult(
        valid: false,
        normalizedCode: code,
        errorMessage: 'Please enter a valid classroom code.',
      );
    }

    try {
      final client = await _getAuthenticatedClient();
      final res = await client
          .rpc('validate_classroom_code', params: {'p_code': code})
          .timeout(const Duration(seconds: 15));

      final map = res is List && res.isNotEmpty
          ? Map<String, dynamic>.from(res.first)
          : (res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{});

      final isValid = map['valid'] == true;
      if (!isValid) {
        return ClassroomVerificationResult(
          valid: false,
          normalizedCode: code,
          errorMessage: (map['error_message'] as String?) ?? 'Invalid or inactive classroom code.',
        );
      }

      final classId = map['class_id'] as String?;
      if (classId == null || !['class_3', 'class_4', 'class_5', 'class_6', 'class_7'].contains(classId)) {
        return ClassroomVerificationResult(
          valid: false,
          normalizedCode: code,
          errorMessage: 'This classroom class is not supported (Classes 3–7 only).',
        );
      }

      return ClassroomVerificationResult(
        valid: true,
        classroomId: map['classroom_id']?.toString(),
        classroomName: map['classroom_name'] as String?,
        classId: classId,
        section: map['section'] as String?,
        normalizedCode: code,
      );
    } catch (e) {
      debugPrint('[ClassroomService] verifyClassroomCode error: $e');
      return ClassroomVerificationResult(
        valid: false,
        normalizedCode: code,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  /// Atomically creates student profile + classroom membership on Supabase, then persists locally.
  Future<Student> registerAndEnrollStudent({
    required String name,
    required String verifiedCode,
    required String preferredLanguage,
    required String avatarId,
  }) async {
    final code = normalizeCode(verifiedCode);
    final studentId = _uuid.v4();
    final client = await _getAuthenticatedClient();

    final res = await client.rpc('enroll_student_in_classroom', params: {
      'p_student_id': studentId,
      'p_name': name.trim(),
      'p_code': code,
      'p_preferred_language': preferredLanguage,
      'p_avatar_id': avatarId,
    }).timeout(const Duration(seconds: 15));

    final map = res is List && res.isNotEmpty
        ? Map<String, dynamic>.from(res.first)
        : (res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{});

    if (map['success'] != true) {
      throw Exception((map['error_message'] as String?) ?? 'Classroom enrollment failed.');
    }

    final assignedClassId = map['class_id'] as String;
    final classroomId = map['classroom_id']?.toString();
    final classroomName = map['classroom_name'] as String?;
    final section = map['section'] as String?;

    return await _studentRepo.createStudent(
      id: studentId,
      name: name.trim(),
      classId: assignedClassId,
      preferredLanguage: preferredLanguage,
      avatarId: avatarId,
      classroomCode: code,
      classroomId: classroomId,
      classroomName: classroomName,
      classroomSection: section,
      skipProfileQueue: true, // Already enrolled atomically on Supabase
    );
  }

  /// Links an existing legacy student (without classroom membership) to a verified classroom.
  Future<Student> joinClassroomForExistingStudent({
    required Student student,
    required String rawCode,
  }) async {
    final code = normalizeCode(rawCode);
    final client = await _getAuthenticatedClient();

    final res = await client.rpc('join_existing_student_classroom', params: {
      'p_student_id': student.id,
      'p_name': student.name,
      'p_code': code,
      'p_preferred_language': student.preferredLanguage,
      'p_avatar_id': student.avatarId,
    }).timeout(const Duration(seconds: 15));

    final map = res is List && res.isNotEmpty
        ? Map<String, dynamic>.from(res.first)
        : (res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{});

    if (map['success'] != true) {
      throw Exception((map['error_message'] as String?) ?? 'Unable to join classroom.');
    }

    final updated = student.copyWith(
      classroomCode: code,
      classroomId: map['classroom_id']?.toString(),
      classroomName: map['classroom_name'] as String?,
      classroomSection: map['section'] as String?,
      classId: (map['class_id'] as String?) ?? student.classId,
      lastActiveAt: DateTime.now(),
    );

    await _studentRepo.updateStudent(updated, skipProfileQueue: true);
    return updated;
  }

  String _friendlyAuthError(Object e) {
    if (e is AuthException) {
      final msg = e.message.toLowerCase();
      if (msg.contains('phone') && msg.contains('disabled')) {
        return 'Phone authentication is not enabled on the Supabase backend yet. Please enable the Phone provider in Supabase Authentication settings.';
      }
      if (msg.contains('already registered') || msg.contains('already exists')) {
        return 'An account with this phone number already exists. Please sign in instead.';
      }
      if (msg.contains('invalid login credentials')) {
        return 'Incorrect phone number or password.';
      }
      return e.message;
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<StudentRegistrationResult> registerStudentWithPhone({
    required String fullName,
    required String phoneNumber,
    required String password,
    required String schoolName,
    required String schoolAddress,
    required String district,
    required String state,
    required String classId,
    required String preferredLanguage,
    required String avatarId,
  }) async {
    final normalizedPhone = normalizeIndianPhone(phoneNumber);
    if (normalizedPhone == null) {
      throw Exception('Please enter a valid 10-digit Indian mobile number.');
    }
    if (!['class_3', 'class_4', 'class_5', 'class_6', 'class_7'].contains(classId)) {
      throw Exception('Please select a valid academic grade (Grades 3–7).');
    }

    final client = await _createAnonClient();
    try {
      final authRes = await client.auth
          .signUp(phone: normalizedPhone, password: password)
          .timeout(const Duration(seconds: 20));

      if (authRes.user == null) {
        throw Exception('Registration failed: no user account was created.');
      }

      if (authRes.session == null) {
        // Phone OTP verification is required by backend configuration.
        return StudentRegistrationResult(
          requiresOtpVerification: true,
          normalizedPhone: normalizedPhone,
        );
      }

      await AppConfig.saveCloudOwnerId(authRes.user!.id);
      await AppConfig.savePersistedSession(json.encode(authRes.session!.toJson()));

      final student = await _createRemoteAndLocalStudentProfile(
        client: client,
        fullName: fullName,
        normalizedPhone: normalizedPhone,
        schoolName: schoolName,
        schoolAddress: schoolAddress,
        district: district,
        state: state,
        classId: classId,
        preferredLanguage: preferredLanguage,
        avatarId: avatarId,
      );

      return StudentRegistrationResult(
        student: student,
        requiresOtpVerification: false,
        normalizedPhone: normalizedPhone,
      );
    } catch (e) {
      throw Exception(_friendlyAuthError(e));
    }
  }

  Future<Student> verifyPhoneOtpAndCreateProfile({
    required String normalizedPhone,
    required String otpCode,
    required String fullName,
    required String schoolName,
    required String schoolAddress,
    required String district,
    required String state,
    required String classId,
    required String preferredLanguage,
    required String avatarId,
  }) async {
    final client = await _createAnonClient();
    try {
      final res = await client.auth
          .verifyOTP(
            type: OtpType.sms,
            phone: normalizedPhone,
            token: otpCode.trim(),
          )
          .timeout(const Duration(seconds: 20));

      if (res.user == null || res.session == null) {
        throw Exception('Phone verification failed. Please check the OTP code.');
      }

      await AppConfig.saveCloudOwnerId(res.user!.id);
      await AppConfig.savePersistedSession(json.encode(res.session!.toJson()));

      final student = await _createRemoteAndLocalStudentProfile(
        client: client,
        fullName: fullName,
        normalizedPhone: normalizedPhone,
        schoolName: schoolName,
        schoolAddress: schoolAddress,
        district: district,
        state: state,
        classId: classId,
        preferredLanguage: preferredLanguage,
        avatarId: avatarId,
      );
      return student;
    } catch (e) {
      throw Exception(_friendlyAuthError(e));
    }
  }

  Future<Student> _createRemoteAndLocalStudentProfile({
    required SupabaseClient client,
    required String fullName,
    required String normalizedPhone,
    required String schoolName,
    required String schoolAddress,
    required String district,
    required String state,
    required String classId,
    required String preferredLanguage,
    required String avatarId,
  }) async {
    final studentId = _uuid.v4();
    final res = await client.rpc('register_student_profile', params: {
      'p_student_id': studentId,
      'p_name': fullName.trim(),
      'p_phone_number': normalizedPhone,
      'p_school_name': schoolName.trim(),
      'p_school_address': schoolAddress.trim(),
      'p_district': district.trim(),
      'p_state': state.trim(),
      'p_class_id': classId,
      'p_preferred_language': preferredLanguage,
      'p_avatar_id': avatarId,
    }).timeout(const Duration(seconds: 15));

    final map = res is List && res.isNotEmpty
        ? Map<String, dynamic>.from(res.first)
        : (res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{});

    if (map['success'] != true) {
      throw Exception((map['error_message'] as String?) ?? 'Could not save student profile.');
    }

    return await _studentRepo.createStudent(
      id: studentId,
      name: fullName.trim(),
      classId: classId,
      preferredLanguage: preferredLanguage,
      avatarId: avatarId,
      phoneNumber: normalizedPhone,
      schoolName: schoolName.trim(),
      schoolAddress: schoolAddress.trim(),
      district: district.trim(),
      state: state.trim(),
      skipProfileQueue: true,
    );
  }

  Future<Student> signInStudentWithPhone({
    required String phoneNumber,
    required String password,
  }) async {
    final normalizedPhone = normalizeIndianPhone(phoneNumber);
    if (normalizedPhone == null) {
      throw Exception('Please enter a valid 10-digit Indian mobile number.');
    }
    final client = await _createAnonClient();
    try {
      final authRes = await client.auth
          .signInWithPassword(phone: normalizedPhone, password: password)
          .timeout(const Duration(seconds: 20));
      final user = authRes.user;
      final session = authRes.session;
      if (user == null || session == null) {
        throw Exception('Sign-in failed. Please try again.');
      }

      await AppConfig.saveCloudOwnerId(user.id);
      await AppConfig.savePersistedSession(json.encode(session.toJson()));

      final profiles = await client
          .from('student_profiles')
          .select()
          .eq('owner_id', user.id)
          .limit(1);

      if (profiles.isEmpty) {
        throw Exception('No student profile found for this account.');
      }
      final row = Map<String, dynamic>.from(profiles.first);
      final student = await _studentRepo.createStudent(
        id: row['id'] as String,
        name: (row['name'] as String?) ?? 'Student',
        classId: (row['class_id'] as String?) ?? 'class_5',
        preferredLanguage: (row['preferred_language'] as String?) ?? 'en',
        avatarId: (row['avatar_id'] as String?) ?? 'avatar_owl',
        phoneNumber: row['phone_number'] as String? ?? normalizedPhone,
        schoolName: row['school_name'] as String?,
        schoolAddress: row['school_address'] as String?,
        district: row['district'] as String?,
        state: row['state'] as String?,
        classroomCode: row['classroom_code'] as String?,
        skipProfileQueue: true,
      );

      await refreshEnrollmentState(student);
      return (await _studentRepo.getActiveStudent()) ?? student;
    } catch (e) {
      throw Exception(_friendlyAuthError(e));
    }
  }

  Future<void> signOutStudent() async {
    try {
      final isOnline = await _connectivity.checkIsOnline();
      if (isOnline) {
        final client = await _getAuthenticatedClient();
        await client.auth.signOut();
      }
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConfig.keyCloudOwnerId);
    await AppConfig.clearPersistedSession();
  }

  Future<ClassroomJoinRequestInfo> submitClassroomJoinRequest({
    required Student student,
    required String rawCode,
  }) async {
    final code = normalizeCode(rawCode);
    if (code.length < 3) {
      throw Exception('Invalid classroom code. Please check the code with your teacher.');
    }

    final client = await _getAuthenticatedClient();
    final res = await client.rpc('submit_classroom_join_request', params: {
      'p_student_id': student.id,
      'p_code': code,
    }).timeout(const Duration(seconds: 15));

    final map = res is List && res.isNotEmpty
        ? Map<String, dynamic>.from(res.first)
        : (res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{});

    if (map['success'] != true) {
      throw Exception((map['error_message'] as String?) ?? 'Invalid classroom code. Please check the code with your teacher.');
    }

    final reqInfo = ClassroomJoinRequestInfo.fromMap(map, fallbackStudentId: student.id);
    await _studentRepo.saveJoinRequest(reqInfo);
    return reqInfo;
  }

  Future<void> cancelClassroomJoinRequest({
    required Student student,
    required String requestId,
  }) async {
    final client = await _getAuthenticatedClient();
    final res = await client.rpc('cancel_classroom_join_request', params: {
      'p_request_id': requestId,
    }).timeout(const Duration(seconds: 15));

    final map = res is List && res.isNotEmpty
        ? Map<String, dynamic>.from(res.first)
        : (res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{});

    if (map['success'] != true) {
      throw Exception((map['error_message'] as String?) ?? 'Could not cancel request.');
    }

    final existing = await _studentRepo.getLatestJoinRequest(student.id);
    if (existing != null && existing.requestId == requestId) {
      await _studentRepo.saveJoinRequest(
        ClassroomJoinRequestInfo(
          requestId: existing.requestId,
          studentId: existing.studentId,
          classroomId: existing.classroomId,
          classroomName: existing.classroomName,
          classId: existing.classId,
          section: existing.section,
          code: existing.code,
          status: 'cancelled',
          requestedAt: existing.requestedAt,
          reviewedAt: DateTime.now(),
        ),
      );
    }
  }

  Future<StudentEnrollmentState> refreshEnrollmentState(Student student) async {
    final isOnline = await _connectivity.checkIsOnline();
    if (!isOnline) {
      return _buildCachedEnrollmentState(student);
    }

    try {
      final client = await _getAuthenticatedClient();
      final res = await client.rpc('get_student_enrollment_state', params: {
        'p_student_id': student.id,
      }).timeout(const Duration(seconds: 15));

      final map = res is List && res.isNotEmpty
          ? Map<String, dynamic>.from(res.first)
          : (res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{});

      if (map['success'] != true) {
        return _buildCachedEnrollmentState(student);
      }

      final approvedRaw = map['approved_classroom'];
      final latestReqRaw = map['latest_request'];
      ClassroomJoinRequestInfo? latestReq;
      if (latestReqRaw is Map) {
        latestReq = ClassroomJoinRequestInfo.fromMap(
          Map<String, dynamic>.from(latestReqRaw),
          fallbackStudentId: student.id,
        );
        await _studentRepo.saveJoinRequest(latestReq);
      }

      if (approvedRaw is Map) {
        final app = Map<String, dynamic>.from(approvedRaw);
        final updated = student.copyWith(
          classroomId: app['classroom_id']?.toString(),
          classroomName: app['classroom_name'] as String?,
          classroomSection: app['section'] as String?,
          classroomCode: app['code'] as String?,
          lastActiveAt: DateTime.now(),
        );
        await _studentRepo.updateStudent(updated, skipProfileQueue: true);

        return StudentEnrollmentState(
          status: ClassroomEnrollmentStatus.approved,
          classroomId: updated.classroomId,
          classroomName: updated.classroomName,
          classId: app['class_id'] as String? ?? student.classId,
          section: updated.classroomSection,
          code: updated.classroomCode,
          latestRequest: latestReq,
          isFromLocalCache: false,
        );
      }

      // If student previously had classroom info locally but server shows no active approved membership
      if (student.hasApprovedClassroom) {
        final cleared = student.copyWith(clearClassroom: true, lastActiveAt: DateTime.now());
        await _studentRepo.updateStudent(cleared, skipProfileQueue: true);
      }

      final status = switch (latestReq?.status) {
        'pending' => ClassroomEnrollmentStatus.pending,
        'rejected' => ClassroomEnrollmentStatus.rejected,
        'cancelled' => ClassroomEnrollmentStatus.cancelled,
        _ => ClassroomEnrollmentStatus.notJoined,
      };

      return StudentEnrollmentState(
        status: status,
        latestRequest: latestReq,
        isFromLocalCache: false,
      );
    } catch (e) {
      debugPrint('[ClassroomService] refreshEnrollmentState fallback to cache: $e');
      return _buildCachedEnrollmentState(student);
    }
  }

  Future<StudentEnrollmentState> _buildCachedEnrollmentState(Student student) async {
    if (student.hasApprovedClassroom) {
      return StudentEnrollmentState(
        status: ClassroomEnrollmentStatus.approved,
        classroomId: student.classroomId,
        classroomName: student.classroomName,
        classId: student.classId,
        section: student.classroomSection,
        code: student.classroomCode,
        isFromLocalCache: true,
      );
    }
    final latest = await _studentRepo.getLatestJoinRequest(student.id);
    final status = switch (latest?.status) {
      'pending' => ClassroomEnrollmentStatus.pending,
      'rejected' => ClassroomEnrollmentStatus.rejected,
      'cancelled' => ClassroomEnrollmentStatus.cancelled,
      _ => ClassroomEnrollmentStatus.notJoined,
    };
    return StudentEnrollmentState(
      status: status,
      latestRequest: latest,
      isFromLocalCache: true,
    );
  }

  Future<RealtimeChannel?> subscribeToEnrollmentUpdates(
    Student student,
    void Function() onChange,
  ) async {
    try {
      final client = await _getAuthenticatedClient();
      final channel = client
          .channel('student_enrollment_${student.id}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'classroom_join_requests',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'student_id',
              value: student.id,
            ),
            callback: (_) => onChange(),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'classroom_students',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'student_id',
              value: student.id,
            ),
            callback: (_) => onChange(),
          )
          .subscribe();
      return channel;
    } catch (e) {
      debugPrint('[ClassroomService] Realtime subscription skipped: $e');
      return null;
    }
  }

  /// Teacher-side: fetch join requests for classrooms owned by the authenticated teacher.
  Future<List<Map<String, dynamic>>> fetchTeacherJoinRequests({
    String status = 'pending',
  }) async {
    final client = await _getAuthenticatedClient();
    final res = await client.rpc('get_teacher_join_requests', params: {
      'p_status': status,
    }).timeout(const Duration(seconds: 15));
    if (res is List) {
      return res.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return [];
  }

  /// Teacher-side: atomically approve or reject a pending classroom join request.
  Future<void> reviewJoinRequest({
    required String requestId,
    required String decision, // 'approved' | 'rejected'
    String? rejectionReason,
  }) async {
    final client = await _getAuthenticatedClient();
    final res = await client.rpc('review_classroom_join_request', params: {
      'p_request_id': requestId,
      'p_decision': decision,
      'p_rejection_reason': rejectionReason,
    }).timeout(const Duration(seconds: 15));

    final map = res is List && res.isNotEmpty
        ? Map<String, dynamic>.from(res.first)
        : (res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{});

    if (map['success'] != true) {
      throw Exception((map['error_message'] as String?) ?? 'Failed to review request.');
    }
  }
}
