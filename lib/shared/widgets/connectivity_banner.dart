import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';

class ConnectivityBanner extends ConsumerWidget {
  const ConnectivityBanner({
    super.key,
    this.onSyncTap,
    this.isOfflineSession = false,
  });

  final VoidCallback? onSyncTap;
  final bool isOfflineSession;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conn = ref.watch(connectivityProvider);
    final status = conn.indicatorStatus;

    final Color bgColor;
    final Color fgColor;
    final IconData icon;
    final String title;

    switch (status) {
      case SyncIndicatorStatus.synchronizing:
        bgColor = const Color(0xFFE0F2FE);
        fgColor = AppTheme.infoBlue;
        icon = Icons.sync_rounded;
        title = 'Synchronizing with ShikshaEdge cloud...';
      case SyncIndicatorStatus.offline:
        bgColor = const Color(0xFFFEF3C7);
        fgColor = AppTheme.warningAmber;
        icon = Icons.cloud_off_rounded;
        title = isOfflineSession
            ? 'Offline Mode (Restored Session)'
            : 'Offline Mode – Changes saved locally';
      case SyncIndicatorStatus.syncFailed:
        bgColor = const Color(0xFFFEE2E2);
        fgColor = AppTheme.errorRed;
        icon = Icons.sync_problem_rounded;
        title = conn.lastError ?? 'Sync failed. Tap retry to try again.';
      case SyncIndicatorStatus.changesPending:
        bgColor = const Color(0xFFDBEAFE);
        fgColor = AppTheme.primaryBlue;
        icon = Icons.cloud_upload_outlined;
        title = '${conn.pendingCount} pending change(s) ready to sync';
      case SyncIndicatorStatus.online:
        bgColor = const Color(0xFFDCFCE7);
        fgColor = AppTheme.successGreen;
        icon = Icons.cloud_done_outlined;
        title = 'Online & Synchronized';
    }

    final syncTimeText = conn.lastSyncAt != null
        ? 'Last synced ${DateFormat('dd MMM, hh:mm a').format(conn.lastSyncAt!.toLocal())}'
        : 'Not yet synced on this device';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fgColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: fgColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: fgColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  syncTimeText,
                  style: TextStyle(
                    color: fgColor.withValues(alpha: 0.85),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          if (conn.isSyncing)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: fgColor,
              ),
            )
          else if (onSyncTap != null)
            TextButton(
              onPressed: onSyncTap,
              style: TextButton.styleFrom(
                foregroundColor: fgColor,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                status == SyncIndicatorStatus.syncFailed ? 'Retry' : 'Sync',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ),
        ],
      ),
    );
  }
}
