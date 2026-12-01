import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class QrChunkNavigation extends StatelessWidget {
  final int currentIndex;
  final int totalChunks;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  const QrChunkNavigation({
    super.key,
    required this.currentIndex,
    required this.totalChunks,
    this.onPrevious,
    this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    if (totalChunks <= 1) return const SizedBox.shrink();

    final buttonStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    );
    final progress = ((currentIndex + 1) / totalChunks).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryIndigo),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: buttonStyle,
                  onPressed: currentIndex > 0 ? onPrevious : null,
                  icon: const Icon(Icons.chevron_left_rounded, size: 18),
                  label: const Text('Previous QR', overflow: TextOverflow.ellipsis),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'QR ${currentIndex + 1} of $totalChunks',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.primaryIndigo,
                  ),
                ),
              ),
              Expanded(
                child: OutlinedButton.icon(
                  style: buttonStyle,
                  onPressed: currentIndex < totalChunks - 1 ? onNext : null,
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  label: const Text('Next QR', overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
