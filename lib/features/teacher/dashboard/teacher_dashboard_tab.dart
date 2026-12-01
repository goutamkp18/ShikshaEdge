import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/qr_transfer.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';
import 'package:shiksha_edge/shared/widgets/connectivity_banner.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';
import 'package:shiksha_edge/shared/widgets/stat_card.dart';
import 'package:shiksha_edge/shared/widgets/status_badge.dart';

class TeacherDashboardTab extends ConsumerStatefulWidget {
  const TeacherDashboardTab({
    super.key,
    required this.teacherId,
    required this.onNavigateTab,
  });

  final String teacherId;
  final ValueChanged<int> onNavigateTab;

  @override
  ConsumerState<TeacherDashboardTab> createState() =>
      _TeacherDashboardTabState();
}

class _TeacherDashboardTabState extends ConsumerState<TeacherDashboardTab> {
  Map<String, int> _counts = const {};
  List<Classroom> _classrooms = const [];
  List<QrProgressTransfer> _recentTransfers = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLocalDashboard();
  }

  Future<void> _loadLocalDashboard() async {
    final repo = ref.read(teacherRepositoryProvider);
    final counts = await repo.getDashboardCounts(widget.teacherId);
    final classrooms = await repo.getClassrooms(widget.teacherId);
    final transfers = await repo.getQrTransfers(widget.teacherId);
    if (mounted) {
      setState(() {
        _counts = counts;
        _classrooms = classrooms;
        _recentTransfers = transfers.take(4).toList();
        _loading = false;
      });
    }
  }

  Future<void> _syncAndReload() async {
    await ref.read(teacherRepositoryProvider).syncNow(widget.teacherId);
    await _loadLocalDashboard();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final profile = authState.profile!;

    final totalClasses = _counts['classrooms'] ?? 0;
    final totalStudents = _counts['students'] ?? 0;
    final remediation = _counts['remediation'] ?? 0;
    final onTrack = _counts['onTrack'] ?? 0;
    final peerMentors = _counts['peerMentors'] ?? 0;
    final withMastery = remediation + onTrack + peerMentors;

    return RefreshIndicator(
      onRefresh: _syncAndReload,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ConnectivityBanner(
            isOfflineSession: authState.isOfflineSession,
            onSyncTap: _syncAndReload,
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor:
                        AppTheme.primaryBlue.withValues(alpha: 0.12),
                    child: Text(
                      profile.fullName.isNotEmpty
                          ? profile.fullName[0].toUpperCase()
                          : 'T',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, ${profile.fullName}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          profile.schoolName,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                        if (profile.district != null || profile.state != null)
                          Text(
                            [profile.district, profile.state]
                                .whereType<String>()
                                .where((s) => s.isNotEmpty)
                                .join(', '),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else ...[
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.32,
              children: [
                StatCard(
                  label: 'Total Classrooms',
                  value: '$totalClasses',
                  icon: Icons.class_rounded,
                  onTap: () => widget.onNavigateTab(1),
                ),
                StatCard(
                  label: 'Total Students',
                  value: '$totalStudents',
                  icon: Icons.groups_rounded,
                  accentColor: AppTheme.secondaryTeal,
                  onTap: () => widget.onNavigateTab(2),
                ),
                StatCard(
                  label: 'Needs Remediation',
                  value: '$remediation',
                  icon: Icons.priority_high_rounded,
                  accentColor: AppTheme.errorRed,
                  onTap: () => widget.onNavigateTab(2),
                ),
                StatCard(
                  label: 'Peer Mentors',
                  value: '$peerMentors',
                  icon: Icons.workspace_premium_rounded,
                  accentColor: AppTheme.successGreen,
                  onTap: () => widget.onNavigateTab(2),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BKT Learning Progress Overview',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (withMastery == 0)
                      const Text(
                        'No real student mastery records have been synced or transferred via QR yet. Scan a student progress QR code or sync classroom data to view BKT analytics.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                          height: 1.45,
                        ),
                      )
                    else ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          height: 12,
                          child: Row(
                            children: [
                              if (remediation > 0)
                                Expanded(
                                  flex: remediation,
                                  child: Container(color: AppTheme.errorRed),
                                ),
                              if (onTrack > 0)
                                Expanded(
                                  flex: onTrack,
                                  child: Container(color: AppTheme.primaryBlue),
                                ),
                              if (peerMentors > 0)
                                Expanded(
                                  flex: peerMentors,
                                  child: Container(color: AppTheme.successGreen),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        children: [
                          _LegendDot('Remediation ($remediation)', AppTheme.errorRed),
                          _LegendDot('On Track ($onTrack)', AppTheme.primaryBlue),
                          _LegendDot('Peer Mentors ($peerMentors)', AppTheme.successGreen),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => context.push('/qr-scanner'),
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: const Text('Scan QR'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/sync-center'),
                    icon: const Icon(Icons.sync_alt_rounded),
                    label: const Text('Sync Center'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Classroom Overview',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            if (_classrooms.isEmpty)
              EmptyStateCard(
                icon: Icons.class_outlined,
                title: 'No Classrooms Yet',
                subtitle:
                    'Create a classroom for Grades 3–8 (works offline too) or sync existing classrooms.',
                actionLabel: 'Go to Classrooms',
                onAction: () => widget.onNavigateTab(1),
              )
            else
              ..._classrooms.take(4).map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: ListTile(
                          onTap: () => widget.onNavigateTab(1),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  c.name,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              StatusBadge.fromSyncStatus(c.syncStatus),
                            ],
                          ),
                          subtitle: Text(
                            'Grade ${c.grade}${c.section != null ? ' • Sec ${c.section}' : ''} • Code: ${c.classroomCode} • ${c.studentCount} student(s)',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ),
                    ),
                  ),
            if (_recentTransfers.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Recent QR Progress Transfers',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ..._recentTransfers.map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.qr_code_2_rounded,
                          color: AppTheme.primaryBlue),
                      title: Text(
                        t.studentName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Mastery: ${t.bktMasteryScore?.toStringAsFixed(0) ?? '--'}% • ${DateFormat('dd MMM, hh:mm a').format(t.scannedAt.toLocal())}',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      trailing: StatusBadge.fromSyncStatus(t.syncStatus),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
