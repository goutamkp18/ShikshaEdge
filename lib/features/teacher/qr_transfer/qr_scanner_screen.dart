import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/qr_transfer.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';

class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key});

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController();
  bool _isProcessing = false;
  List<Classroom> _classrooms = const [];
  String? _selectedClassroomId;

  @override
  void initState() {
    super.initState();
    _loadClassrooms();
  }

  Future<void> _loadClassrooms() async {
    final teacherId = ref.read(authControllerProvider).profile?.id;
    if (teacherId == null) return;
    final list =
        await ref.read(teacherRepositoryProvider).getClassrooms(teacherId);
    if (mounted) {
      setState(() {
        _classrooms = list;
        if (list.isNotEmpty) {
          _selectedClassroomId = list.first.id;
        }
      });
    }
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _handleRawQr(String raw) async {
    if (_isProcessing) return;
    final teacherId = ref.read(authControllerProvider).profile?.id;
    if (teacherId == null) return;

    setState(() => _isProcessing = true);
    try {
      final saved = await ref
          .read(teacherRepositoryProvider)
          .saveQrProgressTransferOfflineFirst(
            rawQrValue: raw,
            teacherId: teacherId,
            classroomId: _selectedClassroomId,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved QR progress for ${saved.studentName} (${saved.bktMasteryScore?.toStringAsFixed(0) ?? '--'}%).',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } on QrTransferPayloadException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save QR transfer: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _openManualJsonDialog() async {
    final ctrl = TextEditingController();
    final submitted = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import QR Payload JSON'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText:
                '{"app":"shikshaedge","student_name":"Aarav","grade":5,"bkt_mastery_score":78,"topics":[{"topic":"Fractions","mastery_probability":0.78,"attempt_count":10,"correct_count":8}]}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Validate & Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (submitted != null && submitted.trim().isNotEmpty) {
      await _handleRawQr(submitted);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Student Progress QR'),
        actions: [
          IconButton(
            tooltip: 'Toggle Flash',
            icon: const Icon(Icons.flash_on_rounded),
            onPressed: () => _scannerController.toggleTorch(),
          ),
          IconButton(
            tooltip: 'Import Payload JSON',
            icon: const Icon(Icons.paste_rounded),
            onPressed: _openManualJsonDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_classrooms.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: DropdownButtonFormField<String?>(
                initialValue: _selectedClassroomId,
                decoration: const InputDecoration(
                  labelText: 'Target Classroom (if not in QR)',
                  prefixIcon: Icon(Icons.class_outlined),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('No Default Classroom'),
                  ),
                  ..._classrooms.map(
                    (c) => DropdownMenuItem<String?>(
                      value: c.id,
                      child: Text('${c.name} (Grade ${c.grade})'),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _selectedClassroomId = v),
              ),
            ),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _scannerController,
                  onDetect: (capture) {
                    for (final barcode in capture.barcodes) {
                      final raw = barcode.rawValue;
                      if (raw != null && raw.isNotEmpty) {
                        _handleRawQr(raw);
                        break;
                      }
                    }
                  },
                ),
                Center(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppTheme.primaryBlue,
                        width: 3,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                if (_isProcessing)
                  Container(
                    color: Colors.black54,
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: const Text(
              'Point camera at the ShikshaEdge Student App QR code. Works fully offline and queues for Supabase sync.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
