import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shiksha_edge/core/synchronization/qr_sync_service.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';

class GenerateTeacherQrScreen extends ConsumerStatefulWidget {
  const GenerateTeacherQrScreen({super.key});

  @override
  ConsumerState<GenerateTeacherQrScreen> createState() =>
      _GenerateTeacherQrScreenState();
}

class _GenerateTeacherQrScreenState
    extends ConsumerState<GenerateTeacherQrScreen> {
  List<Classroom> _classrooms = const [];
  Classroom? _selected;
  TeacherQrBundle? _bundle;
  int _chunkIndex = 0;
  bool _loading = true;
  bool _autoCycle = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadClassrooms();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadClassrooms() async {
    final teacher = ref.read(authControllerProvider).profile;
    if (teacher == null) return;
    final classrooms =
        await ref.read(teacherRepositoryProvider).getClassrooms(teacher.id);
    if (mounted) {
      setState(() {
        _classrooms = classrooms;
        _selected = classrooms.isNotEmpty ? classrooms.first : null;
        _loading = false;
      });
      if (_selected != null) {
        await _generateFor(_selected!);
      }
    }
  }

  Future<void> _generateFor(Classroom classroom) async {
    final teacher = ref.read(authControllerProvider).profile;
    if (teacher == null) return;
    _timer?.cancel();
    setState(() {
      _loading = true;
      _autoCycle = false;
      _chunkIndex = 0;
    });
    final bundle = await ref.read(qrSyncServiceProvider).generateTeacherQrPayload(
          teacher: teacher,
          classroom: classroom,
        );
    if (mounted) {
      setState(() {
        _bundle = bundle;
        _loading = false;
      });
    }
  }

  void _toggleAutoCycle() {
    final bundle = _bundle;
    if (bundle == null || bundle.chunks.length <= 1) return;
    if (_autoCycle) {
      _timer?.cancel();
      setState(() => _autoCycle = false);
    } else {
      setState(() => _autoCycle = true);
      _timer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
        if (!mounted) return;
        setState(() {
          _chunkIndex = (_chunkIndex + 1) % bundle.chunks.length;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bundle = _bundle;
    final total = bundle?.chunks.length ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Generate Teacher QR')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _classrooms.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: EmptyStateCard(
                    icon: Icons.class_outlined,
                    title: 'No Classrooms Available',
                    subtitle:
                        'Create a classroom first before generating an offline Teacher QR.',
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    DropdownButtonFormField<Classroom>(
                      initialValue: _selected,
                      decoration: const InputDecoration(
                        labelText: 'Select Authorized Classroom',
                        prefixIcon: Icon(Icons.class_outlined),
                      ),
                      items: _classrooms
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text('${c.name} (Grade ${c.grade})'),
                              ))
                          .toList(),
                      onChanged: (c) {
                        if (c != null) {
                          setState(() => _selected = c);
                          _generateFor(c);
                        }
                      },
                    ),
                    const SizedBox(height: 18),
                    if (bundle != null && total > 0) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Text(
                                'QR ${_chunkIndex + 1} of $total',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.primaryBlue,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                color: Colors.white,
                                padding: const EdgeInsets.all(10),
                                child: QrImageView(
                                  data: bundle.chunks[_chunkIndex].encode(),
                                  version: QrVersions.auto,
                                  size: 250,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Classroom: ${bundle.classroom.name} (${bundle.classroom.classroomCode})',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Have the student scan all QR chunks using the ShikshaEdge Student app.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (total > 1) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _chunkIndex > 0
                                    ? () => setState(() => _chunkIndex--)
                                    : null,
                                icon: const Icon(Icons.chevron_left_rounded),
                                label: const Text('Previous'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _toggleAutoCycle,
                                icon: Icon(_autoCycle
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded),
                                label: Text(_autoCycle ? 'Pause' : 'Auto-Cycle'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _chunkIndex < total - 1
                                    ? () => setState(() => _chunkIndex++)
                                    : null,
                                icon: const Icon(Icons.chevron_right_rounded),
                                label: const Text('Next'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ],
                ),
    );
  }
}
