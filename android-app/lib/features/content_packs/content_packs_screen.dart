import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../services/bundles/bundle_manager_service.dart';
import '../../shared/providers/app_providers.dart';

class ContentPacksScreen extends ConsumerStatefulWidget {
  const ContentPacksScreen({super.key});

  @override
  ConsumerState<ContentPacksScreen> createState() => _ContentPacksScreenState();
}

class _ContentPacksScreenState extends ConsumerState<ContentPacksScreen> {
  List<BundleCatalogItem> _catalogue = [];
  Map<String, InstalledBundleInfo> _installed = {};
  List<AudioBundleCatalogItem> _audioCatalogue = [];
  Map<String, InstalledAudioBundleInfo> _installedAudio = {};
  bool _isLoading = true;
  String? _catalogError;

  final Map<String, double> _progressMap = {};
  final Map<String, String> _stageMap = {};
  final Map<String, String> _errorMap = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final student = ref.read(activeStudentProvider).value;
    if (student == null || !student.hasApprovedClassroom) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _catalogError = null;
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _catalogError = null;
    });

    final manager = ref.read(bundleManagerServiceProvider);
    final installedMap = await manager.getInstalledBundlesMap();
    final installedAudioMap = await manager.getInstalledAudioBundlesMap();

    List<BundleCatalogItem> catalogue = [];
    List<AudioBundleCatalogItem> audioCatalogue = [];
    String? catErr;
    try {
      catalogue = await manager.fetchPublishedCatalogue();
      audioCatalogue = await manager.fetchPublishedAudioCatalogue();
    } catch (e) {
      catErr = e.toString().replaceFirst('Exception: ', '');
    }

    if (!mounted) return;
    setState(() {
      _installed = installedMap;
      _installedAudio = installedAudioMap;
      _catalogue = catalogue;
      _audioCatalogue = audioCatalogue;
      _catalogError = catErr;
      _isLoading = false;
    });
  }

  Future<void> _downloadBundle(BundleCatalogItem item) async {
    setState(() {
      _progressMap[item.classId] = 0.01;
      _stageMap[item.classId] = 'Starting download...';
      _errorMap.remove(item.classId);
    });

    try {
      final manager = ref.read(bundleManagerServiceProvider);
      await manager.downloadAndInstallBundle(
        item,
        onProgress: (stage, prog, message) {
          if (!mounted) return;
          setState(() {
            _progressMap[item.classId] = prog;
            _stageMap[item.classId] = message;
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _progressMap.remove(item.classId);
        _stageMap.remove(item.classId);
      });
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.classId.toUpperCase().replaceAll('_', ' ')} bundle installed offline!'),
          backgroundColor: AppColors.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _progressMap.remove(item.classId);
        _stageMap.remove(item.classId);
        _errorMap[item.classId] = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _removeBundle(String classId) async {
    final manager = ref.read(bundleManagerServiceProvider);
    await manager.removeBundle(classId);
    final activeView = ref.read(activeViewClassIdProvider);
    if (activeView == classId) {
      ref.read(activeViewClassIdProvider.notifier).state = null;
    }
    await _loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bundle removed. Your learning progress was preserved.')),
    );
  }

  Future<void> _downloadAudioBundle(AudioBundleCatalogItem item) async {
    try {
      await ref.read(bundleManagerServiceProvider).downloadAndInstallAudioBundle(item);
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.classId.toUpperCase().replaceAll('_', ' ')} offline audio lectures installed!'),
          backgroundColor: AppColors.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  Future<void> _confirmRemoveAudio(String classId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Offline Audio?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text(
          'Remove offline audio lectures? Your chapters, quizzes and learning progress will not be deleted. You can download the audio again later.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.errorRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove Audio'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(bundleManagerServiceProvider).removeAudioBundle(classId);
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Offline audio removed. Chapters, quizzes and progress preserved.')),
      );
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(activeStudentProvider).value;
    final isApproved = student?.hasApprovedClassroom == true;
    final primaryClassId = student?.classId ?? 'class_6';

    if (!isApproved) {
      return Scaffold(
        appBar: AppBar(title: const Text('Download Learning Materials')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline_rounded, size: 44, color: Color(0xFFD97706)),
                  const SizedBox(height: 12),
                  const Text(
                    'Teacher Approval Required',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Enter your teacher\'s classroom code on the dashboard. Once your teacher approves your request, your grade\'s curriculum and optional audio bundles will unlock here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.secondaryText, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Back to Dashboard'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final allClassIds = [primaryClassId];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Download Learning Materials'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Required Exploration Isolation Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFEFF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF06B6D4)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.explore_rounded, color: Color(0xFF0891B2), size: 26),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Personal Practice Mode',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0E7490),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Explore other classes freely. Your practice in these classes will not affect your school classroom progress.',
                                style: TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF155E75)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (_catalogError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.errorRed.withOpacity(0.4)),
                      ),
                      child: Text(
                        'Offline catalogue mode: $_catalogError',
                        style: const TextStyle(fontSize: 12, color: AppColors.errorRed),
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  ...allClassIds.map((classId) {
                    final isPrimary = classId == primaryClassId;
                    final installed = _installed[classId];
                    final catItem = _catalogue.where((c) => c.classId == classId).firstOrNull;
                    final isDownloading = _progressMap.containsKey(classId);
                    final progress = _progressMap[classId] ?? 0.0;
                    final stage = _stageMap[classId] ?? '';
                    final err = _errorMap[classId];
                    final hasUpdate = installed != null && catItem != null && installed.version != catItem.version;

                    final displayTitle = classId.toUpperCase().replaceAll('_', ' ');
                    final subjectsList = catItem?.includedSubjects ?? installed?.includedSubjects ?? [];
                    final coverage = catItem?.curriculumCoverage ?? installed?.curriculumCoverage ?? 'Connect to internet to view bundle details';
                    final sizeBytes = catItem?.fileSizeBytes ?? installed?.fileSizeBytes ?? 0;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isPrimary ? AppColors.primaryIndigo : const Color(0xFFE2E8F0),
                          width: isPrimary ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                displayTitle,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isPrimary ? const Color(0xFFEEF2FF) : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isPrimary ? 'MY CLASS' : 'PERSONAL PRACTICE',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: isPrimary ? AppColors.primaryIndigo : AppColors.secondaryText,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              if (sizeBytes > 0)
                                Text(
                                  _formatBytes(sizeBytes),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.secondaryText),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (subjectsList.isNotEmpty)
                            Text(
                              'Subjects: ${subjectsList.join(', ')}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            coverage,
                            style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
                          ),
                          if (installed != null) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.successGreen),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Installed v${installed.version} • ${installed.chapterCount} chapters • ${installed.questionCount} questions',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.green.shade700),
                                  ),
                                ),
                              ],
                            ),
                            if (ref.read(bundleManagerServiceProvider).getMetricsForClass(classId) != null) ...[
                              const SizedBox(height: 8),
                              _buildMetricsBox(ref.read(bundleManagerServiceProvider).getMetricsForClass(classId)!),
                            ],
                          ],

                          if (isDownloading) ...[
                            const SizedBox(height: 12),
                            LinearProgressIndicator(value: progress),
                            const SizedBox(height: 6),
                            Text(stage, style: const TextStyle(fontSize: 12, color: AppColors.primaryIndigo)),
                          ],

                          if (err != null) ...[
                            const SizedBox(height: 8),
                            Text(err, style: const TextStyle(fontSize: 12, color: AppColors.errorRed)),
                          ],

                          const SizedBox(height: 12),
                          Row(
                            children: [
                              if (installed != null) ...[
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      ref.read(activeViewClassIdProvider.notifier).state =
                                          isPrimary ? null : classId;
                                      context.go('/home');
                                    },
                                    icon: const Icon(Icons.menu_book_rounded, size: 18),
                                    label: Text(isPrimary ? 'Open My Class' : 'Explore Class'),
                                  ),
                                ),
                                if (!isPrimary) ...[
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: () => _removeBundle(classId),
                                    child: const Text('Remove'),
                                  ),
                                ],
                              ] else if (catItem != null && !isDownloading) ...[
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _downloadBundle(catItem),
                                    icon: Icon(err != null ? Icons.refresh_rounded : Icons.download_rounded, size: 18),
                                    label: Text(err != null ? 'Retry Download' : 'Download Bundle'),
                                  ),
                                ),
                              ] else if (!isDownloading) ...[
                                const Expanded(
                                  child: Text(
                                    'Bundle unavailable offline. Connect to internet to fetch.',
                                    style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
                                  ),
                                ),
                              ],

                              if (hasUpdate && !isDownloading) ...[
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: () => _downloadBundle(catItem),
                                  child: const Text('Update'),
                                ),
                              ],
                            ],
                          ),
                          const Divider(height: 22),
                          _buildOptionalAudioSection(
                            classId: classId,
                            isPrimary: isPrimary,
                            hasCurriculum: installed != null,
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }

  Widget _buildMetricsBox(BundleInstallMetrics m) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Measured Install Performance',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primaryIndigo),
          ),
          const SizedBox(height: 4),
          Text(
            'Downloaded: ${(m.downloadedBytes / 1024).toStringAsFixed(1)} KB / ${(m.expectedBytes / 1024).toStringAsFixed(1)} KB • Speed: ${m.averageSpeedKbps.toStringAsFixed(1)} KB/s',
            style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
          ),
          Text(
            'Timings: Download ${m.downloadDurationMs}ms • SHA-256 ${m.checksumDurationMs}ms • Extract ${m.extractionDurationMs}ms • SQLite ${m.sqliteImportDurationMs}ms • Total ${m.totalDurationMs}ms',
            style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
          ),
          Text(
            'Extracted Content Size: ${(m.installedSizeBytes / 1024).toStringAsFixed(1)} KB',
            style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionalAudioSection({
    required String classId,
    required bool isPrimary,
    required bool hasCurriculum,
  }) {
    final manager = ref.watch(bundleManagerServiceProvider);
    final installedAudio = _installedAudio[classId];
    final audioCat = _audioCatalogue.where((a) => a.classId == classId).firstOrNull;
    final hasUpdate = installedAudio != null && audioCat != null && installedAudio.version != audioCat.version;

    return ValueListenableBuilder<Map<String, AudioBundleProgress>>(
      valueListenable: manager.audioProgressNotifier,
      builder: (context, progressMap, _) {
        final prog = progressMap[classId];
        final isDownloading = prog != null &&
            (prog.status == AudioBundleStatus.downloading ||
                prog.status == AudioBundleStatus.verifying ||
                prog.status == AudioBundleStatus.installing);

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.headphones_rounded, size: 18, color: AppColors.primaryIndigo),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'OFFLINE AUDIO LECTURES',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.4),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: installedAudio != null ? const Color(0xFFF0FDF4) : const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      installedAudio != null ? 'Offline Ready' : 'Optional',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: installedAudio != null ? AppColors.successGreen : AppColors.primaryIndigo,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (installedAudio != null) ...[
                Text(
                  '${installedAudio.audioCount} revision lectures • English | ಕನ್ನಡ | हिन्दी • v${installedAudio.version} (${_formatBytes(installedAudio.extractedSizeBytes > 0 ? installedAudio.extractedSizeBytes : installedAudio.fileSizeBytes)})',
                  style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
                ),
              ] else if (audioCat != null) ...[
                Text(
                  '${audioCat.audioCount} revision lectures • English | ಕನ್ನಡ | हिन्दी\nDownload: ${_formatBytes(audioCat.fileSizeBytes)} • Storage: ${_formatBytes(audioCat.extractedSizeBytes)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
                ),
              ] else ...[
                const Text(
                  'Optional English, Kannada & Hindi chapter lectures.',
                  style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
                ),
              ],
              if (isDownloading) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(value: prog.progress > 0 ? prog.progress : null),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${prog.message} (${_formatBytes(prog.downloadedBytes)} / ${_formatBytes(prog.totalBytes)})',
                        style: const TextStyle(fontSize: 11, color: AppColors.primaryIndigo),
                      ),
                    ),
                    TextButton(
                      onPressed: () => manager.cancelAudioDownload(classId),
                      child: const Text('Cancel', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ] else ...[
                if (prog?.status == AudioBundleStatus.failed && prog?.error != null) ...[
                  const SizedBox(height: 6),
                  Text(prog!.error!, style: const TextStyle(fontSize: 11, color: AppColors.errorRed)),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (installedAudio != null) ...[
                      if (hasUpdate)
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _downloadAudioBundle(audioCat),
                            child: const Text('Update Audio', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                      if (hasUpdate) const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _confirmRemoveAudio(classId),
                        icon: const Icon(Icons.delete_outline_rounded, size: 16),
                        label: const Text('Remove Audio', style: TextStyle(fontSize: 12)),
                      ),
                    ] else if (audioCat != null) ...[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _downloadAudioBundle(audioCat),
                          icon: Icon(
                            prog?.status == AudioBundleStatus.failed ? Icons.refresh_rounded : Icons.download_rounded,
                            size: 16,
                          ),
                          label: Text(
                            prog?.status == AudioBundleStatus.failed ? 'Retry Audio' : 'Download Audio Bundle',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      if (isPrimary && hasCurriculum) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => context.go('/home'),
                          child: const Text('Skip for Now', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ],
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
