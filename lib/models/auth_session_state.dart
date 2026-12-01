import 'package:shiksha_edge/models/teacher_profile.dart';

enum AuthMode {
  onlineAuthenticated,
  offlineCachedSession,
  sessionExpired,
  unauthenticated,
}

enum UserDestination {
  welcome,
  pendingApproval,
  rejected,
  teacherDashboard,
  adminDashboard,
}

class AuthSessionState {
  const AuthSessionState({
    required this.mode,
    required this.destination,
    this.profile,
    this.lastAuthenticatedAt,
    this.errorMessage,
    this.isLoading = false,
  });

  const AuthSessionState.unauthenticated()
      : mode = AuthMode.unauthenticated,
        destination = UserDestination.welcome,
        profile = null,
        lastAuthenticatedAt = null,
        errorMessage = null,
        isLoading = false;

  final AuthMode mode;
  final UserDestination destination;
  final TeacherProfile? profile;
  final DateTime? lastAuthenticatedAt;
  final String? errorMessage;
  final bool isLoading;

  bool get isAuthenticated =>
      mode == AuthMode.onlineAuthenticated ||
      mode == AuthMode.offlineCachedSession;

  bool get isOfflineSession => mode == AuthMode.offlineCachedSession;

  static UserDestination destinationForProfile(TeacherProfile? profile) {
    if (profile == null) return UserDestination.welcome;
    if (profile.isAdmin) return UserDestination.adminDashboard;
    if (profile.isApprovedTeacher) return UserDestination.teacherDashboard;
    if (profile.isRejected) return UserDestination.rejected;
    return UserDestination.pendingApproval;
  }

  AuthSessionState copyWith({
    AuthMode? mode,
    UserDestination? destination,
    TeacherProfile? profile,
    DateTime? lastAuthenticatedAt,
    String? errorMessage,
    bool? isLoading,
    bool clearError = false,
  }) {
    return AuthSessionState(
      mode: mode ?? this.mode,
      destination: destination ?? this.destination,
      profile: profile ?? this.profile,
      lastAuthenticatedAt: lastAuthenticatedAt ?? this.lastAuthenticatedAt,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}
