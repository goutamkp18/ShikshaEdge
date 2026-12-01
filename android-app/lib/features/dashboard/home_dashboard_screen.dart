import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../models/models.dart';
import '../../repositories/progress_repository.dart';
import '../../services/bundles/bundle_manager_service.dart';
import '../../services/connectivity/connectivity_service.dart';
import '../../services/synchronization/sync_service.dart';
import '../../shared/providers/app_providers.dart';

class _DashboardSnapshot {
  final StudentEnrollmentState enrollment;
  final List<Subject> subjects;
  final StudentAnalytics analytics;
  final Map<String, dynamic>? lastLesson;
  final SyncResult syncResult;
  final InstalledBundleInfo? installedBundle;
  final InstalledAudioBundleInfo? installedAudio;
  final BundleCatalogItem? remoteCurriculumCatalog;
  final AudioBundleCatalogItem? remoteAudioCatalog;

  const _DashboardSnapshot({
    required this.enrollment,
    required this.subjects,
    required this.analytics,
    required this.lastLesson,
    required this.syncResult,
    required this.installedBundle,
    required this.installedAudio,
    required this.remoteCurriculumCatalog,
    required this.remoteAudioCatalog,
  });
}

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
  bool _audioPromptSkipped = false;
  bool _showingApprovalDialog = false;
  String? _requestError;

  RealtimeChannel? _realtimeChannel;
  String? _subscribedStudentId;
  ConnectivityService? _connectivityService;
  VoidCallback? _connectivityListener;
  NetworkReachability? _lastReachability;

  Future<_DashboardSnapshot>? _dashboardFuture;
  String? _loadedStudentId;
  int _loadedBundleRevision = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _connectivityService = ref.read(connectivityServiceProvider);
    _lastReachability = _connectivityService!.statusNotifier.value.reachability;
    _connectivityListener = () {
      final current = _connectivityService!.statusNotifier.value.reachability;
      if (current != _lastReachability) {
        final becameOnline = current == NetworkReachability.online &&
            _lastReachability != NetworkReachability.online;
        _lastReachability = current;
        if (becameOnline && mounted) {
          _refreshDashboard();
        }
      }
    };
    _connectivityService!.statusNotifier.addListener(_connectivityListener!);
    unawaited(_connectivityService!.refreshStatus());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(ref.read(connectivityServiceProvider).refreshStatus());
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

  Future<_DashboardSnapshot> _loadDashboardData(Student student) async {
    final classroomService = ref.read(classroomServiceProvider);
    final contentRepo = ref.read(contentRepositoryProvider);
    final progressRepo = ref.read(progressRepositoryProvider);
    final syncService = ref.read(syncServiceProvider);
    final bundleManager = ref.read(bundleManagerServiceProvider);

    final enrollment = await classroomService.refreshEnrollmentState(student);
    final authoritativeClassId = enrollment.classId ?? student.classId;

    final results = await Future.wait([
      contentRepo.getSubjectsForClass(authoritativeClassId).catchError((e) {
        debugPrint('[Dashboard] getSubjectsForClass error: $e');
        return const <Subject>[];
      }),
      progressRepo.getAnalyticsForStudent(student.id).catchError((e) {
        debugPrint('[Dashboard] getAnalyticsForStudent error: $e');
        return StudentAnalytics(
          overallMastery: 0.0,
          hasAssessmentEvidence: false,
          totalAttempts: 0,
          correctAttempts: 0,
          accuracyPercentage: 0.0,
          streakDays: 0,
          completedLessonsCount: 0,
          topicSummaries: const [],
          recentAttempts: const [],
          masteryHistorySpots: const [],
        );
      }),
      progressRepo.getLastStartedLesson(student.id).catchError((e) {
        debugPrint('[Dashboard] getLastStartedLesson error: $e');
        return null;
      }),
      syncService.getSyncState().catchError((e) {
        debugPrint('[Dashboard] getSyncState error: $e');
        return SyncResult(
          status: SyncStatus.failed,
          pendingCount: 0,
          message: 'Sync status unavailable',
        );
      }),
      bundleManager.getInstalledBundle(authoritativeClassId).catchError((e) {
        debugPrint('[Dashboard] getInstalledBundle error: $e');
        return null;
      }),
      bundleManager.getInstalledAudioBundle(authoritativeClassId).catchError((e) {
        debugPrint('[Dashboard] getInstalledAudioBundle error: $e');
        return null;
      }),
    ]);

    final installedBundle = results[4] as InstalledBundleInfo?;
    final installedAudio = results[5] as InstalledAudioBundleInfo?;
    BundleCatalogItem? remoteCatalog;
    AudioBundleCatalogItem? remoteAudioCatalog;
    if (enrollment.isApproved && installedBundle == null) {
      try {
        remoteCatalog = await bundleManager.fetchBundleForClass(authoritativeClassId);
      } catch (_) {}
      try {
        remoteAudioCatalog =
            await bundleManager.fetchAudioBundleForClass(authoritativeClassId);
      } catch (_) {}
    }

    return _DashboardSnapshot(
      enrollment: enrollment,
      subjects: results[0] as List<Subject>,
      analytics: results[1] as StudentAnalytics,
      lastLesson: results[2] as Map<String, dynamic>?,
      syncResult: results[3] as SyncResult,
      installedBundle: installedBundle,
      installedAudio: installedAudio,
      remoteCurriculumCatalog: remoteCatalog,
      remoteAudioCatalog: remoteAudioCatalog,
    );
  }

  Future<void> _refreshDashboard() async {
    if (_isRefreshingStatus) return;
    setState(() => _isRefreshingStatus = true);
    try {
      await ref.read(connectivityServiceProvider).refreshStatus();
      await ref.read(activeStudentProvider.notifier).refresh();
      final student = ref.read(activeStudentProvider).value;
      if (student != null && mounted) {
        setState(() {
          _dashboardFuture = _loadDashboardData(student);
        });
        await _dashboardFuture;
      }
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
      await _refreshDashboard();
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
      await _refreshDashboard();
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
    if (_connectivityListener != null && _connectivityService != null) {
      _connectivityService!.statusNotifier.removeListener(_connectivityListener!);
    }
    _realtimeChannel?.unsubscribe();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final studentAsync = ref.watch(activeStudentProvider);
    final bundleRevision = ref.watch(bundleRevisionProvider);
    final connectivityService = ref.watch(connectivityServiceProvider);

    return Scaffold(
      body: SafeArea(
        child: studentAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const Center(
            child: Text('Unable to load student profile. Please restart or retry.'),
          ),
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

            if (_dashboardFuture == null ||
                _loadedStudentId != student.id ||
                _loadedBundleRevision != bundleRevision) {
              _loadedStudentId = student.id;
              _loadedBundleRevision = bundleRevision;
              _dashboardFuture = _loadDashboardData(student);
            }

            return FutureBuilder<_DashboardSnapshot>(
              future: _dashboardFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final data = snapshot.data;
                final enrollment = data?.enrollment ??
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

                final isApproved = enrollment.isApproved;
                final subjects = data?.subjects ?? const <Subject>[];
                final analytics = data?.analytics;
                final lastLesson = data?.lastLesson;
                final syncResult = data?.syncResult;
                final installedBundle = data?.installedBundle;
                final installedAudio = data?.installedAudio;
                final hasEvidence = analytics?.hasAssessmentEvidence == true;
                final masteryText = hasEvidence
                    ? '${((analytics?.overallMastery ?? 0) * 100).toInt()}%'
                    : 'Not assessed';
                final streak = analytics?.streakDays ?? 0;
                final isCurriculumInstalled = isApproved && installedBundle != null;
                final metaSubjects =
                    data?.remoteCurriculumCatalog?.includedSubjects ?? const <String>[];

                if (isApproved && !isCurriculumInstalled && !_showingApprovalDialog) {
                  _maybeShowOneTimeApprovalDialog(student, enrollment);
                }

                return RefreshIndicator(
                  onRefresh: _refreshDashboard,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Bar: Avatar, Name, Grade, Language & Live Connectivity Badge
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
                                    '${(enrollment.classId ?? student.classId).toUpperCase().replaceAll('_', ' ')} • ${_getLanguageLabel(student.preferredLanguage)}'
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
                            ValueListenableBuilder<ConnectivitySnapshot>(
                              valueListenable: connectivityService.statusNotifier,
                              builder: (context, connSnap, _) {
                                return _buildConnectivityBadge(connSnap, syncResult, isApproved);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Enrollment / Classroom Status Card
                        if (enrollment.status == ClassroomEnrollmentStatus.pending)
                          ValueListenableBuilder<ConnectivitySnapshot>(
                            valueListenable: connectivityService.statusNotifier,
                            builder: (context, connSnap, _) {
                              return _buildPendingApprovalCard(
                                student: student,
                                request: enrollment.latestRequest,
                                reachability: connSnap.reachability,
                              );
                            },
                          )
                        else if (enrollment.status == ClassroomEnrollmentStatus.rejected) ...[
                          _buildRejectedCard(enrollment.latestRequest),
                          const SizedBox(height: 14),
                          _buildJoinClassroomCard(student),
                        ] else if (enrollment.status == ClassroomEnrollmentStatus.notJoined ||
                            enrollment.status == ClassroomEnrollmentStatus.cancelled)
                          _buildJoinClassroomCard(student)
                        else if (!isCurriculumInstalled)
                          _buildCompactDownloadReminderCard(
                            context: context,
                            enrollment: enrollment,
                            classId: enrollment.classId ?? student.classId,
                            catalog: data?.remoteCurriculumCatalog,
                            audioCatalog: data?.remoteAudioCatalog,
                          )
                        else ...[
                          _buildApprovedClassroomCard(context, enrollment),
                          if (installedAudio == null && !_audioPromptSkipped) ...[
                            const SizedBox(height: 14),
                            _buildOptionalAudioPromptCard(context),
                          ],
                        ],
                        const SizedBox(height: 18),

                        // Continue Learning ONLY if approved, curriculum installed, and genuine lesson activity exists
                        if (isCurriculumInstalled && lastLesson != null) ...[
                          _buildContinueLearningCard(context, loc, student, lastLesson),
                          const SizedBox(height: 18),
                        ],

                        // Stats Summary Row (Always visible: Streak & Real Mastery / Not assessed yet)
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
                        const SizedBox(height: 18),

                        // Adaptive Quiz Card (Locked before approval or before curriculum install)
                        _buildAdaptiveQuizStatusCard(
                          context: context,
                          isApproved: isApproved,
                          isCurriculumInstalled: isCurriculumInstalled,
                          subjects: subjects,
                        ),
                        const SizedBox(height: 22),

                        // Subjects Section (Always visible with state-appropriate cards)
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
                              !isApproved
                                  ? 'Locked'
                                  : (isCurriculumInstalled
                                      ? '${subjects.length} Available'
                                      : (metaSubjects.isNotEmpty
                                          ? '${metaSubjects.length} Available'
                                          : 'Download Required')),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.secondaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (!isApproved)
                          _buildLockedSubjectsCard()
                        else if (!isCurriculumInstalled)
                          _buildPendingDownloadSubjectsList(context, metaSubjects)
                        else if (subjects.isEmpty)
                          _buildLockedSubjectsCard()
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: subjects.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 16),
                            itemBuilder: (context, index) {
                              return _buildSubjectCard(
                                context,
                                subjects[index],
                                student.preferredLanguage,
                              );
                            },
                          ),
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

  Widget _buildConnectivityBadge(
    ConnectivitySnapshot connSnap,
    SyncResult? sync,
    bool isApproved,
  ) {
    Color bg;
    Color fg;
    IconData icon;
    String text;

    switch (connSnap.reachability) {
      case NetworkReachability.checking:
        bg = const Color(0xFFEEF2FF);
        fg = AppColors.primaryIndigo;
        icon = Icons.sync_rounded;
        text = 'Checking connection';
        break;
      case NetworkReachability.offline:
        bg = const Color(0xFFEFF6FF);
        fg = AppColors.skyBlue;
        icon = Icons.cloud_off_rounded;
        text = 'Offline';
        break;
      case NetworkReachability.internetOnlySupabaseUnreachable:
        bg = const Color(0xFFFFFBEB);
        fg = AppColors.warmYellow;
        icon = Icons.cloud_queue_rounded;
        text = 'Server unavailable';
        break;
      case NetworkReachability.online:
        if (isApproved && sync != null && sync.status == SyncStatus.syncing) {
          bg = const Color(0xFFEEF2FF);
          fg = AppColors.primaryIndigo;
          icon = Icons.sync_rounded;
          text = 'Syncing';
        } else if (isApproved && sync != null && sync.status == SyncStatus.synced) {
          bg = const Color(0xFFF0FDF4);
          fg = AppColors.successGreen;
          icon = Icons.cloud_done_rounded;
          text = 'Online';
        } else {
          bg = const Color(0xFFF0FDF4);
          fg = AppColors.successGreen;
          icon = Icons.wifi_rounded;
          text = 'Online';
        }
        break;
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
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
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
          const Row(
            children: [
              Icon(Icons.hourglass_top_rounded, color: Color(0xFFD97706)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pending Teacher Approval',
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

  Future<void> _maybeShowOneTimeApprovalDialog(
    Student student,
    StudentEnrollmentState enrollment,
  ) async {
    final approvalKey =
        'approved_popup_ack_${student.id}_${enrollment.classroomId ?? enrollment.code ?? student.classId}';
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(approvalKey) == true || !mounted || _showingApprovalDialog) {
      return;
    }
    _showingApprovalDialog = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _showingApprovalDialog = false;
        return;
      }
      await prefs.setBool(approvalKey, true);
      final gradeLabel =
          (enrollment.classId ?? student.classId).toUpperCase().replaceAll('_', ' ');
      final sectionLabel =
          (enrollment.section != null && enrollment.section!.isNotEmpty)
              ? ' • Section ${enrollment.section}'
              : '';
      if (!mounted) return;
      final goDownload = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.verified_rounded, color: AppColors.successGreen),
              SizedBox(width: 8),
              Expanded(child: Text('Classroom Approved!')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${enrollment.classroomName ?? 'Your Classroom'} ($gradeLabel$sectionLabel)',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your teacher has accepted your classroom join request. You can now download your grade\'s learning resources for offline study.',
                style: TextStyle(fontSize: 13, height: 1.4),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Later'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.successGreen,
                minimumSize: const Size(0, 42),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Download Resources'),
            ),
          ],
        ),
      );
      _showingApprovalDialog = false;
      if (goDownload == true && mounted) {
        context.push('/content-packs');
      }
    });
  }

  Widget _buildCompactDownloadReminderCard({
    required BuildContext context,
    required StudentEnrollmentState enrollment,
    required String classId,
    required BundleCatalogItem? catalog,
    required AudioBundleCatalogItem? audioCatalog,
  }) {
    final sizeText = catalog != null
        ? '${(catalog.fileSizeBytes / 1024).toStringAsFixed(1)} KB'
        : 'Ready';
    final chaptersText = catalog != null ? '${catalog.chapterCount} ch' : '';
    final questionsText = catalog != null ? '${catalog.questionCount} Qs' : '';
    final metaLine = [
      if (chaptersText.isNotEmpty) chaptersText,
      if (questionsText.isNotEmpty) questionsText,
      sizeText,
    ].join(' • ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.successGreen),
      ),
      child: Row(
        children: [
          const Icon(Icons.download_for_offline_rounded, color: AppColors.successGreen, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${classId.toUpperCase().replaceAll('_', ' ')} • All Subjects (${enrollment.classroomName ?? 'Classroom Approved'})',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.green.shade900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Download full ${classId.toUpperCase().replaceAll('_', ' ')} curriculum ($metaLine) to start offline learning.',
                  style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.successGreen,
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            onPressed: () => context.push('/content-packs'),
            child: const Text('Download', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildAdaptiveQuizStatusCard({
    required BuildContext context,
    required bool isApproved,
    required bool isCurriculumInstalled,
    required List<Subject> subjects,
  }) {
    final unlocked = isApproved && isCurriculumInstalled && subjects.isNotEmpty;
    final subtitle = !isApproved
        ? 'Locked until teacher approves your classroom request'
        : (!isCurriculumInstalled
            ? 'Locked • Download your class curriculum to start adaptive quizzes'
            : 'Practice offline with BKT adaptive difficulty');

    return InkWell(
      onTap: unlocked
          ? () => context.push('/subject/${subjects.first.id}', extra: subjects.first)
          : null,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: unlocked ? const Color(0xFFECFDF5) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: unlocked ? const Color(0xFFA7F3D0) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: unlocked ? AppColors.successGreen : const Color(0xFFCBD5E1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                unlocked ? Icons.bolt_rounded : Icons.lock_outline_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Adaptive Quiz',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: unlocked ? const Color(0xFF065F46) : AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: unlocked ? const Color(0xFF047857) : AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              unlocked ? Icons.arrow_forward_ios_rounded : Icons.lock_rounded,
              size: 16,
              color: unlocked ? AppColors.successGreen : AppColors.secondaryText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLockedSubjectsCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Row(
        children: [
          Icon(Icons.lock_outline_rounded, color: AppColors.secondaryText, size: 28),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Learning resources are locked. Enter your classroom code above and wait for teacher approval to unlock your grade subjects.',
              style: TextStyle(fontSize: 13, color: AppColors.secondaryText, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingDownloadSubjectsList(
    BuildContext context,
    List<String> metaSubjects,
  ) {
    if (metaSubjects.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Row(
          children: [
            Icon(Icons.download_for_offline_outlined, color: AppColors.primaryIndigo, size: 26),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Download Required: Tap "Download Class Resources" above to install your grade subjects offline.',
                style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metaSubjects.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final name = metaSubjects[index];
        return InkWell(
          onTap: () => context.push('/content-packs'),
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
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryIndigo.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.lock_outline_rounded, color: AppColors.primaryIndigo),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Download Required',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.download_rounded, color: AppColors.primaryIndigo),
              ],
            ),
          ),
        );
      },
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
      child: Row(
        children: [
          const Icon(Icons.verified_rounded, color: AppColors.successGreen),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  enrollment.classroomName ?? 'Approved Classroom',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.green.shade900,
                  ),
                ),
                Text(
                  '${(enrollment.classId ?? '').toUpperCase().replaceAll('_', ' ')}'
                  '${enrollment.section != null && enrollment.section!.isNotEmpty ? ' • Section ${enrollment.section}' : ''}'
                  ' • Curriculum Installed',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.push('/content-packs'),
            child: const Text('Resources'),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionalAudioPromptCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.headphones_rounded, color: AppColors.primaryIndigo),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Optional Offline Audio Lectures',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Your curriculum works offline without audio. Download revision lectures in English, Kannada, and Hindi anytime.',
            style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: () => context.push('/content-packs'),
                  child: const Text('Download Audio Lectures', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => setState(() => _audioPromptSkipped = true),
                child: const Text('Skip for Now', style: TextStyle(fontSize: 12)),
              ),
            ],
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
                  maxLines: 2,
                  softWrap: true,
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
