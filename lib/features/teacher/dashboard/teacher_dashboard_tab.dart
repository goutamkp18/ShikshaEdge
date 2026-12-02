import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shiksha_edge/core/analytics/classroom_analytics.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/features/teacher/classrooms/classroom_detail_screen.dart';
import 'package:shiksha_edge/features/teacher/students/student_detail_screen.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';
import 'package:shiksha_edge/shared/widgets/connectivity_banner.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';
import 'package:shiksha_edge/shared/widgets/stat_card.dart';
import 'package:shiksha_edge/shared/widgets/status_badge.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  TeacherAnalyticsSummary? _analytics;
  bool _loading = true;
  RealtimeChannel? _realtimeChannel;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadLocalDashboard();
    _initRealtime();
  }

  void _initRealtime() {
    final repo = ref.read(teacherRepositoryProvider);
    _realtimeChannel = repo.subscribeRealtime(
      teacherId: widget.teacherId,
      onRelevantChange: () {
        _debounce?.cancel();
        _debounce = Timer(const Duration(milliseconds: 700), () {
          if (mounted) _syncAndReload();
        });
      },
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    ref.read(teacherRepositoryProvider).unsubscribeRealtime(_realtimeChannel);
    super.dispose();
  }

  Future<void> _loadLocalDashboard() async {
    final repo = ref.read(teacherRepositoryProvider);
    final counts = await repo.getDashboardCounts(widget.teacherId);
    final classrooms = await repo.getClassrooms(widget.teacherId);
    final analytics = await repo.getTeacherAnalytics(widget.teacherId);
    if (mounted) {
      setState(() {
        _counts = counts;
        _classrooms = classrooms;
        _analytics = analytics;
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
    ref.listen<ConnectivityState>(connectivityProvider, (prev, next) {
      if (prev?.isSyncing == true && !next.isSyncing && mounted) {
        _loadLocalDashboard();
      }
    });

    final authState = ref.watch(authControllerProvider);
    final profile = authState.profile!;
    final analytics = _analytics;

    final totalClasses = _counts['classrooms'] ?? 0;
    final totalStudents = _counts['students'] ?? 0;
    final pendingRequests = _counts['pendingRequests'] ?? 0;
    final remediation = _counts['remediation'] ?? 0;
    final onTrack = _counts['onTrack'] ?? 0;
    final peerMentors = _counts['peerMentors'] ?? 0;
    final withMastery = remediation + onTrack + peerMentors;

    final Map<int, List<Classroom>> groupedByGrade = {};
    for (final c in _classrooms) {
      groupedByGrade.putIfAbsent(c.grade, () => []).add(c);
    }
    final sortedGrades = groupedByGrade.keys.toList()..sort();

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
                  label: 'Approved Students',
                  value: '$totalStudents',
                  icon: Icons.groups_rounded,
                  accentColor: AppTheme.secondaryTeal,
                  onTap: () => widget.onNavigateTab(2),
                ),
                StatCard(
                  label: 'Pending Requests',
                  value: '$pendingRequests',
                  icon: Icons.how_to_reg_rounded,
                  accentColor: AppTheme.warningAmber,
                  onTap: () => widget.onNavigateTab(3),
                ),
                StatCard(
                  label: 'Synced Attempts',
                  value: '${analytics?.totalAttempts ?? 0}',
                  icon: Icons.quiz_rounded,
                  accentColor: AppTheme.successGreen,
                  onTap: () => widget.onNavigateTab(2),
                ),
              ],
            ),
            if (analytics != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Classroom Quiz Analytics (Live)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (analytics.totalAttempts == 0)
                        const Text(
                          'No synchronized student quiz attempts yet. When students tap Sync Progress, results appear here automatically.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        )
                      else ...[
                        Row(
                          children: [
                            _MetricPill(
                              'Overall Accuracy',
                              '${analytics.overallAccuracyPercent.toStringAsFixed(1)}%',
                              AppTheme.primaryBlue,
                            ),
                            const SizedBox(width: 8),
                            _MetricPill(
                              'Correct / Incorrect',
                              '${analytics.correctAnswers} / ${analytics.incorrectAnswers}',
                              AppTheme.successGreen,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _MetricPill(
                              'Participation',
                              '${analytics.participatingStudents} of ${analytics.totalApprovedStudents}',
                              AppTheme.secondaryTeal,
                            ),
                            const SizedBox(width: 8),
                            _MetricPill(
                              'Avg Student Acc.',
                              '${analytics.averageStudentAccuracyPercent.toStringAsFixed(1)}%',
                              AppTheme.infoBlue,
                            ),
                          ],
                        ),
                        if (analytics.lastSyncActivity != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Last activity: ${DateFormat('dd MMM yyyy, hh:mm a').format(analytics.lastSyncActivity!.toLocal())}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              if (analytics.studentsNeedingAttention.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Students Requiring Attention',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.errorRed,
                  ),
                ),
                const SizedBox(height: 8),
                ...analytics.studentsNeedingAttention.map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        onTap: () => Navigator.of(context)
                            .push(
                              MaterialPageRoute(
                                builder: (_) => StudentDetailScreen(
                                  student: row.student,
                                  teacherId: widget.teacherId,
                                ),
                              ),
                            )
                            .then((_) => _loadLocalDashboard()),
                        leading: const Icon(Icons.warning_amber_rounded,
                            color: AppTheme.errorRed),
                        title: Text(
                          row.student.fullName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${row.attempts} attempts • Accuracy ${row.accuracyPercent?.toStringAsFixed(1) ?? '--'}%',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                      ),
                    ),
                  ),
                ),
              ],
            ],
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
                        'No student mastery records have been synced yet. Sync classroom data to view BKT analytics.',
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
                          _LegendDot(
                              'Remediation ($remediation)', AppTheme.errorRed),
                          _LegendDot(
                              'On Track ($onTrack)', AppTheme.primaryBlue),
                          _LegendDot('Peer Mentors ($peerMentors)',
                              AppTheme.successGreen),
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
                    onPressed: () => context.push('/offline-sync'),
                    icon: const Icon(Icons.qr_code_2_rounded),
                    label: const Text('Offline QR Sync'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => widget.onNavigateTab(3),
                    icon: const Icon(Icons.how_to_reg_rounded),
                    label: Text(
                      pendingRequests > 0
                          ? 'Requests ($pendingRequests)'
                          : 'Join Requests',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => context.push('/sync-center'),
                icon: const Icon(Icons.sync_alt_rounded),
                label: const Text('Synchronization Center'),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Classrooms by Grade',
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
              ...sortedGrades.map((grade) {
                final list = groupedByGrade[grade]!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6, top: 4),
                      child: Text(
                        'Grade $grade (${list.length})',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ),
                    ...list.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            onTap: () => Navigator.of(context)
                                .push(
                                  MaterialPageRoute(
                                    builder: (_) => ClassroomDetailScreen(
                                      classroomId: c.id,
                                      teacherId: widget.teacherId,
                                    ),
                                  ),
                                )
                                .then((_) => _loadLocalDashboard()),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    c.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                                StatusBadge.fromSyncStatus(c.syncStatus),
                              ],
                            ),
                            subtitle: Text(
                              '${c.subject != null ? '${c.subject} • ' : ''}Code: ${c.classroomCode} • ${c.studentCount} approved • ${c.pendingRequestCount} pending',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
          ],
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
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
