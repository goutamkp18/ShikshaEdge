import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/qr_sync_record.dart';
import '../../../repositories/qr_sync_repository.dart';
import '../../../shared/providers/app_providers.dart';

class QrTransferHistoryScreen extends ConsumerStatefulWidget {
  const QrTransferHistoryScreen({super.key});

  @override
  ConsumerState<QrTransferHistoryScreen> createState() =>
      _QrTransferHistoryScreenState();
}

class _QrTransferHistoryScreenState
    extends ConsumerState<QrTransferHistoryScreen> {
  final QrSyncRepository _repo = QrSyncRepository();
  List<QrSyncHistoryRecord> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final student = ref.read(activeStudentProvider).value;
    if (student == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final list = await _repo.getTransferHistory(student.id);
    if (mounted) {
      setState(() {
        _items = list;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR Transfer History')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
                ? const Center(
                    child: Text(
                      'No offline QR transfers recorded yet.',
                      style: TextStyle(color: AppColors.secondaryText),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      final isOutgoing = item.direction == 'student_to_teacher';
                      final localDt = item.createdAt.toLocal();
                      final ts =
                          '${localDt.year}-${localDt.month.toString().padLeft(2, '0')}-${localDt.day.toString().padLeft(2, '0')} '
                          '${localDt.hour.toString().padLeft(2, '0')}:${localDt.minute.toString().padLeft(2, '0')}';

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isOutgoing ? Icons.qr_code_2 : Icons.qr_code_scanner,
                                  color: AppColors.primaryIndigo,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isOutgoing
                                        ? 'Student Progress QR'
                                        : 'Teacher Classroom QR',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                                ),
                                Text(
                                  item.status.label,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryIndigo,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            if (item.summaryMessage != null)
                              Text(
                                item.summaryMessage!,
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.secondaryText),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              '$ts • ${item.chunkCount} QR chunk(s)',
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.secondaryText),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
