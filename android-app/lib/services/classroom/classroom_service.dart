import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/config/app_config.dart';
import '../../models/models.dart';
import '../../repositories/student_repository.dart';
import '../connectivity/connectivity_service.dart';
import '../synchronization/sync_service.dart';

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
}
