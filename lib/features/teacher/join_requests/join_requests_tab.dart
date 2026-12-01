import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/classroom_join_request.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';
import 'package:shiksha_edge/shared/widgets/status_badge.dart';

class JoinRequestsTab extends ConsumerStatefulWidget {
  const JoinRequestsTab({super.key, required this.teacherId});

  final String teacherId;

  @override
  ConsumerState<JoinRequestsTab> createState() => _JoinRequestsTabState();
}

class _JoinRequestsTabState extends ConsumerState<JoinRequestsTab> {
  List<ClassroomJoinRequest> _requests = const [];
  bool _loading = true;
  String _statusFilter = 'pending'; // 'pending' | 'approved' | 'rejected' | 'all'
  String? _busyRequestId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await ref
        .read(teacherRepositoryProvider)
        .getJoinRequests(widget.teacherId);
    if (mounted) {
      setState(() {
        _requests = rows;
        _loading = false;
      });
    }
  }

  Future<void> _syncAndReload() async {
    await ref.read(teacherRepositoryProvider).syncNow(widget.teacherId);
    await _load();
  }

  Future<void> _approve(ClassroomJoinRequest req) async {
    setState(() => _busyRequestId = req.requestId);
    try {
      final updated = await ref
          .read(teacherRepositoryProvider)
          .reviewJoinRequestOfflineFirst(
            teacherId: widget.teacherId,
            request: req,
            decision: JoinRequestStatus.approved,
          );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updated.isAwaitingSync
                  ? '${req.studentName} approved offline (Awaiting Sync).'
                  : '${req.studentName} approved and added to ${req.classroomName}.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not approve request: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyRequestId = null);
    }
  }

  Future<void> _reject(ClassroomJoinRequest req) async {
    final controller = TextEditingController();
    final reason = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Join Request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reject ${req.studentName} from ${req.classroomName}?',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                hintText: 'e.g., Wrong section or school mismatch',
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
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null) return;

    setState(() => _busyRequestId = req.requestId);
    try {
      final updated = await ref
          .read(teacherRepositoryProvider)
          .reviewJoinRequestOfflineFirst(
            teacherId: widget.teacherId,
            request: req,
            decision: JoinRequestStatus.rejected,
            rejectionReason: reason,
          );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updated.isAwaitingSync
                  ? 'Rejection saved offline (Awaiting Sync).'
                  : 'Join request from ${req.studentName} rejected.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not reject request: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyRequestId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _requests.where((r) {
      if (_statusFilter == 'all') return true;
      return r.status.value == _statusFilter;
    }).toList();

    final pendingCount =
        _requests.where((r) => r.status == JoinRequestStatus.pending).length;

    return RefreshIndicator(
      onRefresh: _syncAndReload,
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                _FilterChip(
                  label: 'Pending ($pendingCount)',
                  selected: _statusFilter == 'pending',
                  onTap: () => setState(() => _statusFilter = 'pending'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Approved',
                  selected: _statusFilter == 'approved',
                  onTap: () => setState(() => _statusFilter = 'approved'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Rejected',
                  selected: _statusFilter == 'rejected',
                  onTap: () => setState(() => _statusFilter = 'rejected'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'All (${_requests.length})',
                  selected: _statusFilter == 'all',
                  onTap: () => setState(() => _statusFilter = 'all'),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          EmptyStateCard(
                            icon: Icons.how_to_reg_outlined,
                            title: _statusFilter == 'pending'
                                ? 'No Pending Join Requests'
                                : 'No Join Requests Found',
                            subtitle:
                                'Students join classrooms from the ShikshaEdge Student app using discovery or your classroom code. Pull down to refresh.',
                            actionLabel: 'Sync Requests',
                            onAction: _syncAndReload,
                          ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: filtered.length,
                        itemBuilder: (ctx, i) {
                          final req = filtered[i];
                          final isBusy = _busyRequestId == req.requestId;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _JoinRequestCard(
                              request: req,
                              isBusy: isBusy,
                              onApprove: () => _approve(req),
                              onReject: () => _reject(req),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _JoinRequestCard extends StatelessWidget {
  const _JoinRequestCard({
    required this.request,
    required this.isBusy,
    required this.onApprove,
    required this.onReject,
  });

  final ClassroomJoinRequest request;
  final bool isBusy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final statusBadge = switch (request.status) {
      JoinRequestStatus.pending => const StatusBadge(
          label: 'Pending',
          color: AppTheme.warningAmber,
          icon: Icons.hourglass_top_rounded,
        ),
      JoinRequestStatus.approved => const StatusBadge(
          label: 'Approved',
          color: AppTheme.successGreen,
          icon: Icons.check_circle_outline_rounded,
        ),
      JoinRequestStatus.rejected => const StatusBadge(
          label: 'Rejected',
          color: AppTheme.errorRed,
          icon: Icons.cancel_outlined,
        ),
      JoinRequestStatus.cancelled => const StatusBadge(
          label: 'Cancelled',
          color: AppTheme.textSecondary,
        ),
    };

    final identifier = request.studentIdentifier?.isNotEmpty == true
        ? request.studentIdentifier!
        : request.studentId;
    final dateStr =
        DateFormat('dd MMM yyyy, hh:mm a').format(request.requestedAt.toLocal());

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor:
                      AppTheme.primaryBlue.withValues(alpha: 0.12),
                  child: Text(
                    request.studentName.isNotEmpty
                        ? request.studentName[0].toUpperCase()
                        : 'S',
                    style: const TextStyle(
                      color: AppTheme.primaryBlue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.studentName,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ID: $identifier',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    statusBadge,
                    if (request.isAwaitingSync) ...[
                      const SizedBox(height: 4),
                      const StatusBadge(
                        label: 'Awaiting Sync',
                        color: AppTheme.warningAmber,
                        icon: Icons.sync_problem_rounded,
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.class_outlined,
              label: 'Classroom',
              value: request.classroomName +
                  (request.classroomSection != null
                      ? ' (Sec ${request.classroomSection})'
                      : ''),
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.school_outlined,
              label: 'Student School',
              value: request.studentSchoolName?.isNotEmpty == true
                  ? request.studentSchoolName!
                  : 'Not specified',
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.grade_outlined,
              label: 'Student Grade',
              value: request.resolvedGrade != null
                  ? 'Grade ${request.resolvedGrade}'
                  : 'Not specified',
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.schedule_rounded,
              label: 'Requested',
              value: dateStr,
            ),
            if (request.rejectionReason != null &&
                request.rejectionReason!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Reason: ${request.rejectionReason}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.errorRed,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            if (request.status == JoinRequestStatus.pending &&
                !request.isAwaitingSync) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isBusy ? null : onReject,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.errorRed,
                        side: const BorderSide(color: AppTheme.errorRed),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: isBusy ? null : onApprove,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.successGreen,
                      ),
                      icon: isBusy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Approve'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppTheme.textSecondary),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 12.5,
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppTheme.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
