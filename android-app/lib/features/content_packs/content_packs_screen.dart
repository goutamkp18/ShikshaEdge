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
    setState(() {
      _isLoading = true;
      _catalogError = null;
    });

    final manager = ref.read(bundleManagerServiceProvider);
    final installedMap = await manager.getInstalledBundlesMap();

    List<BundleCatalogItem> catalogue = [];
    String? catErr;
    try {
      catalogue = await manager.fetchPublishedCatalogue();
    } catch (e) {
      catErr = e.toString().replaceFirst('Exception: ', '');
    }

    if (!mounted) return;
    setState(() {
      _installed = installedMap;
      _catalogue = catalogue;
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

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(activeStudentProvider).value;
    final primaryClassId = student?.classId ?? 'class_6';

    final allClassIds = ['class_3', 'class_4', 'class_5', 'class_6', 'class_7'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore Classes & Bundles'),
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
}
