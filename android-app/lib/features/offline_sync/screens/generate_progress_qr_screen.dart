import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/qr_transfer_result.dart';
import '../../../services/qr_sync/student_qr_sync_service.dart';
import '../../../shared/providers/app_providers.dart';
import '../widgets/qr_chunk_navigation.dart';
import '../widgets/qr_display_widget.dart';
import '../widgets/qr_transfer_summary.dart';

class GenerateProgressQrScreen extends ConsumerStatefulWidget {
  final StudentQrBundle? initialBundleForTest;

  const GenerateProgressQrScreen({super.key, this.initialBundleForTest});

  @override
  ConsumerState<GenerateProgressQrScreen> createState() =>
      _GenerateProgressQrScreenState();
}

class _GenerateProgressQrScreenState
    extends ConsumerState<GenerateProgressQrScreen> {
  final StudentQrSyncService _qrService = StudentQrSyncService();
  StudentQrBundle? _bundle;
  int _chunkIndex = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialBundleForTest != null) {
      _bundle = widget.initialBundleForTest;
      _loading = false;
    } else {
      _generate();
    }
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
      _chunkIndex = 0;
    });

    final student = ref.read(activeStudentProvider).value;
    if (student == null) {
      setState(() {
        _error = 'No active student profile found.';
        _loading = false;
      });
      return;
    }

    try {
      final bundle = await _qrService.generateProgressQr(student: student);
      if (!mounted) return;
      setState(() {
        _bundle = bundle;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Generate Progress QR'),
        actions: [
          IconButton(
            tooltip: 'Regenerate QR',
            onPressed: _loading ? null : _generate,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline_rounded,
                              size: 48, color: AppColors.errorRed),
                          const SizedBox(height: 12),
                          Text(_error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => context.pop(),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        QrTransferSummary(bundle: _bundle!),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.successGreen),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  color: AppColors.successGreen, size: 22),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Show this QR code to your teacher. Your teacher can receive your learning progress without an internet connection.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        QrDisplayWidget(
                          data: _bundle!.chunks[_chunkIndex].encode(),
                          size: 270,
                          onTap: () => _openFullscreenQr(context),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => _openFullscreenQr(context),
                          icon: const Icon(Icons.fullscreen_rounded, size: 18),
                          label: const Text('Fullscreen QR'),
                        ),
                        const SizedBox(height: 8),
                        if (_bundle!.chunks.length > 1) ...[
                          QrChunkNavigation(
                            currentIndex: _chunkIndex,
                            totalChunks: _bundle!.chunks.length,
                            onPrevious: _chunkIndex > 0
                                ? () => setState(() => _chunkIndex--)
                                : null,
                            onNext: _chunkIndex < _bundle!.chunks.length - 1
                                ? () => setState(() => _chunkIndex++)
                                : null,
                          ),
                          const SizedBox(height: 18),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _generate,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Regenerate QR'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => context.pop(),
                                child: const Text('Close'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }

  void _openFullscreenQr(BuildContext context) {
    if (_bundle == null) return;
    final total = _bundle!.chunks.length;
    final size = MediaQuery.of(context).size.shortestSide - 64;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          void goPrev() {
            if (_chunkIndex > 0) {
              setState(() => _chunkIndex--);
              setDialogState(() {});
            }
          }

          void goNext() {
            if (_chunkIndex < total - 1) {
              setState(() => _chunkIndex++);
              setDialogState(() {});
            }
          }

          return Dialog.fullscreen(
            backgroundColor: Colors.white,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'QR ${_chunkIndex + 1} of $total',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.black,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.black, size: 28),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Center(
                        child: QrDisplayWidget(
                          data: _bundle!.chunks[_chunkIndex].encode(),
                          size: size.clamp(220.0, 360.0),
                        ),
                      ),
                    ),
                    if (total > 1) ...[
                      QrChunkNavigation(
                        currentIndex: _chunkIndex,
                        totalChunks: total,
                        onPrevious: goPrev,
                        onNext: goNext,
                      ),
                      const SizedBox(height: 16),
                    ] else
                      const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
