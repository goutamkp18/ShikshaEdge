import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/qr_transfer_result.dart';

class QrTransferSummary extends StatelessWidget {
  final StudentQrBundle bundle;

  const QrTransferSummary({
    super.key,
    required this.bundle,
  });

  @override
  Widget build(BuildContext context) {
    final expiresLocal = bundle.envelope.expiresAt.toLocal();
    final expiresStr =
        '${expiresLocal.year}-${expiresLocal.month.toString().padLeft(2, '0')}-${expiresLocal.day.toString().padLeft(2, '0')} '
        '${expiresLocal.hour.toString().padLeft(2, '0')}:${expiresLocal.minute.toString().padLeft(2, '0')}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.qr_code_2_rounded, color: AppColors.primaryIndigo, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${bundle.studentName} • Grade ${bundle.grade}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryIndigo.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${bundle.totalRecords} records',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryIndigo,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Classroom: ${bundle.classroomLabel}',
            style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _statChip('Quiz Attempts', '${bundle.assessmentsCount}', Icons.quiz_outlined),
              _statChip('Completed Lessons', '${bundle.completedLessonsCount}', Icons.menu_book_rounded),
              _statChip('Mastery Records', '${bundle.masteryCount}', Icons.psychology_outlined),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Expires: $expiresStr (Offline snapshot — not yet uploaded to cloud)',
            style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
          ),
        ],
      ),
    );
  }

  Widget _statChip(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primaryIndigo),
          const SizedBox(width: 5),
          Text(
            '$label: $value',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
