import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/teacher_profile.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';

class TeacherProfileTab extends ConsumerWidget {
  const TeacherProfileTab({super.key, required this.profile});

  final TeacherProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.fullName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  profile.email,
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
                const Divider(height: 24),
                _InfoTile(Icons.apartment_rounded, 'School', profile.schoolName),
                if (profile.schoolLocation != null &&
                    profile.schoolLocation!.isNotEmpty)
                  _InfoTile(Icons.location_on_outlined, 'Address',
                      profile.schoolLocation!),
                if (profile.district != null || profile.state != null)
                  _InfoTile(
                    Icons.map_outlined,
                    'District / State',
                    [profile.district, profile.state]
                        .whereType<String>()
                        .where((s) => s.isNotEmpty)
                        .join(', '),
                  ),
                if (profile.schoolType != null &&
                    profile.schoolType!.isNotEmpty)
                  _InfoTile(
                      Icons.domain_outlined, 'School Type', profile.schoolType!),
                if (profile.contactNumber != null &&
                    profile.contactNumber!.isNotEmpty)
                  _InfoTile(
                      Icons.phone_outlined, 'Phone', profile.contactNumber!),
                if (profile.gradesTaught.isNotEmpty)
                  _InfoTile(
                    Icons.school_outlined,
                    'Grades Taught',
                    profile.gradesTaught.map((g) => 'Grade $g').join(', '),
                  ),
                _InfoTile(
                  Icons.verified_user_outlined,
                  'Session Mode',
                  authState.isOfflineSession
                      ? 'Offline (Cached Valid Session)'
                      : 'Online Authenticated',
                ),
                if (authState.lastAuthenticatedAt != null)
                  _InfoTile(
                    Icons.access_time_rounded,
                    'Last Verified',
                    DateFormat('dd MMM yyyy, hh:mm a')
                        .format(authState.lastAuthenticatedAt!.toLocal()),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => context.push('/sync-center'),
          icon: const Icon(Icons.sync_alt_rounded),
          label: const Text('Open Sync & Conflict Center'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.errorRed,
            side: const BorderSide(color: AppTheme.errorRed),
          ),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Sign Out'),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryBlue),
          const SizedBox(width: 10),
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
