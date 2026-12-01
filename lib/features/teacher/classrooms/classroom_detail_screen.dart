import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shiksha_edge/core/analytics/classroom_analytics.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/features/teacher/students/student_detail_screen.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/classroom_join_request.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';
import 'package:shiksha_edge/shared/widgets/status_badge.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ClassroomDetailScreen extends ConsumerStatefulWidget {
  const ClassroomDetailScreen({
    super.key,
    required this.classroomId,
    required this.teacherId,
  });

  final String classroomId;
  final String teacherId;

  @override
  ConsumerState<ClassroomDetailScreen> createState() =>
      _ClassroomDetailScreenState();
}

class _ClassroomDetailScreenState extends ConsumerState<ClassroomDetailScreen> {
  Classroom? _classroom;
  ClassroomAnalyticsSummary? _analytics;
  List<ClassroomJoinRequest> _requests = const [];
  bool _loading = true;
  String? _busyRequestId;
  RealtimeChannel? _realtimeChannel;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
    _realtimeChannel = ref.read(teacherRepositoryProvider).subscribeRealtime(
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

  Future<void> _load() async {
    final repo = ref.read(teacherRepositoryProvider);
    final classroom = await repo.getClassroomById(widget.classroomId);
    final analytics = classroom != null
        ? await repo.getClassroomAnalytics(widget.teacherId, classroom)
        : null;
    final requests = await repo.getJoinRequests(
      widget.teacherId,
      classroomId: widget.classroomId,
    );
    if (mounted) {
      setState(() {
        _classroom = classroom;
        _analytics = analytics;
        _requests = requests;
        _loading = false;
      });
    }
  }

  Future<void> _syncAndReload() async {
    await ref.read(teacherRepositoryProvider).syncNow(widget.teacherId);
    await _load();
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Classroom code "$code" copied.')),
      );
    }
  }

  Future<void> _shareInvite(Classroom classroom) async {
    final subjectPart = classroom.subject != null && classroom.subject!.isNotEmpty
        ? ' (${classroom.subject})'
        : '';
    final message =
        'Join "${classroom.name}"$subjectPart for Grade ${classroom.grade} on the ShikshaEdge Student app.\nClassroom Code: ${classroom.classroomCode}';
    await Clipboard.setData(ClipboardData(text: message));
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Share Classroom Code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'The invite message below has been copied to your clipboard. Share it with your students:',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderSlate),
              ),
              child: SelectableText(
                message,
                style: const TextStyle(fontSize: 13.5, height: 1.4),
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _reviewRequest(
    ClassroomJoinRequest req,
    JoinRequestStatus decision,
  ) async {
    String? reason;
    if (decision == JoinRequestStatus.rejected) {
      final ctrl = TextEditingController();
      reason = await showDialog<String?>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Reject Join Request'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reject ${req.studentName}?'),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                  labelText: 'Reason (optional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRed),
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: const Text('Reject'),
            ),
          ],
        ),
      );
      ctrl.dispose();
      if (reason == null) return;
    }

    setState(() => _busyRequestId = req.requestId);
    try {
      final updated = await ref
          .read(teacherRepositoryProvider)
          .reviewJoinRequestOfflineFirst(
            teacherId: widget.teacherId,
            request: req,
            decision: decision,
            rejectionReason: reason,
          );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updated.isAwaitingSync
                  ? '${req.studentName}: ${decision.value} saved offline (Awaiting Sync).'
                  : '${req.studentName}: ${decision.value}.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update request: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyRequestId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final classroom = _classroom;
    final analytics = _analytics;
    final pendingRequests = _requests
        .where((r) => r.status == JoinRequestStatus.pending)
        .toList();
    final rejectedRequests = _requests
        .where((r) => r.status == JoinRequestStatus.rejected)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(classroom?.name ?? 'Classroom Details'),
        actions: [
          IconButton(
            tooltip: 'Sync & Refresh',
            icon: const Icon(Icons.sync_rounded),
            onPressed: _syncAndReload,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : classroom == null
              ? const Center(child: Text('Classroom not found.'))
              : RefreshIndicator(
                  onRefresh: _syncAndReload,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      classroom.name,
                                      style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  StatusBadge(
                                    label: classroom.isActive
                                        ? 'Active'
                                        : 'Inactive',
                                    color: classroom.isActive
                                        ? AppTheme.successGreen
                                        : AppTheme.textSecondary,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Grade ${classroom.grade}'
                                '${classroom.section != null ? ' • Section ${classroom.section}' : ''}'
                                '${classroom.subject != null ? ' • ${classroom.subject}' : ''}'
                                ' • ${classroom.academicYear}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              if (classroom.schoolName != null &&
                                  classroom.schoolName!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  classroom.schoolName!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.primaryBlue,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryBlue
                                      .withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppTheme.primaryBlue
                                        .withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Classroom Join Code',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.textSecondary,
                                            ),
                                          ),
                                          SelectableText(
                                            classroom.classroomCode,
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 1.2,
                                              color: AppTheme.primaryBlue,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Copy Code',
                                      onPressed: () =>
                                          _copyCode(classroom.classroomCode),
                                      icon: const Icon(Icons.copy_rounded),
                                    ),
                                    IconButton(
                                      tooltip: 'Share Code',
                                      onPressed: () => _shareInvite(classroom),
                                      icon: const Icon(Icons.share_rounded),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  _MiniCount(
                                    label: 'Approved',
                                    value:
                                        '${analytics?.approvedStudents.length ?? 0}',
                                    color: AppTheme.successGreen,
                                  ),
                                  const SizedBox(width: 8),
                                  _MiniCount(
                                    label: 'Attempts',
                                    value: '${analytics?.totalAttempts ?? 0}',
                                    color: AppTheme.primaryBlue,
                                  ),
                                  const SizedBox(width: 8),
                                  _MiniCount(
                                    label: 'Accuracy',
                                    value: (analytics?.totalAttempts ?? 0) > 0
                                        ? '${analytics!.accuracyPercent.toStringAsFixed(1)}%'
                                        : '--',
                                    color: AppTheme.secondaryTeal,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (analytics != null &&
                          analytics.subjectBreakdown.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        const Text(
                          'Subject-wise Performance',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: analytics.subjectBreakdown
                                  .map((b) => _BreakdownBar(b))
                                  .toList(),
                            ),
                          ),
                        ),
                      ],
                      if (analytics != null &&
                          analytics.topicBreakdown.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        const Text(
                          'Topic-wise Performance',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: analytics.topicBreakdown
                                  .take(8)
                                  .map((b) => _BreakdownBar(b))
                                  .toList(),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Text(
                        'Student Performance (${analytics?.studentRows.length ?? 0})',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      if (analytics == null || analytics.studentRows.isEmpty)
                        const EmptyStateCard(
                          icon: Icons.people_outline_rounded,
                          title: 'No Approved Students Yet',
                          subtitle:
                              'Students appear here only after submitting a join request in the Student app and receiving your approval.',
                        )
                      else
                        ...analytics.studentRows.map(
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
                                          classroomName: classroom.name,
                                          classroomClassId: classroom.classId,
                                        ),
                                      ),
                                    )
                                    .then((_) => _load()),
                                leading: CircleAvatar(
                                  backgroundColor: AppTheme.primaryBlue
                                      .withValues(alpha: 0.12),
                                  child: Text(
                                    row.student.fullName.isNotEmpty
                                        ? row.student.fullName[0].toUpperCase()
                                        : 'S',
                                    style: const TextStyle(
                                      color: AppTheme.primaryBlue,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  row.student.fullName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                subtitle: Text(
                                  row.hasActivity
                                      ? '${row.attempts} attempts • ${row.correct} correct • Acc: ${row.accuracyPercent!.toStringAsFixed(1)}%'
                                      : 'No Activity Yet',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: row.hasActivity
                                        ? AppTheme.textSecondary
                                        : AppTheme.warningAmber,
                                  ),
                                ),
                                trailing:
                                    const Icon(Icons.chevron_right_rounded),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 18),
                      Text(
                        'Pending Join Requests (${pendingRequests.length})',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (pendingRequests.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(14),
                            child: Text(
                              'No pending join requests for this classroom.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        )
                      else
                        ...pendingRequests.map(
                          (req) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            req.studentName,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (req.isAwaitingSync)
                                          const StatusBadge(
                                            label: 'Awaiting Sync',
                                            color: AppTheme.warningAmber,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Grade ${req.resolvedGrade ?? '-'} • ${req.studentSchoolName ?? 'School not set'} • ${DateFormat('dd MMM').format(req.requestedAt.toLocal())}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    if (!req.isAwaitingSync) ...[
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed:
                                                  _busyRequestId == req.requestId
                                                      ? null
                                                      : () => _reviewRequest(
                                                            req,
                                                            JoinRequestStatus
                                                                .rejected,
                                                          ),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    AppTheme.errorRed,
                                              ),
                                              child: const Text('Reject'),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: FilledButton(
                                              onPressed:
                                                  _busyRequestId == req.requestId
                                                      ? null
                                                      : () => _reviewRequest(
                                                            req,
                                                            JoinRequestStatus
                                                                .approved,
                                                          ),
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    AppTheme.successGreen,
                                              ),
                                              child: const Text('Approve'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (rejectedRequests.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Text(
                          'Rejected Requests (${rejectedRequests.length})',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...rejectedRequests.map(
                          (req) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                title: Text(req.studentName),
                                subtitle: Text(
                                  req.rejectionReason != null &&
                                          req.rejectionReason!.isNotEmpty
                                      ? 'Reason: ${req.rejectionReason}'
                                      : 'Rejected on ${DateFormat('dd MMM yyyy').format((req.reviewedAt ?? req.requestedAt).toLocal())}',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                                trailing: req.isAwaitingSync
                                    ? const StatusBadge(
                                        label: 'Awaiting Sync',
                                        color: AppTheme.warningAmber,
                                      )
                                    : const StatusBadge(
                                        label: 'Rejected',
                                        color: AppTheme.errorRed,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}

class _BreakdownBar extends StatelessWidget {
  const _BreakdownBar(this.stat);

  final BreakdownStat stat;

  @override
  Widget build(BuildContext context) {
    final ratio = (stat.accuracyPercent / 100.0).clamp(0.0, 1.0);
    final color = stat.accuracyPercent >= 80
        ? AppTheme.successGreen
        : (stat.accuracyPercent >= 50
            ? AppTheme.primaryBlue
            : AppTheme.errorRed);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  stat.label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${stat.correct}/${stat.attempts} (${stat.accuracyPercent.toStringAsFixed(1)}%)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              color: color,
              backgroundColor: AppTheme.borderSlate,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniCount extends StatelessWidget {
  const _MiniCount({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
                fontSize: 17,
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
