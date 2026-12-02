import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/qr_sync_payload.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';

class ScanStudentQrScreen extends ConsumerStatefulWidget {
  const ScanStudentQrScreen({super.key});

  @override
  ConsumerState<ScanStudentQrScreen> createState() =>
      _ScanStudentQrScreenState();
}

class _ScanStudentQrScreenState extends ConsumerState<ScanStudentQrScreen>
    with WidgetsBindingObserver {
  late final MobileScannerController _scannerController;
  final QrChunkReassembler _reassembler = QrChunkReassembler();

  ChunkScanProgress? _progress;
  QrImportSummary? _summary;
  String? _error;
  bool _processing = false;
  DateTime? _lastScanAt;
  String? _lastRaw;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      autoStart: true,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_scannerController.value.hasCameraPermission) return;
    switch (state) {
      case AppLifecycleState.resumed:
        _scannerController.start();
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _scannerController.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _retryCamera() async {
    try {
      await _scannerController.stop();
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await _scannerController.start();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Camera restart failed: $e';
        });
      }
    }
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing || _summary != null) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null || raw.trim().isEmpty) return;

    final now = DateTime.now();
    if (_lastRaw == raw &&
        _lastScanAt != null &&
        now.difference(_lastScanAt!).inMilliseconds < 1200) {
      return;
    }
    _lastRaw = raw;
    _lastScanAt = now;

    setState(() {
      _processing = true;
      _error = null;
    });

    try {
      final progress = _reassembler.addRawScan(raw);
      if (!progress.isComplete) {
        if (mounted) {
          setState(() {
            _progress = progress;
            _processing = false;
          });
          if (progress.isDuplicateChunk) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Chunk already scanned. Show the next QR code.'),
                duration: Duration(milliseconds: 900),
              ),
            );
          }
        }
        return;
      }

      final profile = ref.read(authControllerProvider).profile;
      if (profile == null) {
        throw const QrSyncValidationException('Teacher session not found.');
      }

      var summary = await ref
          .read(qrSyncServiceProvider)
          .importStudentQrEnvelope(
            envelope: progress.completedEnvelope!,
            teacher: profile,
          );

      final isOnline =
          await ref.read(connectivityProvider.notifier).refreshStatus();
      if (isOnline && summary.awaitingSyncCount > 0) {
        final syncRes =
            await ref.read(teacherRepositoryProvider).syncNow(profile.id);
        if (!syncRes.hasErrors) {
          summary = QrImportSummary(
            historyId: summary.historyId,
            syncId: summary.syncId,
            studentId: summary.studentId,
            studentName: summary.studentName,
            studentIdentifier: summary.studentIdentifier,
            classroomId: summary.classroomId,
            classroomName: summary.classroomName,
            learningRecordsReceived: summary.learningRecordsReceived,
            assessmentRecordsReceived: summary.assessmentRecordsReceived,
            alreadyImportedCount: summary.alreadyImportedCount,
            invalidRecordsCount: summary.invalidRecordsCount,
            awaitingSyncCount: 0,
          );
        }
      }

      if (mounted) {
        setState(() {
          _progress = progress;
          _summary = summary;
          _processing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _processing = false;
        });
      }
    }
  }

  void _resetScanner() {
    _reassembler.reset();
    setState(() {
      _progress = null;
      _summary = null;
      _error = null;
      _lastRaw = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    final progress = _progress;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Student QR'),
        actions: [
          if (summary == null)
            IconButton(
              tooltip: 'Toggle Flash',
              icon: const Icon(Icons.flash_on_rounded),
              onPressed: () => _scannerController.toggleTorch(),
            ),
          if (progress != null || summary != null || _error != null)
            IconButton(
              tooltip: 'Reset Scanner',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _resetScanner,
            ),
        ],
      ),
      body: summary != null
          ? _SummaryView(
              summary: summary,
              onScanAnother: _resetScanner,
              onDone: () => Navigator.pop(context),
            )
          : Column(
              children: [
                Expanded(
                  flex: 3,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(
                        controller: _scannerController,
                        onDetect: _onDetect,
                        errorBuilder: (context, error) {
                          return Container(
                            color: Colors.black,
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.videocam_off_rounded,
                                  color: Colors.white70,
                                  size: 48,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Camera unavailable (${error.errorCode.name})',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                if (error.errorDetails?.message != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    error.errorDetails!.message!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                FilledButton.icon(
                                  onPressed: _retryCamera,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Retry Camera'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      IgnorePointer(
                        child: Center(
                          child: Container(
                            width: 240,
                            height: 240,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: AppTheme.primaryBlue,
                                width: 3,
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ListView(
                      children: [
                        if (progress != null) ...[
                          Text(
                            progress.progressLabel,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: progress.totalChunks > 0
                                ? progress.receivedCount / progress.totalChunks
                                : 0,
                          ),
                          if (progress.missingChunkNumbers.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Missing chunks: ${progress.missingChunkNumbers.join(', ')}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ] else
                          const Text(
                            'Point your camera at the student QR code. Multi-QR transfers are automatically reassembled.',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.errorRed.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppTheme.errorRed.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: AppTheme.errorRed,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _SummaryView extends StatelessWidget {
  const _SummaryView({
    required this.summary,
    required this.onScanAnother,
    required this.onDone,
  });

  final QrImportSummary summary;
  final VoidCallback onScanAnother;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(
          Icons.check_circle_rounded,
          size: 64,
          color: AppTheme.successGreen,
        ),
        const SizedBox(height: 12),
        const Text(
          'Student QR Imported Locally',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          '${summary.studentName}${summary.studentIdentifier != null ? ' (${summary.studentIdentifier})' : ''}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppTheme.primaryBlue,
          ),
        ),
        if (summary.classroomName != null)
          Text(
            summary.classroomName!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _SummaryRow('Learning Records Received',
                    '${summary.learningRecordsReceived}'),
                _SummaryRow('Assessment Records Received',
                    '${summary.assessmentRecordsReceived}'),
                _SummaryRow('Already Imported (Skipped)',
                    '${summary.alreadyImportedCount}'),
                _SummaryRow('Invalid Records', '${summary.invalidRecordsCount}'),
                _SummaryRow('Awaiting Internet Sync',
                    '${summary.awaitingSyncCount}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: onDone,
          child: const Text('Done'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: onScanAnother,
          child: const Text('Scan Another Student QR'),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
