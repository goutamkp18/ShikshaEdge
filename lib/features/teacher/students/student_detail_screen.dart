import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shiksha_edge/core/analytics/classroom_analytics.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/student_progress.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';
import 'package:shiksha_edge/shared/widgets/status_badge.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StudentDetailScreen extends ConsumerStatefulWidget {
  const StudentDetailScreen({
    super.key,
    required this.student,
    required this.teacherId,
    this.classroomName,
    this.classroomClassId,
  });

  final StudentProfile student;
  final String teacherId;
  final String? classroomName;
  final String? classroomClassId;

  @override
  ConsumerState<StudentDetailScreen> createState() =>
      _StudentDetailScreenState();
}

class _StudentDetailScreenState extends ConsumerState<StudentDetailScreen> {
  StudentAnalyticsSummary? _analytics;
  bool _loading = true;
  RealtimeChannel? _realtimeChannel;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
    _realtimeChannel = ref.read(teacherRepositoryProvider).subscribeRealtime(
          teacherId: widget.teacherId,
          onRelevantChange: () {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 700), () {
              if (mounted) _syncAndReload();
            });
          },
        );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    ref.read(teacherRepositoryProvider).unsubscribeRealtime(_realtimeChannel);
    super.dispose();
  }

  Future<void> _load() async {
    final summary = await ref
        .read(teacherRepositoryProvider)
        .getStudentAnalytics(
          widget.student,
          classroomClassId: widget.classroomClassId,
        );
    if (mounted) {
      setState(() {
        _analytics = summary;
        _loading = false;
      });
    }
  }

  Future<void> _syncAndReload() async {
    await ref.read(teacherRepositoryProvider).syncNow(widget.teacherId);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    final a = _analytics;
    final classroomLabel = widget.classroomName ?? s.classroomName;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.fullName),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _syncAndReload,
          ),
        ],
      ),
      body: _loading || a == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _syncAndReload,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  s.fullName,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              StatusBadge.fromBktCategory(s.bktCategory),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Grade ${s.grade ?? '--'}'
                            '${s.username != null && s.username!.isNotEmpty ? ' • @${s.username}' : ''}'
                            '${s.studentCode != null ? ' • ${s.studentCode}' : ''}',
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (classroomLabel != null &&
                              classroomLabel.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Classroom: $classroomLabel',
                              style:
                                  const TextStyle(color: AppTheme.textSecondary),
                            ),
                          ],
                          if (a.lastSyncAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Last Synced: ${DateFormat('dd MMM yyyy, hh:mm a').format(a.lastSyncAt!.toLocal())}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (a.totalAttempts == 0)
                    const EmptyStateCard(
                      icon: Icons.insights_outlined,
                      title: 'No Activity Yet',
                      subtitle:
                          'This student has not synchronized any quiz attempts yet. When they press Sync Progress in the Student app, their quiz and BKT metrics will appear here.',
                    )
                  else ...[
                    // Quiz Accuracy (separate from BKT mastery!)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Quiz Performance (Accuracy)',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _StatBox('Attempts', '${a.totalAttempts}',
                                    AppTheme.primaryBlue),
                                const SizedBox(width: 8),
                                _StatBox('Correct', '${a.correctAnswers}',
                                    AppTheme.successGreen),
                                const SizedBox(width: 8),
                                _StatBox('Incorrect', '${a.incorrectAnswers}',
                                    AppTheme.errorRed),
                                const SizedBox(width: 8),
                                _StatBox(
                                  'Accuracy',
                                  '${a.accuracyPercent.toStringAsFixed(1)}%',
                                  AppTheme.secondaryTeal,
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Difficulty Breakdown',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: ['easy', 'medium', 'hard'].map((key) {
                                final stat = a.difficultyBreakdown[key]!;
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                        right: key == 'hard' ? 0 : 8),
                                    child: Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppTheme.surfaceBg,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                            color: AppTheme.borderSlate),
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            stat.label,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            stat.attempts == 0
                                                ? '0'
                                                : '${stat.correct}/${stat.attempts} (${stat.accuracyPercent.toStringAsFixed(0)}%)',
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
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // BKT Mastery Progression Chart (mastery_before -> mastery_after)
                    if (a.bktProgression.isNotEmpty) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'BKT Knowledge Progression',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Estimated skill mastery (mastery_before → mastery_after), separate from quiz accuracy.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                height: 140,
                                width: double.infinity,
                                child: CustomPaint(
                                  painter: _BktChartPainter(a.bktProgression),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    // Latest Mastery per Skill
                    if (a.latestSkillMasteries.isNotEmpty) ...[
                      const Text(
                        'Latest BKT Mastery per Skill',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...a.latestSkillMasteries.map(
                        (m) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          m.label,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                      Text(
                                        '${m.masteryPercent}%',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.primaryBlue,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  LinearProgressIndicator(
                                    value: m.latestMastery,
                                    minHeight: 7,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Skill: ${m.skillId} • ${m.attempts} attempt(s)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (a.weakTopics.isNotEmpty || a.strongTopics.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (a.weakTopics.isNotEmpty) ...[
                                const Text(
                                  'Weak Topics (< 60%)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.errorRed,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: a.weakTopics
                                      .map((t) => Chip(
                                            label: Text(
                                              '${t.label} (${t.accuracyPercent.toStringAsFixed(0)}%)',
                                              style:
                                                  const TextStyle(fontSize: 12),
                                            ),
                                          ))
                                      .toList(),
                                ),
                                const SizedBox(height: 10),
                              ],
                              if (a.strongTopics.isNotEmpty) ...[
                                const Text(
                                  'Strong Topics (≥ 80%)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.successGreen,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: a.strongTopics
                                      .map((t) => Chip(
                                            label: Text(
                                              '${t.label} (${t.accuracyPercent.toStringAsFixed(0)}%)',
                                              style:
                                                  const TextStyle(fontSize: 12),
                                            ),
                                          ))
                                      .toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (a.subjectBreakdown.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Subject & Topic Accuracy',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              ...a.subjectBreakdown.map((b) => Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('Subject: ${b.label}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600)),
                                        Text(
                                          '${b.correct}/${b.attempts} (${b.accuracyPercent.toStringAsFixed(1)}%)',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                  )),
                              const Divider(),
                              ...a.topicBreakdown.map((b) => Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(child: Text(b.label)),
                                        Text(
                                          '${b.correct}/${b.attempts} (${b.accuracyPercent.toStringAsFixed(1)}%)',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  )),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const Text(
                      'Recent Quiz Attempts',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...a.recentAttempts.map(
                      (att) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: Icon(
                              att.isCorrect == true
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              color: att.isCorrect == true
                                  ? AppTheme.successGreen
                                  : AppTheme.errorRed,
                            ),
                            title: Text(
                              att.resolvedTopic,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${att.resolvedDifficulty.toUpperCase()} • ${DateFormat('dd MMM, hh:mm a').format(att.effectiveAttemptedAt.toLocal())}'
                              '${att.masteryBefore != null && att.masteryAfter != null ? '\nBKT: ${(att.masteryBefore! * 100).round()}% → ${(att.masteryAfter! * 100).round()}%' : ''}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BktChartPainter extends CustomPainter {
  _BktChartPainter(this.attempts);

  final List<StudentAttemptRecord> attempts;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppTheme.borderSlate
      ..strokeWidth = 1;
    for (final yFrac in [0.0, 0.5, 1.0]) {
      final y = size.height * yFrac;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final points = <double>[];
    if (attempts.first.masteryBefore != null) {
      points.add(attempts.first.masteryBefore!.clamp(0.0, 1.0));
    }
    for (final a in attempts) {
      final val = a.masteryAfter ?? a.masteryBefore;
      if (val != null) points.add(val.clamp(0.0, 1.0));
    }
    if (points.isEmpty) return;

    final linePaint = Paint()
      ..color = AppTheme.primaryBlue
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final dotPaint = Paint()
      ..color = AppTheme.secondaryTeal
      ..style = PaintingStyle.fill;

    final path = Path();
    final stepX = points.length == 1 ? 0.0 : size.width / (points.length - 1);
    for (var i = 0; i < points.length; i++) {
      final x = points.length == 1 ? size.width / 2 : i * stepX;
      final y = size.height * (1.0 - points[i]);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 3.5, dotPaint);
    }
    if (points.length > 1) {
      canvas.drawPath(path, linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BktChartPainter oldDelegate) =>
      oldDelegate.attempts != attempts;
}
