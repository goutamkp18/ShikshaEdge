import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/qr_sync_record.dart';
import '../../../repositories/qr_sync_repository.dart';
import '../../../shared/providers/app_providers.dart';

class StudentOfflineSyncScreen extends ConsumerStatefulWidget {
  const StudentOfflineSyncScreen({super.key});

  @override
  ConsumerState<StudentOfflineSyncScreen> createState() =>
      _StudentOfflineSyncScreenState();
}

class _StudentOfflineSyncScreenState
    extends ConsumerState<StudentOfflineSyncScreen> {
  final QrSyncRepository _repo = QrSyncRepository();
  QrSyncHistoryRecord? _lastGenerated;
  QrSyncHistoryRecord? _lastImported;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final student = ref.read(activeStudentProvider).value;
    if (student == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final gen = await _repo.getLatestByDirection(student.id, 'student_to_teacher');
    final imp = await _repo.getLatestByDirection(student.id, 'teacher_to_student');
    if (mounted) {
      setState(() {
        _lastGenerated = gen;
        _lastImported = imp;
        _loading = false;
      });
    }
  }

  String _formatTs(DateTime? dt) {
    if (dt == null) return 'Never';
    final l = dt.toLocal();
    return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')} '
        '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(activeStudentProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Offline QR Sync')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadStatus,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryIndigo.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primaryIndigo.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.qr_code_scanner_rounded,
                          color: AppColors.primaryIndigo, size: 28),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Generate a Progress QR code from your offline learning records so your teacher can scan it without internet.',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                if (student != null && !student.hasApprovedClassroom)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.lock_outline_rounded, color: Color(0xFFF59E0B)),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Join and get approved in a classroom before generating an authorized Progress QR.',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),

                ElevatedButton.icon(
                  onPressed: (student != null && student.hasApprovedClassroom)
                      ? () async {
                          await context.push('/offline-qr-sync/generate');
                          await _loadStatus();
                        }
                      : null,
                  icon: const Icon(Icons.qr_code_2_rounded),
                  label: const Text('Generate Progress QR'),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () async {
                    await context.push('/offline-qr-sync/history');
                    await _loadStatus();
                  },
                  icon: const Icon(Icons.history_rounded),
                  label: const Text('View QR Transfer History'),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Transfer Status',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (_loading)
                  const Center(child: CircularProgressIndicator())
                else
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _statusRow(
                          'Last Generated Progress QR',
                          _formatTs(_lastGenerated?.createdAt),
                          _lastGenerated?.status.label ?? 'None',
                        ),
                        const Divider(height: 20),
                        _statusRow(
                          'Last Imported Teacher Update',
                          _formatTs(_lastImported?.createdAt),
                          _lastImported?.status.label ?? 'None',
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusRow(String title, String timestamp, String status) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 2),
              Text(timestamp,
                  style: const TextStyle(fontSize: 12, color: AppColors.secondaryText)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primaryIndigo.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            status,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryIndigo,
            ),
          ),
        ),
      ],
    );
  }
}
