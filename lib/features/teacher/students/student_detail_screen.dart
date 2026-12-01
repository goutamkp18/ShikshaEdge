import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/student_progress.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';
import 'package:shiksha_edge/shared/widgets/status_badge.dart';

class StudentDetailScreen extends ConsumerStatefulWidget {
  const StudentDetailScreen({
    super.key,
    required this.student,
    required this.teacherId,
  });

  final StudentProfile student;
  final String teacherId;

  @override
  ConsumerState<StudentDetailScreen> createState() =>
      _StudentDetailScreenState();
}

class _StudentDetailScreenState extends ConsumerState<StudentDetailScreen> {
  List<TopicMastery> _topics = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTopics();
  }

  Future<void> _loadTopics() async {
    final topics = await ref
        .read(teacherRepositoryProvider)
        .getStudentTopicMastery(widget.student.id);
    if (mounted) {
      setState(() {
        _topics = topics;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    final masteryPercent = s.overallMastery != null
        ? (s.overallMastery! * 100).round().clamp(0, 100)
        : null;

    return Scaffold(
      appBar: AppBar(title: Text(s.fullName)),
      body: ListView(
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
                  const SizedBox(height: 8),
                  Text(
                    'Grade ${s.grade ?? '--'}${s.studentCode != null ? ' • ID: ${s.studentCode}' : ''}',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (s.classroomName != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Classroom: ${s.classroomName}',
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (masteryPercent != null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Overall BKT Mastery',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '$masteryPercent%',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: s.overallMastery!.clamp(0.0, 1.0),
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      switch (s.bktCategory) {
                        BktCategory.remediation =>
                          'Recommendation: Schedule targeted remediation and guided practice.',
                        BktCategory.onTrack =>
                          'Recommendation: Progressing well. Continue standard curriculum.',
                        BktCategory.peerMentor =>
                          'Recommendation: High mastery — eligible to act as a peer mentor.',
                        BktCategory.noData => '',
                      },
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ] else
                    const Text(
                      'No real BKT progress data recorded yet for this student.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Topic-Wise BKT Mastery',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_topics.isEmpty)
            const EmptyStateCard(
              icon: Icons.analytics_outlined,
              title: 'No Topic Breakdown Yet',
              subtitle:
                  'Scan this student\'s progress QR code from the ShikshaEdge Student App to import topic-level BKT mastery.',
            )
          else
            ..._topics.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                t.topic,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                            StatusBadge.fromBktCategory(t.category),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: t.masteryProbability,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Mastery: ${t.masteryPercent}% • Attempts: ${t.attemptCount} (${t.correctCount} correct)',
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
      ),
    );
  }
}
