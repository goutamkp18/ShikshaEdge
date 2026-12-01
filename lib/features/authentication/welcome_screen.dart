import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/auth_session_state.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final conn = ref.watch(connectivityProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Grades 3–8',
                      style: TextStyle(
                        color: AppTheme.primaryBlue,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        conn.isOnline
                            ? Icons.wifi_rounded
                            : Icons.wifi_off_rounded,
                        size: 16,
                        color: conn.isOnline
                            ? AppTheme.successGreen
                            : AppTheme.warningAmber,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        conn.isOnline ? 'Online' : 'Offline',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: conn.isOnline
                              ? AppTheme.successGreen
                              : AppTheme.warningAmber,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 36),
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primaryBlue, AppTheme.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryBlue.withValues(alpha: 0.25),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    size: 44,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'ShikshaEdge',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Personalized Learning & Classroom Companion for Teachers and Administrators',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  color: AppTheme.textSecondary,
                  height: 1.45,
                ),
              ),
              if (authState.mode == AuthMode.sessionExpired) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.warningAmber.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lock_clock_rounded,
                          color: AppTheme.warningAmber),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Your offline session expired. Please sign in online to refresh access.',
                          style: TextStyle(
                            color: AppTheme.warningAmber,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 36),
              FilledButton.icon(
                onPressed: () => context.push('/teacher-login'),
                icon: const Icon(Icons.login_rounded),
                label: const Text('Teacher Login'),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => context.push('/teacher-register'),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('Teacher Registration'),
              ),
              const SizedBox(height: 28),
              const Row(
                children: [
                  Expanded(child: Divider(color: AppTheme.borderSlate)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'ADMINISTRATION',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: AppTheme.borderSlate)),
                ],
              ),
              const SizedBox(height: 18),
              Card(
                child: ListTile(
                  onTap: () => context.push('/admin-login'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryDark.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: AppTheme.primaryDark,
                    ),
                  ),
                  title: const Text(
                    'Admin Login',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Review and approve teacher registrations',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Offline-first architecture: previously signed-in approved users can continue working offline and sync automatically when internet returns.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
