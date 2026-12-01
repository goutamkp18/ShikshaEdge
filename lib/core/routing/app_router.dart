import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shiksha_edge/features/admin/dashboard/admin_dashboard_screen.dart';
import 'package:shiksha_edge/features/admin/login/admin_login_screen.dart';
import 'package:shiksha_edge/features/authentication/forgot_password/forgot_password_screen.dart';
import 'package:shiksha_edge/features/authentication/login/teacher_login_screen.dart';
import 'package:shiksha_edge/features/authentication/registration/teacher_registration_screen.dart';
import 'package:shiksha_edge/features/authentication/welcome_screen.dart';
import 'package:shiksha_edge/features/synchronization/sync_center_screen.dart';
import 'package:shiksha_edge/features/teacher/dashboard/teacher_shell_screen.dart';
import 'package:shiksha_edge/features/teacher/offline_sync/offline_sync_screen.dart';
import 'package:shiksha_edge/features/teacher/pending_approval/pending_approval_screen.dart';
import 'package:shiksha_edge/features/teacher/pending_approval/rejected_status_screen.dart';
import 'package:shiksha_edge/models/auth_session_state.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = ValueNotifier<AuthSessionState>(
    ref.read(authControllerProvider),
  );
  ref.listen<AuthSessionState>(
    authControllerProvider,
    (_, next) => authNotifier.value = next,
  );

  return GoRouter(
    initialLocation: '/welcome',
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final loc = state.matchedLocation;

      const publicRoutes = {
        '/welcome',
        '/teacher-login',
        '/teacher-register',
        '/admin-login',
        '/forgot-password',
      };

      if (!auth.isAuthenticated) {
        if (auth.destination == UserDestination.pendingApproval &&
            loc != '/pending-approval') {
          return '/pending-approval';
        }
        if (auth.destination == UserDestination.rejected &&
            loc != '/rejected') {
          return '/rejected';
        }
        if (!publicRoutes.contains(loc) &&
            loc != '/pending-approval' &&
            loc != '/rejected') {
          return '/welcome';
        }
        return null;
      }

      // Authenticated: enforce role & approval status strictly.
      final dest = auth.destination;
      switch (dest) {
        case UserDestination.adminDashboard:
          if (loc != '/admin-dashboard') return '/admin-dashboard';
        case UserDestination.teacherDashboard:
          const teacherRoutes = {
            '/teacher-dashboard',
            '/sync-center',
            '/offline-sync',
          };
          if (!teacherRoutes.contains(loc)) return '/teacher-dashboard';
        case UserDestination.pendingApproval:
          if (loc != '/pending-approval') return '/pending-approval';
        case UserDestination.rejected:
          if (loc != '/rejected') return '/rejected';
        case UserDestination.welcome:
          if (!publicRoutes.contains(loc)) return '/welcome';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (_, __) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/teacher-login',
        builder: (_, __) => const TeacherLoginScreen(),
      ),
      GoRoute(
        path: '/teacher-register',
        builder: (_, __) => const TeacherRegistrationScreen(),
      ),
      GoRoute(
        path: '/admin-login',
        builder: (_, __) => const AdminLoginScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/pending-approval',
        builder: (_, __) => const PendingApprovalScreen(),
      ),
      GoRoute(
        path: '/rejected',
        builder: (_, __) => const RejectedStatusScreen(),
      ),
      GoRoute(
        path: '/teacher-dashboard',
        builder: (_, __) => const TeacherShellScreen(),
      ),
      GoRoute(
        path: '/admin-dashboard',
        builder: (_, __) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/sync-center',
        builder: (_, __) => const SyncCenterScreen(),
      ),
      GoRoute(
        path: '/offline-sync',
        builder: (_, __) => const OfflineSyncScreen(),
      ),
    ],
  );
});
