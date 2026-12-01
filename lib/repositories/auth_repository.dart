import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/local_database/local_database.dart';
import 'package:shiksha_edge/core/secure_storage/secure_session_storage.dart';
import 'package:shiksha_edge/core/synchronization/sync_engine.dart';
import 'package:shiksha_edge/data/remote/supabase_remote_datasource.dart';
import 'package:shiksha_edge/models/auth_session_state.dart';
import 'package:shiksha_edge/models/teacher_profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final localDatabaseProvider = Provider<LocalDatabase>((ref) {
  return LocalDatabase.instance;
});

final secureSessionStorageProvider = Provider<SecureSessionStorage>((ref) {
  return SecureSessionStorage();
});

final remoteDatasourceProvider = Provider<SupabaseRemoteDatasource>((ref) {
  return SupabaseRemoteDatasource(Supabase.instance.client);
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  return SyncEngine(
    localDb: ref.watch(localDatabaseProvider),
    remote: ref.watch(remoteDatasourceProvider),
    connectivity: ref.read(connectivityProvider.notifier),
    sessionStorage: ref.watch(secureSessionStorageProvider),
  );
});

class AuthController extends StateNotifier<AuthSessionState> {
  AuthController({
    required SupabaseRemoteDatasource remote,
    required LocalDatabase localDb,
    required SecureSessionStorage sessionStorage,
    required ConnectivityNotifier connectivity,
    required SyncEngine syncEngine,
  })  : _remote = remote,
        _localDb = localDb,
        _sessionStorage = sessionStorage,
        _connectivity = connectivity,
        _syncEngine = syncEngine,
        super(const AuthSessionState.unauthenticated()) {
    _connectivity.onBecameOnline = _handleConnectivityRestored;
  }

  final SupabaseRemoteDatasource _remote;
  final LocalDatabase _localDb;
  final SecureSessionStorage _sessionStorage;
  final ConnectivityNotifier _connectivity;
  final SyncEngine _syncEngine;
  String? _pendingEmail;

  Future<String?> checkPendingApprovalStatus() async {
    final online = await _connectivity.refreshStatus();
    if (!online) {
      return 'Internet connection required to check approval status.';
    }

    if (_remote.currentSession != null) {
      await restoreSessionOnStartup();
      final dest = state.destination;
      if (dest == UserDestination.teacherDashboard) {
        return 'Account approved! Opening Teacher Dashboard.';
      }
      if (dest == UserDestination.rejected) {
        return 'Your registration was not approved.';
      }
      return 'Still awaiting administrator approval.';
    }

    final email = _pendingEmail ?? state.profile?.email;
    if (email != null && email.isNotEmpty) {
      final status = await _remote.checkTeacherLoginStatus(email);
      if (status == 'approved' || status == 'approved_unverified') {
        _pendingEmail = null;
        state = AuthSessionState(
          mode: AuthMode.unauthenticated,
          destination: UserDestination.welcome,
          errorMessage:
              'Your account has been approved! Please sign in to continue.',
        );
        return state.errorMessage;
      }
      if (status == 'rejected' || status == 'suspended') {
        state = state.copyWith(
          destination: UserDestination.rejected,
          errorMessage: 'Your registration was not approved.',
        );
        return state.errorMessage;
      }
      return 'Still awaiting administrator approval.';
    }

    state = const AuthSessionState.unauthenticated();
    return 'Please sign in to check your approval status.';
  }

  Future<void> restoreSessionOnStartup() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final cached = await _sessionStorage.readSessionMetadata();
      final online = await _connectivity.refreshStatus();

      if (online && _remote.currentSession != null) {
        try {
          await _remote.refreshSession();
          final userId = _remote.currentUser?.id;
          if (userId != null) {
            final profile = await _remote.fetchCurrentUserProfile(userId);
            if (profile != null) {
              await _persistAuthenticatedState(
                profile: profile,
                keepMeSignedIn: cached?.keepMeSignedIn ?? true,
                online: true,
              );
              await _syncEngine.synchronize(
                userId: profile.id,
                isAdmin: profile.isAdmin,
              );
              return;
            }
          }
        } catch (_) {
          // Network or token error; fall back to offline cached check below.
        }
      }

      if (cached == null || !cached.keepMeSignedIn) {
        state = const AuthSessionState.unauthenticated();
        return;
      }

      if (cached.isExpired) {
        final localProfile = await _localDb.getProfileById(cached.userId);
        state = AuthSessionState(
          mode: AuthMode.sessionExpired,
          destination: UserDestination.welcome,
          profile: localProfile,
          lastAuthenticatedAt: cached.lastAuthenticatedAt,
          errorMessage:
              'Your offline session has expired. Please sign in online to continue.',
        );
        return;
      }

      final localProfile = await _localDb.getProfileById(cached.userId);
      if (localProfile == null) {
        state = const AuthSessionState.unauthenticated();
        return;
      }

      // Security rule: never allow offline mode to elevate pending/rejected users.
      final dest = AuthSessionState.destinationForProfile(localProfile);
      await _syncEngine.refreshPendingBadge(localProfile.id);

      state = AuthSessionState(
        mode: AuthMode.offlineCachedSession,
        destination: dest,
        profile: localProfile,
        lastAuthenticatedAt: cached.lastAuthenticatedAt,
      );
    } catch (e) {
      state = AuthSessionState(
        mode: AuthMode.unauthenticated,
        destination: UserDestination.welcome,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
    required bool keepMeSignedIn,
    required bool requireAdmin,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    final online = await _connectivity.refreshStatus();
    if (!online) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'An active internet connection is required for initial sign-in.',
      );
      return;
    }

    try {
      final authResponse = await _remote.signInWithPassword(
        email: email,
        password: password,
      );
      final user = authResponse.user;
      if (user == null) {
        throw Exception('Authentication failed. Please check your credentials.');
      }

      final profile = await _remote.fetchCurrentUserProfile(user.id);
      if (profile == null) {
        await _remote.signOut();
        throw Exception('No ShikshaEdge profile found for this account.');
      }

      if (requireAdmin && !profile.isAdmin) {
        await _remote.signOut();
        throw Exception(
          'Access denied. This portal is restricted to verified administrators.',
        );
      }

      if (!requireAdmin && profile.isAdmin) {
        await _remote.signOut();
        throw Exception(
          'Administrator accounts must sign in through the Admin Login portal.',
        );
      }

      await _persistAuthenticatedState(
        profile: profile,
        keepMeSignedIn: keepMeSignedIn,
        online: true,
      );

      if (profile.isApprovedTeacher || profile.isAdmin) {
        await _syncEngine.synchronize(
          userId: profile.id,
          isAdmin: profile.isAdmin,
        );
      }
    } on AuthException catch (e) {
      // Check if teacher is pending/rejected with unverified email
      if (!requireAdmin) {
        final status = await _remote.checkTeacherLoginStatus(email);
        if (status == 'pending') {
          _pendingEmail = email.trim().toLowerCase();
          state = state.copyWith(
            isLoading: false,
            destination: UserDestination.pendingApproval,
            errorMessage:
                'Your teacher registration is awaiting administrator approval.',
          );
          return;
        }
        if (status == 'rejected' || status == 'suspended') {
          state = state.copyWith(
            isLoading: false,
            destination: UserDestination.rejected,
            errorMessage:
                'Your teacher registration was not approved. Please contact your administrator.',
          );
          return;
        }
      }
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> registerTeacher({
    required String fullName,
    required String email,
    required String password,
    required String schoolName,
    String? schoolLocation,
    String? contactNumber,
    String? district,
    String? stateName,
    String? schoolType,
    List<int> gradesTaught = const [],
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    final online = await _connectivity.refreshStatus();
    if (!online) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Internet connection required. Teacher registration must be submitted online.',
      );
      return;
    }

    try {
      await _remote.registerTeacher(
        fullName: fullName,
        email: email,
        password: password,
        schoolName: schoolName,
        schoolLocation: schoolLocation,
        contactNumber: contactNumber,
        district: district,
        state: stateName,
        schoolType: schoolType,
        gradesTaught: gradesTaught,
      );
      _pendingEmail = email.trim().toLowerCase();
      state = state.copyWith(
        isLoading: false,
        destination: UserDestination.pendingApproval,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> sendPasswordReset(String email) async {
    final online = await _connectivity.refreshStatus();
    if (!online) {
      throw Exception(
        'An internet connection is required to send a password reset email.',
      );
    }
    await _remote.sendPasswordResetEmail(email);
  }

  Future<void> signOut() async {
    try {
      if (_connectivity.isCurrentlyOnline) {
        await _remote.signOut();
      }
    } catch (_) {}
    await _sessionStorage.clearAll();
    state = const AuthSessionState.unauthenticated();
  }

  Future<void> _persistAuthenticatedState({
    required TeacherProfile profile,
    required bool keepMeSignedIn,
    required bool online,
  }) async {
    final now = DateTime.now().toUtc();
    await _localDb.upsertProfile(profile);
    await _sessionStorage.saveSessionMetadata(
      CachedSessionMetadata(
        userId: profile.id,
        email: profile.email,
        role: profile.role,
        isApproved: profile.isApproved,
        approvalStatus: profile.approvalStatus,
        lastAuthenticatedAt: now,
        keepMeSignedIn: keepMeSignedIn,
      ),
    );
    await _syncEngine.refreshPendingBadge(profile.id);

    state = AuthSessionState(
      mode: online
          ? AuthMode.onlineAuthenticated
          : AuthMode.offlineCachedSession,
      destination: AuthSessionState.destinationForProfile(profile),
      profile: profile,
      lastAuthenticatedAt: now,
    );
  }

  Future<void> _handleConnectivityRestored() async {
    final current = state;
    if (current.profile == null) return;
    if (current.mode == AuthMode.offlineCachedSession) {
      try {
        await _remote.refreshSession();
        final fresh = await _remote.fetchCurrentUserProfile(current.profile!.id);
        if (fresh != null) {
          final cached = await _sessionStorage.readSessionMetadata();
          await _persistAuthenticatedState(
            profile: fresh,
            keepMeSignedIn: cached?.keepMeSignedIn ?? true,
            online: true,
          );
          if (fresh.isApprovedTeacher || fresh.isAdmin) {
            await _syncEngine.synchronize(
              userId: fresh.id,
              isAdmin: fresh.isAdmin,
            );
          }
        }
      } catch (_) {}
    } else if (current.mode == AuthMode.onlineAuthenticated &&
        (current.profile!.isApprovedTeacher || current.profile!.isAdmin)) {
      await _syncEngine.synchronize(
        userId: current.profile!.id,
        isAdmin: current.profile!.isAdmin,
      );
    }
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthSessionState>((ref) {
  return AuthController(
    remote: ref.watch(remoteDatasourceProvider),
    localDb: ref.watch(localDatabaseProvider),
    sessionStorage: ref.watch(secureSessionStorageProvider),
    connectivity: ref.read(connectivityProvider.notifier),
    syncEngine: ref.watch(syncEngineProvider),
  );
});
