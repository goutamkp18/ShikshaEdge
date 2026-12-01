import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../models/models.dart';
import '../../repositories/progress_repository.dart';
import '../../services/connectivity/connectivity_service.dart';
import '../../services/synchronization/sync_service.dart';
import '../../shared/providers/app_providers.dart';

class HomeDashboardScreen extends ConsumerStatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  ConsumerState<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen>
    with WidgetsBindingObserver {
  final _codeController = TextEditingController();
  final _codeFormKey = GlobalKey<FormState>();

  bool _isSubmittingRequest = false;
  bool _isCancellingRequest = false;
  bool _isRefreshingStatus = false;
  String? _requestError;

  RealtimeChannel? _realtimeChannel;
  String? _subscribedStudentId;
  StreamSubscription<bool>? _connectivitySub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connectivitySub = ref.read(connectivityServiceProvider).isOnlineStream.listen((online) {
      if (online && mounted) {
        _refreshDashboard();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refreshDashboard();
    }
  }

  void _ensureRealtimeSubscription(Student student) {
    if (_subscribedStudentId == student.id && _realtimeChannel != null) return;
    _subscribedStudentId = student.id;
    _realtimeChannel?.unsubscribe();
    ref.read(classroomServiceProvider).subscribeToEnrollmentUpdates(student, () {
      if (mounted) {
        _refreshDashboard();
      }
    }).then((channel) {
      if (!mounted) {
        channel?.unsubscribe();
        return;
      }
      _realtimeChannel = channel;
    });
  }

  Future<void> _refreshDashboard() async {
    if (_isRefreshingStatus) return;
    setState(() => _isRefreshingStatus = true);
    try {
      await ref.read(activeStudentProvider.notifier).refresh();
    } finally {
      if (mounted) setState(() => _isRefreshingStatus = false);
    }
  }

  Future<void> _submitJoinRequest(Student student) async {
    if (_isSubmittingRequest) return;
    setState(() => _requestError = null);
    if (!(_codeFormKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmittingRequest = true);
    try {
      await ref.read(classroomServiceProvider).submitClassroomJoinRequest(
            student: student,
            rawCode: _codeController.text,
          );
      _codeController.clear();
      await ref.read(activeStudentProvider.notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Classroom join request sent to your teacher.'),
          backgroundColor: AppColors.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _requestError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isSubmittingRequest = false);
    }
  }

  Future<void> _cancelJoinRequest(Student student, String requestId) async {
    if (_isCancellingRequest) return;
    setState(() => _isCancellingRequest = true);
    try {
      await ref.read(classroomServiceProvider).cancelClassroomJoinRequest(
            student: student,
            requestId: requestId,
          );
      await ref.read(activeStudentProvider.notifier).refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.errorRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isCancellingRequest = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySub?.cancel();
    _realtimeChannel?.unsubscribe();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final studentAsync = ref.watch(activeStudentProvider);
    final contentRepo = ref.watch(contentRepositoryProvider);
    final progressRepo = ref.watch(progressRepositoryProvider);
    final syncService = ref.watch(syncServiceProvider);
    final classroomService = ref.watch(classroomServiceProvider);
    final connectivityService = ref.watch(connectivityServiceProvider);

    return Scaffold(
      body: SafeArea(
        child: studentAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error loading profile: $err')),
          data: (student) {
            if (student == null) {
              return Center(
                child: ElevatedButton(
                  onPressed: () => context.go('/register'),
                  child: Text(loc.translate('create_profile')),
                ),
              );
            }

            _ensureRealtimeSubscription(student);

            return FutureBuilder<List<dynamic>>(
              future: Future.wait([
                classroomService.refreshEnrollmentState(student),
                connectivityService.checkReachability(),
                contentRepo.getSubjectsForClass(student.classId),
                progressRepo.getAnalyticsForStudent(student.id),
                progressRepo.getLastStartedLesson(student.id),
                syncService.getSyncState(),
              ]),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final enrollment = (snapshot.data?[0] as StudentEnrollmentState?) ??
                    StudentEnrollmentState(
                      status: student.hasApprovedClassroom
                          ? ClassroomEnrollmentStatus.approved
                          : ClassroomEnrollmentStatus.notJoined,
                      classroomId: student.classroomId,
                      classroomName: student.classroomName,
                      classId: student.classId,
                      section: student.classroomSection,
                      code: student.classroomCode,
                      isFromLocalCache: true,
                    );
                final reachability =
                    (snapshot.data?[1] as NetworkReachability?) ?? NetworkReachability.offline;
                final subjects = (snapshot.data?[2] as List<Subject>?) ?? [];
                final analytics = snapshot.data?[3] as StudentAnalytics?;
                final lastLesson = snapshot.data?[4] as Map<String, dynamic>?;
                final syncResult = snapshot.data?[5] as SyncResult?;

                final isApproved = enrollment.isApproved;
                final hasEvidence = analytics?.hasAssessmentEvidence == true;
                final masteryText = hasEvidence
                    ? '${((analytics?.overallMastery ?? 0) * 100).toInt()}%'
                    : 'Not assessed yet';
                final streak = analytics?.streakDays ?? 0;

                return RefreshIndicator(
                  onRefresh: _refreshDashboard,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Bar: Avatar, Name, Grade, Language & Connectivity/Sync Status
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: AppColors.primaryIndigo.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.primaryIndigo, width: 1.5),
                              ),
                              child: Center(
                                child: Text(
                                  _getAvatarEmoji(student.avatarId),
                                  style: const TextStyle(fontSize: 26),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    student.name,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${student.classId.toUpperCase().replaceAll('_', ' ')} • ${_getLanguageLabel(student.preferredLanguage)}'
                                    '${isApproved && (enrollment.classroomName ?? '').isNotEmpty ? ' • ${enrollment.classroomName}' : ''}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.secondaryText,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            _buildConnectivityAndSyncBadge(reachability, syncResult, isApproved),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Enrollment State Card
                        if (enrollment.status == ClassroomEnrollmentStatus.pending)
                          _buildPendingApprovalCard(
                            student: student,
                            request: enrollment.latestRequest,
                            reachability: reachability,
                          )
                        else if (enrollment.status == ClassroomEnrollmentStatus.rejected) ...[
                          _buildRejectedCard(enrollment.latestRequest),
                          const SizedBox(height: 14),
                          _buildJoinClassroomCard(student),
                        ] else if (enrollment.status == ClassroomEnrollmentStatus.notJoined ||
                            enrollment.status == ClassroomEnrollmentStatus.cancelled)
                          _buildJoinClassroomCard(student)
                        else ...[
                          // State C: Approved Classroom
                          _buildApprovedClassroomCard(context, enrollment),
                          const SizedBox(height: 18),

                          // Continue Learning ONLY if student actually started a lesson
                          if (lastLesson != null) ...[
                            _buildContinueLearningCard(context, loc, student, lastLesson),
                            const SizedBox(height: 18),
                          ],

                          // Stats Summary Row (Streak & Real Mastery)
                          Row(
                            children: [
                              Expanded(
                                child: _buildStatCard(
                                  icon: Icons.local_fire_department_rounded,
                                  iconColor: AppColors.warmYellow,
                                  value: '$streak Days',
                                  label: loc.translate('streak'),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _buildStatCard(
                                  icon: Icons.psychology_rounded,
                                  iconColor: AppColors.primaryIndigo,
                                  value: masteryText,
                                  label: loc.translate('mastery'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),

                          // Subjects Section
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                loc.translate('subjects'),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${subjects.length} Available',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.secondaryText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          if (subjects.isEmpty)
                            _buildDownloadCurriculumPromptCard(context, student.classId)
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: subjects.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                return _buildSubjectCard(
                                  context,
                                  subjects[index],
                                  student.preferredLanguage,
                                );
                              },
                            ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildConnectivityAndSyncBadge(
    NetworkReachability reachability,
    SyncResult? sync,
    bool isApproved,
  ) {
    Color bg;
    Color fg;
    IconData icon;
    String text;

    if (reachability == NetworkReachability.offline) {
      bg = const Color(0xFFEFF6FF);
      fg = AppColors.skyBlue;
      icon = Icons.cloud_off_rounded;
      text = 'Offline';
    } else if (reachability == NetworkReachability.internetOnlySupabaseUnreachable) {
      bg = const Color(0xFFFFFBEB);
      fg = AppColors.warmYellow;
      icon = Icons.wifi_tethering_error_rounded;
      text = 'Cloud Unreachable';
    } else if (!isApproved) {
      bg = const Color(0xFFF0FDF4);
      fg = AppColors.successGreen;
      icon = Icons.wifi_rounded;
      text = 'Online';
    } else if (sync != null && sync.status == SyncStatus.synced) {
      bg = const Color(0xFFF0FDF4);
      fg = AppColors.successGreen;
      icon = Icons.cloud_done_rounded;
      text = 'Synced';
    } else if (sync != null && sync.pendingCount > 0) {
      bg = const Color(0xFFFFFBEB);
      fg = AppColors.warmYellow;
      icon = Icons.sync_problem_rounded;
      text = '${sync.pendingCount} Pending';
    } else {
      bg = const Color(0xFFF0FDF4);
      fg = AppColors.successGreen;
      icon = Icons.wifi_rounded;
      text = 'Online';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJoinClassroomCard(Student student) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Form(
        key: _codeFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.class_rounded, color: AppColors.primaryIndigo, size: 24),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Join Your Classroom',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter the classroom code provided by your teacher. Once your teacher approves your request, you can download your learning resources.',
              style: TextStyle(fontSize: 13, color: AppColors.secondaryText, height: 1.4),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _codeController,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                TextInputFormatter.withFunction((oldValue, newValue) {
                  final normalized =
                      newValue.text.toUpperCase().replaceAll(RegExp(r'\s+'), '');
                  final delta = newValue.text.length - normalized.length;
                  final offset =
                      (newValue.selection.baseOffset - delta).clamp(0, normalized.length);
                  return TextEditingValue(
                    text: normalized,
                    selection: TextSelection.collapsed(offset: offset),
                  );
                }),
              ],
              onFieldSubmitted: (_) => _submitJoinRequest(student),
              decoration: InputDecoration(
                hintText: 'Enter classroom code',
                filled: true,
                fillColor: AppColors.background,
                prefixIcon: const Icon(Icons.qr_code_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.primaryIndigo, width: 2),
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Classroom code is required';
                }
                return null;
              },
            ),
            if (_requestError != null) ...[
              const SizedBox(height: 10),
              Text(
                _requestError!,
                style: const TextStyle(
                  color: AppColors.errorRed,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _isSubmittingRequest ? null : () => _submitJoinRequest(student),
              child: _isSubmittingRequest
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Send Join Request'),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.secondaryText),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Learning resources and curriculum downloads unlock after teacher approval.',
                      style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingApprovalCard({
    required Student student,
    required ClassroomJoinRequestInfo? request,
    required NetworkReachability reachability,
  }) {
    final requestedAt = request?.requestedAt.toLocal();
    final timeStr = requestedAt != null
        ? '${requestedAt.day}/${requestedAt.month}/${requestedAt.year} '
            '${requestedAt.hour.toString().padLeft(2, '0')}:${requestedAt.minute.toString().padLeft(2, '0')}'
        : '';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF59E0B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hourglass_top_rounded, color: Color(0xFFD97706)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Pending Approval',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (request != null) ...[
            Text(
              'Classroom: ${request.classroomName}'
              '${request.section != null && request.section!.isNotEmpty ? ' • Section ${request.section}' : ''}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            Text(
              'Grade: ${request.classId.toUpperCase().replaceAll('_', ' ')}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            if (timeStr.isNotEmpty)
              Text(
                'Submitted: $timeStr',
                style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
              ),
            const SizedBox(height: 10),
          ],
          const Text(
            'Your classroom join request has been sent. Your teacher must approve it before you can access learning resources.',
            style: TextStyle(fontSize: 13, color: Color(0xFF92400E), height: 1.4),
          ),
          if (reachability == NetworkReachability.offline) ...[
            const SizedBox(height: 8),
            const Text(
              'Internet connectivity is needed to check for teacher approval.',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.skyBlue),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: _isRefreshingStatus ? null : _refreshDashboard,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Refresh Status'),
                ),
              ),
              if (request != null) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: TextButton(
                    onPressed: _isCancellingRequest
                        ? null
                        : () => _cancelJoinRequest(student, request.requestId),
                    child: const Text(
                      'Cancel Request',
                      style: TextStyle(color: AppColors.errorRed, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRejectedCard(ClassroomJoinRequestInfo? request) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.errorRed),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.cancel_outlined, color: AppColors.errorRed),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Your classroom join request was not approved.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.errorRed,
                  ),
                ),
              ),
            ],
          ),
          if (request?.rejectionReason != null && request!.rejectionReason!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Reason: ${request.rejectionReason}',
              style: const TextStyle(fontSize: 13, color: AppColors.primaryText),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildApprovedClassroomCard(
    BuildContext context,
    StudentEnrollmentState enrollment,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.successGreen),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_rounded, color: AppColors.successGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Classroom Joined${enrollment.isFromLocalCache ? ' (Offline Verified)' : ''}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.green.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${enrollment.classroomName ?? 'Approved Classroom'}'
            '${enrollment.section != null && enrollment.section!.isNotEmpty ? ' • Section ${enrollment.section}' : ''}'
            ' • ${(enrollment.classId ?? '').toUpperCase().replaceAll('_', ' ')}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.successGreen,
              minimumSize: const Size(double.infinity, 44),
            ),
            onPressed: () => context.push('/content-packs'),
            icon: const Icon(Icons.download_for_offline_rounded, size: 20),
            label: const Text('Learning Resources & Offline Audio'),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadCurriculumPromptCard(BuildContext context, String classId) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Download Your Grade Curriculum',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Your classroom is approved! Download the required curriculum bundle for ${classId.toUpperCase().replaceAll('_', ' ')} to study offline. Optional audio lectures can be downloaded separately.',
            style: const TextStyle(fontSize: 13, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => context.push('/content-packs'),
            child: const Text('Download Curriculum Bundle'),
          ),
        ],
      ),
    );
  }

  Widget _buildContinueLearningCard(
    BuildContext context,
    AppLocalizations loc,
    Student student,
    Map<String, dynamic> lastLesson,
  ) {
    final title = student.preferredLanguage == 'kn'
        ? (lastLesson['lesson_title_kn'] as String? ?? lastLesson['lesson_title'] as String)
        : (lastLesson['lesson_title'] as String);
    final lessonId = lastLesson['lesson_id'] as String;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryIndigo, AppColors.deepIndigo],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'CONTINUE LEARNING',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryIndigo,
              minimumSize: const Size(double.infinity, 44),
            ),
            onPressed: () => context.push('/lesson/$lessonId'),
            icon: const Icon(Icons.play_circle_fill_rounded, size: 20),
            label: Text(
              loc.translate('read_lesson'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectCard(BuildContext context, Subject subject, String lang) {
    Color cardColor = AppColors.primaryIndigo;
    try {
      cardColor = Color(int.parse(subject.colorHex.replaceFirst('#', '0xFF')));
    } catch (_) {}

    final title = lang == 'kn' ? subject.nameKn : subject.name;

    return InkWell(
      onTap: () => context.push('/subject/${subject.id}', extra: subject),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: cardColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Icon(_getSubjectIcon(subject.iconName), color: cardColor, size: 26),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Topics • Lessons • Quizzes',
                    style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }

  String _getAvatarEmoji(String id) {
    switch (id) {
      case 'avatar_owl':
        return '🦉';
      case 'avatar_lion':
        return '🦁';
      case 'avatar_elephant':
        return '🐘';
      case 'avatar_fox':
        return '🦊';
      case 'avatar_rocket':
        return '🚀';
      case 'avatar_star':
        return '🌟';
      default:
        return '🎓';
    }
  }

  String _getLanguageLabel(String code) {
    switch (code) {
      case 'kn':
        return 'ಕನ್ನಡ';
      case 'hi':
        return 'हिन्दी';
      default:
        return 'English';
    }
  }

  IconData _getSubjectIcon(String icon) {
    switch (icon) {
      case 'calculate':
        return Icons.calculate_rounded;
      case 'science':
        return Icons.biotech_rounded;
      case 'menu_book':
        return Icons.menu_book_rounded;
      case 'translate':
        return Icons.translate_rounded;
      default:
        return Icons.school_rounded;
    }
  }
}
