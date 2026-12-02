import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/local_database/local_database.dart';
import 'package:shiksha_edge/core/secure_storage/secure_session_storage.dart';
import 'package:shiksha_edge/data/remote/supabase_remote_datasource.dart';
import 'package:shiksha_edge/models/school_info.dart';
import 'package:shiksha_edge/models/teacher_profile.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';

class AdminRepository {
  AdminRepository({
    required LocalDatabase localDb,
    required SupabaseRemoteDatasource remote,
    required ConnectivityNotifier connectivity,
    required SecureSessionStorage sessionStorage,
  })  : _localDb = localDb,
        _remote = remote,
        _connectivity = connectivity,
        _sessionStorage = sessionStorage;

  final LocalDatabase _localDb;
  final SupabaseRemoteDatasource _remote;
  final ConnectivityNotifier _connectivity;
  final SecureSessionStorage _sessionStorage;

  Future<List<TeacherProfile>> getCachedTeachers() {
    return _localDb.getAllTeacherProfiles();
  }

  Future<List<SchoolInfo>> getCachedSchools() {
    return _localDb.getSchools();
  }

  Future<List<TeacherProfile>> refreshTeachersFromServer() async {
    final online = await _connectivity.refreshStatus();
    if (!online) {
      return _localDb.getAllTeacherProfiles();
    }

    final remoteTeachers = await _remote.fetchAllTeacherProfiles();
    await _localDb.upsertProfiles(remoteTeachers);
    final schools = await _remote.fetchSchools();
    await _localDb.upsertSchools(schools);
    await _sessionStorage.setLastSyncAt(DateTime.now().toUtc());
    _connectivity.recordSyncSuccess(DateTime.now().toUtc(), 0);
    return remoteTeachers;
  }

  /// Privileged operation: requires active internet & server-side admin verification.
  Future<ApprovalEmailResult> approveTeacher(String teacherId) async {
    final online = await _connectivity.refreshStatus();
    if (!online) {
      throw Exception(
        'An active internet connection is required to approve teacher registrations and send approval emails.',
      );
    }

    final result = await _remote.adminApproveTeacher(teacherId);
    await _localDb.upsertProfile(result.teacher);
    return result;
  }

  Future<void> deleteTeacher(String teacherId) async {
    final online = await _connectivity.refreshStatus();
    if (!online) {
      throw Exception(
        'An active internet connection is required to delete a teacher.',
      );
    }
    await _remote.adminDeleteTeacher(teacherId);
    await _localDb.deleteProfileById(teacherId);
  }

  Future<ApprovalEmailResult> retryApprovalEmail(String teacherId) async {
    final online = await _connectivity.refreshStatus();
    if (!online) {
      throw Exception(
        'An active internet connection is required to retry sending the approval email.',
      );
    }
    return _remote.adminRetryApprovalEmail(teacherId);
  }

  /// Privileged operation: requires active internet & server-side admin verification.
  Future<TeacherProfile> rejectTeacher({
    required String teacherId,
    String? reason,
  }) async {
    final online = await _connectivity.refreshStatus();
    if (!online) {
      throw Exception(
        'An active internet connection is required to reject teacher registrations.',
      );
    }
    final updated = await _remote.adminRejectTeacher(
      teacherId: teacherId,
      reason: reason,
    );
    await _localDb.upsertProfile(updated);
    return updated;
  }

  Future<TeacherProfile> setTeacherSuspension({
    required String teacherId,
    required bool suspend,
    String? reason,
  }) async {
    final online = await _connectivity.refreshStatus();
    if (!online) {
      throw Exception(
        'An active internet connection is required to update teacher suspension status.',
      );
    }
    final updated = await _remote.adminSetSuspension(
      teacherId: teacherId,
      suspend: suspend,
      reason: reason,
    );
    await _localDb.upsertProfile(updated);
    return updated;
  }

  Future<Map<String, dynamic>?> fetchEmailLog(String teacherId) {
    return _remote.fetchEmailLogForTeacher(teacherId);
  }
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(
    localDb: ref.watch(localDatabaseProvider),
    remote: ref.watch(remoteDatasourceProvider),
    connectivity: ref.read(connectivityProvider.notifier),
    sessionStorage: ref.watch(secureSessionStorageProvider),
  );
});
