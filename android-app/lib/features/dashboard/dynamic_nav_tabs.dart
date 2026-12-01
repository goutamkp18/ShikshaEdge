import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/models.dart';
import '../../services/bundles/bundle_manager_service.dart';
import '../../shared/providers/app_providers.dart';
import '../quiz/adaptive_quiz_screen.dart';
import '../subjects/subject_topics_screen.dart';

class DynamicLearnTab extends ConsumerWidget {
  const DynamicLearnTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(activeStudentProvider).value;
    ref.watch(bundleRevisionProvider);

    if (student == null || !student.hasApprovedClassroom) {
      return _LockedTabScaffold(
        title: 'Learn',
        message: 'Join your teacher\'s classroom and wait for approval to unlock your grade lessons.',
        showDownloadButton: false,
      );
    }

    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        ref.read(bundleManagerServiceProvider).getInstalledBundle(student.classId),
        ref.read(contentRepositoryProvider).getSubjectsForClass(student.classId),
      ]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final installed = snapshot.data?[0] as InstalledBundleInfo?;
        final subjects = (snapshot.data?[1] as List<Subject>?) ?? [];
        if (installed == null || subjects.isEmpty) {
          return const _LockedTabScaffold(
            title: 'Learn',
            message: 'Download your approved class curriculum to unlock chapters and revision notes.',
            showDownloadButton: true,
          );
        }
        return SubjectTopicsScreen(subjectId: subjects.first.id, subject: subjects.first);
      },
    );
  }
}

class DynamicPracticeTab extends ConsumerWidget {
  const DynamicPracticeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(activeStudentProvider).value;
    ref.watch(bundleRevisionProvider);

    if (student == null || !student.hasApprovedClassroom) {
      return const _LockedTabScaffold(
        title: 'Practice',
        message: 'Adaptive quizzes unlock after your teacher approves your classroom request.',
        showDownloadButton: false,
      );
    }

    return FutureBuilder<String?>(
      future: () async {
        final installed =
            await ref.read(bundleManagerServiceProvider).getInstalledBundle(student.classId);
        if (installed == null) return null;
        final contentRepo = ref.read(contentRepositoryProvider);
        final subjects = await contentRepo.getSubjectsForClass(student.classId);
        if (subjects.isEmpty) return null;
        final topics = await contentRepo.getTopicsForSubject(subjects.first.id);
        if (topics.isEmpty) return null;
        return topics.first.id;
      }(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final topicId = snapshot.data;
        if (topicId == null) {
          return const _LockedTabScaffold(
            title: 'Practice',
            message: 'Download your approved class curriculum to start offline adaptive quizzes.',
            showDownloadButton: true,
          );
        }
        return AdaptiveQuizScreen(topicId: topicId);
      },
    );
  }
}

class _LockedTabScaffold extends StatelessWidget {
  final String title;
  final String message;
  final bool showDownloadButton;

  const _LockedTabScaffold({
    required this.title,
    required this.message,
    required this.showDownloadButton,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 42, color: AppColors.primaryIndigo),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: AppColors.secondaryText, height: 1.4),
                ),
                if (showDownloadButton) ...[
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.push('/content-packs'),
                    child: const Text('Download Class Resources'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
