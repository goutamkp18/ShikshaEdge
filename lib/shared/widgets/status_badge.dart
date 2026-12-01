import 'package:flutter/material.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/teacher_profile.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  factory StatusBadge.fromSyncStatus(RecordSyncStatus status) {
    switch (status) {
      case RecordSyncStatus.synced:
        return const StatusBadge(
          label: 'Synced',
          color: AppTheme.successGreen,
          icon: Icons.cloud_done_outlined,
        );
      case RecordSyncStatus.pendingCreate:
      case RecordSyncStatus.pendingUpdate:
        return const StatusBadge(
          label: 'Pending Sync',
          color: AppTheme.warningAmber,
          icon: Icons.schedule_rounded,
        );
      case RecordSyncStatus.pendingDelete:
        return const StatusBadge(
          label: 'Pending Delete',
          color: AppTheme.errorRed,
          icon: Icons.delete_outline_rounded,
        );
      case RecordSyncStatus.conflict:
        return const StatusBadge(
          label: 'Conflict',
          color: AppTheme.errorRed,
          icon: Icons.warning_amber_rounded,
        );
    }
  }

  factory StatusBadge.fromApprovalStatus(ApprovalStatus status) {
    switch (status) {
      case ApprovalStatus.approved:
        return const StatusBadge(
          label: 'Approved',
          color: AppTheme.successGreen,
          icon: Icons.verified_rounded,
        );
      case ApprovalStatus.rejected:
        return const StatusBadge(
          label: 'Rejected',
          color: AppTheme.errorRed,
          icon: Icons.cancel_outlined,
        );
      case ApprovalStatus.suspended:
        return const StatusBadge(
          label: 'Suspended',
          color: AppTheme.errorRed,
          icon: Icons.block_rounded,
        );
      case ApprovalStatus.pending:
        return const StatusBadge(
          label: 'Pending',
          color: AppTheme.warningAmber,
          icon: Icons.hourglass_top_rounded,
        );
    }
  }

  factory StatusBadge.fromBktCategory(BktCategory category) {
    switch (category) {
      case BktCategory.remediation:
        return const StatusBadge(
          label: 'Needs Remediation',
          color: AppTheme.errorRed,
          icon: Icons.priority_high_rounded,
        );
      case BktCategory.onTrack:
        return const StatusBadge(
          label: 'On Track',
          color: AppTheme.primaryBlue,
          icon: Icons.trending_up_rounded,
        );
      case BktCategory.peerMentor:
        return const StatusBadge(
          label: 'Peer Mentor',
          color: AppTheme.successGreen,
          icon: Icons.workspace_premium_rounded,
        );
      case BktCategory.noData:
        return const StatusBadge(
          label: 'No Data',
          color: AppTheme.textSecondary,
          icon: Icons.help_outline_rounded,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
