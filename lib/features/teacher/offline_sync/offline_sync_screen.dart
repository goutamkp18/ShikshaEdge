import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/features/teacher/offline_sync/generate_teacher_qr_screen.dart';
import 'package:shiksha_edge/features/teacher/offline_sync/scan_student_qr_screen.dart';
import 'package:shiksha_edge/models/qr_sync_payload.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';
import 'package:shiksha_edge/shared/widgets/connectivity_banner.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';
import 'package:shiksha_edge/shared/widgets/stat_card.dart';
import 'package:shiksha_edge/shared/widgets/status_badge.dart';

class OfflineSyncScreen extends ConsumerStatefulWidget {
  const OfflineSyncScreen({super.key});

  @override
  ConsumerState<OfflineSyncScreen> createState() => _OfflineSyncScreenState();
}

class _OfflineSyncScreenState extends ConsumerState<OfflineSyncScreen> {
  Map<String, int> _stats = const {};
  List<QrSyncHistoryItem> _history = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final teacherId = ref.read(authControllerProvider).profile?.id;
    if (teacherId == null) return;
    final repo = ref.read(teacherRepositoryProvider);
    final stats = await repo.getQrSyncStats(teacherId);
    final history = await repo.getQrSyncHistory(teacherId);
    if (mounted) {
      setState(() {
        _stats = stats;
        _history = history;
        _loading = false;
      });
    }
  }

  Future<void> _syncNow() async {
    final teacherId = ref.read(authControllerProvider).profile?.id;
    if (teacherId == null) return;
    final res = await ref.read(teacherRepositoryProvider).syncNow(teacherId);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.errorMessage ??
              'Synced ${res.syncedCount}, Failed ${res.failedCount}.',
        ),
      ),
    );
  }

  Future<void> _openScanStudentQr() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ScanStudentQrScreen()),
    );
    await _load();
  }

  Future<void> _openGenerateTeacherQr() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const GenerateTeacherQrScreen()),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final conn = ref.watch(connectivityProvider);

    final pendingQrSync = _stats['pendingQrSync'] ?? 0;
    final receivedRecords = _stats['receivedRecords'] ?? 0;
    final lastSyncText = conn.lastSyncAt != null
        ? DateFormat('dd MMM, hh:mm a').format(conn.lastSyncAt!.toLocal())
        : 'Not yet';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline QR Sync'),
        actions: [
          IconButton(
            tooltip: 'Sync to Supabase',
            icon: const Icon(Icons.sync_rounded),
            onPressed: _syncNow,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _syncNow,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ConnectivityBanner(
              isOfflineSession: authState.isOfflineSession,
              onSyncTap: _syncNow,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _openScanStudentQr,
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: const Text('Scan Student QR'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openGenerateTeacherQr,
                    icon: const Icon(Icons.qr_code_2_rounded),
                    label: const Text('Generate Teacher QR'),
                  ),
                ),
              ],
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
                childAspectRatio: 1.35,
                children: [
                  StatCard(
                    label: 'Pending Internet Sync',
                    value: '$pendingQrSync',
                    icon: Icons.cloud_upload_outlined,
                    accentColor: AppTheme.warningAmber,
                  ),
                  StatCard(
                    label: 'Received Records',
                    value: '$receivedRecords',
                    icon: Icons.download_done_rounded,
                    accentColor: AppTheme.successGreen,
                  ),
                  StatCard(
                    label: 'QR Transfers',
                    value: '${_history.length}',
                    icon: Icons.swap_horiz_rounded,
                    accentColor: AppTheme.primaryBlue,
                  ),
                  StatCard(
                    label: 'Sync Status',
                    value: conn.isOnline ? 'Online' : 'Offline',
                    icon: conn.isOnline
                        ? Icons.wifi_rounded
                        : Icons.wifi_off_rounded,
                    accentColor: conn.isOnline
                        ? AppTheme.secondaryTeal
                        : AppTheme.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.history_rounded,
                      color: AppTheme.primaryBlue),
                  title: const Text(
                    'Last Successful Synchronization',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(lastSyncText),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'QR Synchronization History',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              if (_history.isEmpty)
                const EmptyStateCard(
                  icon: Icons.qr_code_2_outlined,
                  title: 'No QR Transfers Yet',
                  subtitle:
                      'Scan a student QR code to import offline learning records, or generate a teacher QR to share classroom updates.',
                )
              else
                ..._history.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _HistoryCard(item: item),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item});

  final QrSyncHistoryItem item;

  @override
  Widget build(BuildContext context) {
    final isIncoming = item.direction == 'student_to_teacher';
    final dateStr =
        DateFormat('dd MMM yyyy, hh:mm a').format(item.createdAt.toLocal());

    final badgeColor = switch (item.status) {
      QrSyncTransferStatus.synced => AppTheme.successGreen,
      QrSyncTransferStatus.awaitingInternetSync => AppTheme.warningAmber,
      QrSyncTransferStatus.imported ||
      QrSyncTransferStatus.received =>
        AppTheme.infoBlue,
      QrSyncTransferStatus.pending => AppTheme.textSecondary,
      QrSyncTransferStatus.failed => AppTheme.errorRed,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isIncoming
                      ? Icons.qr_code_scanner_rounded
                      : Icons.qr_code_2_rounded,
                  size: 20,
                  color: AppTheme.primaryBlue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.counterpartyName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                StatusBadge(label: item.status.label, color: badgeColor),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${isIncoming ? 'Student → Teacher' : 'Teacher → Student'} • ID: ${item.counterpartyId}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 3),
            Text(
              'Date: $dateStr • Records: ${item.totalRecords}'
              '${item.duplicateSkippedCount > 0 ? ' (${item.duplicateSkippedCount} duplicate skipped)' : ''}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondary,
              ),
            ),
            if (item.errorDetails != null && item.errorDetails!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                item.errorDetails!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.errorRed,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
