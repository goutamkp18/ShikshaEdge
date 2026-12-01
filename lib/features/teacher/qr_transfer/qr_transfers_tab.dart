import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/qr_transfer.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';
import 'package:shiksha_edge/shared/widgets/status_badge.dart';

class QrTransfersTab extends ConsumerStatefulWidget {
  const QrTransfersTab({super.key, required this.teacherId});

  final String teacherId;

  @override
  ConsumerState<QrTransfersTab> createState() => _QrTransfersTabState();
}

class _QrTransfersTabState extends ConsumerState<QrTransfersTab> {
  List<QrProgressTransfer> _transfers = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await ref
        .read(teacherRepositoryProvider)
        .getQrTransfers(widget.teacherId);
    if (mounted) {
      setState(() {
        _transfers = items;
        _loading = false;
      });
    }
  }

  void _showTransferDetail(QrProgressTransfer t) {
    final mastery01 = t.bktMasteryScore != null ? t.bktMasteryScore! / 100.0 : null;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      t.studentName,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  StatusBadge.fromSyncStatus(t.syncStatus),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Grade ${t.grade ?? '--'}${t.studentCode != null ? ' • ${t.studentCode}' : ''}',
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 8),
              if (mastery01 != null) ...[
                Row(
                  children: [
                    Text(
                      'Overall BKT Mastery: ${t.bktMasteryScore!.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge.fromBktCategory(
                      BktCategory.fromMastery(mastery01),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (t.topics.isNotEmpty) ...[
                const Text(
                  'Transferred Topics',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...t.topics.map(
                  (topic) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(topic.topic)),
                        Text(
                          '${topic.masteryPercent}%',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Scanned: ${DateFormat('dd MMM yyyy, hh:mm a').format(t.scannedAt.toLocal())}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await context.push('/qr-scanner');
          await _load();
        },
        icon: const Icon(Icons.qr_code_scanner_rounded),
        label: const Text('Scan Student QR'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(teacherRepositoryProvider).syncNow(widget.teacherId);
          await _load();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            const Card(
              color: Color(0xFFEFF6FF),
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.qr_code_2_rounded, color: AppTheme.primaryBlue),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Scan a student\'s ShikshaEdge progress QR code even when offline. Records are validated, saved in SQLite, and synced to Supabase automatically.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.primaryDark,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_transfers.isEmpty)
              EmptyStateCard(
                icon: Icons.qr_code_scanner_rounded,
                title: 'No QR Transfers Yet',
                subtitle:
                    'Tap "Scan Student QR" to import student BKT mastery and topic progress offline or online.',
                actionLabel: 'Open QR Scanner',
                onAction: () async {
                  await context.push('/qr-scanner');
                  await _load();
                },
              )
            else
              ..._transfers.map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      onTap: () => _showTransferDetail(t),
                      leading: CircleAvatar(
                        backgroundColor:
                            AppTheme.primaryBlue.withValues(alpha: 0.1),
                        child: const Icon(
                          Icons.qr_code_rounded,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              t.studentName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          StatusBadge.fromSyncStatus(t.syncStatus),
                        ],
                      ),
                      subtitle: Text(
                        'Grade ${t.grade ?? '--'} • Mastery: ${t.bktMasteryScore?.toStringAsFixed(0) ?? '--'}% • ${t.topics.length} topic(s)\n${DateFormat('dd MMM, hh:mm a').format(t.scannedAt.toLocal())}',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      isThreeLine: true,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
