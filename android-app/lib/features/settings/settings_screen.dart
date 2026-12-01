import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../models/models.dart';
import '../../services/bundles/bundle_manager_service.dart';
import '../../services/synchronization/sync_service.dart';
import '../../shared/providers/app_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isSyncing = false;

  Future<void> _showEditProfileDialog(Student student) async {
    final nameCtrl = TextEditingController(text: student.name);
    final schoolCtrl = TextEditingController(text: student.schoolName ?? '');
    final addrCtrl = TextEditingController(text: student.schoolAddress ?? '');
    final distCtrl = TextEditingController(text: student.district ?? '');
    final stateCtrl = TextEditingController(text: student.state ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Student Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
              TextField(controller: schoolCtrl, decoration: const InputDecoration(labelText: 'School Name')),
              TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'School Address')),
              TextField(controller: distCtrl, decoration: const InputDecoration(labelText: 'District')),
              TextField(controller: stateCtrl, decoration: const InputDecoration(labelText: 'State')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      final updated = student.copyWith(
        name: nameCtrl.text.trim(),
        schoolName: schoolCtrl.text.trim(),
        schoolAddress: addrCtrl.text.trim(),
        district: distCtrl.text.trim(),
        state: stateCtrl.text.trim(),
        updatedAt: DateTime.now(),
        lastActiveAt: DateTime.now(),
      );
      await ref.read(studentRepositoryProvider).updateStudent(updated);
      await ref.read(activeStudentProvider.notifier).refresh();
    }
    nameCtrl.dispose();
    schoolCtrl.dispose();
    addrCtrl.dispose();
    distCtrl.dispose();
    stateCtrl.dispose();
  }

  Future<void> _triggerManualSync() async {
    setState(() => _isSyncing = true);
    final syncService = ref.read(syncServiceProvider);
    final result = await syncService.synchronize();

    if (!mounted) return;
    setState(() => _isSyncing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.status == SyncStatus.synced ? AppColors.successGreen : AppColors.errorRed,
        action: result.status == SyncStatus.failed
            ? SnackBarAction(
                label: 'View Logs',
                textColor: Colors.white,
                onPressed: _showDiagnosticsBottomSheet,
              )
            : null,
      ),
    );
  }

  void _showDiagnosticsBottomSheet() {
    final syncService = ref.read(syncServiceProvider);
    final logs = syncService.diagnosticLogs;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.receipt_long_rounded, color: AppColors.primaryIndigo),
                  const SizedBox(width: 8),
                  const Text(
                    'Sync Diagnostics Log',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(),
              Expanded(
                child: logs.isEmpty
                    ? const Center(
                        child: Text(
                          'No synchronization attempts logged yet.\nTap "Sync Progress Now" to initiate.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.secondaryText),
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        itemCount: logs.length,
                        itemBuilder: (context, idx) {
                          final line = logs[idx];
                          final isError = line.contains('Error') || line.contains('failed');
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              line,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                color: isError ? AppColors.errorRed : const Color(0xFF334155),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSwitchStudentDialog(List<Student> allStudents, Student? current) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Switch Student Profile'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: allStudents.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (context, idx) {
              final s = allStudents[idx];
              final isCurrent = s.id == current?.id;
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primaryIndigo.withOpacity(0.12),
                  child: Text(_getAvatarEmoji(s.avatarId)),
                ),
                title: Text(s.name, style: TextStyle(fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal)),
                subtitle: Text('${s.classId.toUpperCase()} • ${s.preferredLanguage.toUpperCase()}'),
                trailing: isCurrent ? const Icon(Icons.check_circle_rounded, color: AppColors.successGreen) : null,
                onTap: () async {
                  await ref.read(activeStudentProvider.notifier).selectStudent(s.id);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.push('/register');
            },
            child: const Text('+ Add New Student'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final student = ref.watch(activeStudentProvider).value;
    final studentRepo = ref.watch(studentRepositoryProvider);
    final themeMode = ref.watch(themeModeProvider);
    final syncService = ref.watch(syncServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.translate('settings')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Student Profile Header Card
            if (student != null) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppColors.primaryIndigo.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              _getAvatarEmoji(student.avatarId),
                              style: const TextStyle(fontSize: 28),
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
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${student.username != null && student.username!.isNotEmpty ? '@${student.username} • ' : ''}${student.classId.toUpperCase().replaceAll('_', ' ')} • ${student.phoneNumber ?? 'No phone'}',
                                style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                student.hasApprovedClassroom
                                    ? 'Classroom: ${student.classroomName ?? student.classroomCode ?? 'Approved'}'
                                    : 'Classroom: Not enrolled yet',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: student.hasApprovedClassroom
                                      ? AppColors.successGreen
                                      : const Color(0xFFD97706),
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: () async {
                            final all = await studentRepo.getAllStudents();
                            _showSwitchStudentDialog(all, student);
                          },
                          child: const Text('Switch', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    const Divider(height: 22),
                    Text(
                      'School: ${student.schoolName ?? 'Not provided'}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    if ((student.schoolAddress ?? '').isNotEmpty ||
                        (student.district ?? '').isNotEmpty ||
                        (student.state ?? '').isNotEmpty)
                      Text(
                        '${student.schoolAddress ?? ''}'
                        '${(student.district ?? '').isNotEmpty ? ', ${student.district}' : ''}'
                        '${(student.state ?? '').isNotEmpty ? ', ${student.state}' : ''}',
                        style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
                          onPressed: () => _showEditProfileDialog(student),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Edit Profile', style: TextStyle(fontSize: 12)),
                        ),
                        const SizedBox(width: 10),
                        TextButton.icon(
                          onPressed: () async {
                            await ref.read(classroomServiceProvider).signOutStudent();
                            if (mounted) context.go('/register');
                          },
                          icon: const Icon(Icons.logout_rounded, size: 16, color: AppColors.errorRed),
                          label: const Text(
                            'Sign Out',
                            style: TextStyle(fontSize: 12, color: AppColors.errorRed),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Preferences Section
            const Text(
              'App Preferences',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  // Language Setting
                  ListTile(
                    leading: const Icon(Icons.language_rounded, color: AppColors.primaryIndigo),
                    title: const Text('Learning Language'),
                    subtitle: Text(
                      student?.preferredLanguage == 'kn'
                          ? 'ಕನ್ನಡ (Kannada)'
                          : (student?.preferredLanguage == 'hi' ? 'हिन्दी (Hindi)' : 'English'),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showLanguageSelector(student),
                  ),
                  const Divider(height: 1),
                  // Dark Mode Setting
                  SwitchListTile(
                    secondary: const Icon(Icons.dark_mode_outlined, color: AppColors.primaryIndigo),
                    title: const Text('Dark Theme'),
                    subtitle: const Text('Comfortable night reading'),
                    value: themeMode == ThemeMode.dark,
                    onChanged: (val) {
                      ref.read(themeModeProvider.notifier).toggleTheme();
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Content & Storage Section
            const Text(
              'Offline Storage & Curriculum',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.inventory_2_outlined, color: AppColors.primaryIndigo),
                    title: const Text('Offline Learning Packs'),
                    subtitle: const Text('Manage curriculum & optional audio bundles'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      context.push('/content-packs');
                    },
                  ),
                  const Divider(height: 1),
                  FutureBuilder<Map<String, dynamic>>(
                    future: () async {
                      final mgr = ref.read(bundleManagerServiceProvider);
                      final installedMap = await mgr.getInstalledAudioBundlesMap();
                      List<AudioBundleCatalogItem> catalog = [];
                      try {
                        catalog = await mgr.fetchPublishedAudioCatalogue();
                      } catch (_) {}
                      return {'installed': installedMap, 'catalog': catalog};
                    }(),
                    builder: (context, snap) {
                      final installedMap =
                          (snap.data?['installed'] as Map<String, InstalledAudioBundleInfo>?) ?? {};
                      final catalog = (snap.data?['catalog'] as List<AudioBundleCatalogItem>?) ?? [];
                      final isApproved = student?.hasApprovedClassroom == true;
                      final myClassId = student?.classId ?? '';
                      const allGrades = ['class_3', 'class_4', 'class_5', 'class_6', 'class_7'];

                      return ExpansionTile(
                        leading: const Icon(Icons.headphones_rounded, color: AppColors.primaryIndigo),
                        title: const Text('Offline Audio Packs'),
                        subtitle: Text(
                          installedMap.containsKey(myClassId)
                              ? '${myClassId.toUpperCase().replaceAll('_', ' ')} • ${installedMap[myClassId]!.audioCount} lectures installed'
                              : 'All 5 grades • Optional offline audio (EN/KN/HI)',
                        ),
                        children: allGrades.map((cls) {
                          final inst = installedMap[cls];
                          final cat = catalog.cast<AudioBundleCatalogItem?>().firstWhere(
                                (c) => c?.classId == cls,
                                orElse: () => null,
                              );
                          final isAuthorized = isApproved && cls == myClassId;
                          final gradeLabel = cls.toUpperCase().replaceAll('_', ' ');
                          final sizeMb = cat != null
                              ? '${(cat.fileSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB'
                              : (inst != null
                                  ? '${(inst.extractedSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB'
                                  : '--');
                          final countStr = cat != null
                              ? '${cat.audioCount} recordings'
                              : (inst != null ? '${inst.audioCount} recordings' : 'Optional audio');

                          return ListTile(
                            dense: true,
                            title: Text('$gradeLabel Audio Pack${cls == myClassId ? ' (My Class)' : ''}'),
                            subtitle: Text('$countStr • EN/KN/HI • $sizeMb${cat != null ? ' • v${cat.version}' : ''}'),
                            trailing: !isAuthorized
                                ? const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.secondaryText)
                                : (inst != null
                                    ? TextButton(
                                        onPressed: () async {
                                          final ok = await showDialog<bool>(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                              title: const Text('Remove Offline Audio?'),
                                              content: const Text(
                                                'Remove offline audio lectures? Your chapters, quizzes and learning progress will not be deleted.',
                                              ),
                                              actions: [
                                                TextButton(
                                                    onPressed: () => Navigator.pop(ctx, false),
                                                    child: const Text('Cancel')),
                                                ElevatedButton(
                                                  style: ElevatedButton.styleFrom(
                                                      backgroundColor: AppColors.errorRed),
                                                  onPressed: () => Navigator.pop(ctx, true),
                                                  child: const Text('Remove Audio'),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (ok == true) {
                                            await ref
                                                .read(bundleManagerServiceProvider)
                                                .removeAudioBundle(cls);
                                            ref.read(bundleRevisionProvider.notifier).state++;
                                            if (mounted) setState(() {});
                                          }
                                        },
                                        child: const Text('Remove',
                                            style: TextStyle(color: AppColors.errorRed)),
                                      )
                                    : TextButton(
                                        onPressed: () => context.push('/content-packs'),
                                        child: const Text('Download'),
                                      )),
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.storage_rounded, color: AppColors.primaryIndigo),
                    title: const Text('Local SQLite Database'),
                    subtitle: const Text('shikshaedge.db • Healthy & Sandboxed'),
                    trailing: const Icon(Icons.check_circle_rounded, color: AppColors.successGreen, size: 20),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Backend Synchronization Section
            const Text(
              'Cloud Synchronization',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),

            FutureBuilder<SyncResult>(
              future: syncService.getSyncState(),
              builder: (context, snapshot) {
                final state = snapshot.data;
                final pending = state?.pendingCount ?? 0;
                final localOnly = state?.localOnlyCount ?? 0;
                final metrics = state?.metrics ?? syncService.lastMetrics;

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.cloud_sync_rounded, color: AppColors.primaryIndigo, size: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  state?.message ?? 'Sync queue operational.',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Pending academic: $pending • Local-only exploration: $localOnly',
                                  style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (metrics != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Last Sync: ${metrics.recordsSynced}/${metrics.recordsAttempted} synced'
                                '${metrics.recordsFailed > 0 ? ' • ${metrics.recordsFailed} failed' : ''}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Payload: ${metrics.jsonPayloadBytes} B • Duration: ${metrics.syncDurationMs} ms • Rate: ${metrics.payloadTransferRateKbps.toStringAsFixed(1)} KB/s',
                                style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryIndigo,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isSyncing ? null : _triggerManualSync,
                          icon: _isSyncing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.cloud_sync_rounded, size: 20),
                          label: Text(
                            _isSyncing ? 'Syncing...' : 'Sync Progress Now',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton.icon(
                          onPressed: _showDiagnosticsBottomSheet,
                          icon: const Icon(Icons.receipt_long_rounded, size: 16),
                          label: const Text(
                            'View Sync Diagnostics',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // Offline QR Synchronization Card (Method B / C)
            const Text(
              'Offline QR Sync',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.qr_code_2_rounded,
                          color: AppColors.primaryIndigo, size: 22),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Share your learning progress with your teacher via QR code without internet.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: (student != null && student.hasApprovedClassroom)
                          ? () => context.push('/offline-qr-sync/generate')
                          : null,
                      icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                      label: const Text('Generate Progress QR', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => context.push('/offline-qr-sync'),
                      icon: const Icon(Icons.history_rounded, size: 16),
                      label: const Text(
                        'Open Offline QR Sync & History',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // About & Credits Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ShikshaEdge • TEAMAPEX',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primaryText),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'wHACKiest 2026 • Track 4: UnlockED\nLow-Bandwidth Adaptive Learning for Rural Schools.\nOffline Bayesian Knowledge Tracing Engine powered by Google Antigravity.',
                    style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.secondaryText),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageSelector(Student? student) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Preferred Language',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('English'),
              onTap: () async {
                await ref.read(localeProvider.notifier).setLocale('en');
                if (student != null) {
                  await ref.read(studentRepositoryProvider).updateStudent(
                    student.copyWith(preferredLanguage: 'en'),
                  );
                  ref.read(activeStudentProvider.notifier).refresh();
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('ಕನ್ನಡ (Kannada)'),
              onTap: () async {
                await ref.read(localeProvider.notifier).setLocale('kn');
                if (student != null) {
                  await ref.read(studentRepositoryProvider).updateStudent(
                    student.copyWith(preferredLanguage: 'kn'),
                  );
                  ref.read(activeStudentProvider.notifier).refresh();
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('हिन्दी (Hindi)'),
              onTap: () async {
                await ref.read(localeProvider.notifier).setLocale('hi');
                if (student != null) {
                  await ref.read(studentRepositoryProvider).updateStudent(
                    student.copyWith(preferredLanguage: 'hi'),
                  );
                  ref.read(activeStudentProvider.notifier).refresh();
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  String _getAvatarEmoji(String id) {
    switch (id) {
      case 'avatar_owl': return '🦉';
      case 'avatar_lion': return '🦁';
      case 'avatar_elephant': return '🐘';
      case 'avatar_fox': return '🦊';
      case 'avatar_rocket': return '🚀';
      case 'avatar_star': return '🌟';
      default: return '🎓';
    }
  }
}
