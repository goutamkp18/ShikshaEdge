import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/features/teacher/classrooms/classrooms_tab.dart';
import 'package:shiksha_edge/features/teacher/dashboard/teacher_dashboard_tab.dart';
import 'package:shiksha_edge/features/teacher/profile/teacher_profile_tab.dart';
import 'package:shiksha_edge/features/teacher/qr_transfer/qr_transfers_tab.dart';
import 'package:shiksha_edge/features/teacher/students/students_tab.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';

class TeacherShellScreen extends ConsumerStatefulWidget {
  const TeacherShellScreen({super.key});

  @override
  ConsumerState<TeacherShellScreen> createState() => _TeacherShellScreenState();
}

class _TeacherShellScreenState extends ConsumerState<TeacherShellScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(authControllerProvider).profile;
    final conn = ref.watch(connectivityProvider);

    if (profile == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final titles = [
      'ShikshaEdge',
      'Classrooms',
      'Students & BKT',
      'QR Transfer',
      'Profile & Sync',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: [
          if (conn.pendingCount > 0)
            IconButton(
              tooltip: 'Pending Sync & Conflicts',
              icon: Badge(
                label: Text('${conn.pendingCount}'),
                child: const Icon(Icons.sync_rounded),
              ),
              onPressed: () => context.push('/sync-center'),
            )
          else
            IconButton(
              tooltip: 'Sync Now',
              icon: const Icon(Icons.sync_rounded),
              onPressed: () async {
                final result = await ref
                    .read(teacherRepositoryProvider)
                    .syncNow(profile.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        result.errorMessage ??
                            'Synced ${result.syncedCount} item(s).',
                      ),
                    ),
                  );
                }
              },
            ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          TeacherDashboardTab(
            teacherId: profile.id,
            onNavigateTab: (i) => setState(() => _index = i),
          ),
          ClassroomsTab(teacherId: profile.id),
          StudentsTab(teacherId: profile.id),
          QrTransfersTab(teacherId: profile.id),
          TeacherProfileTab(profile: profile),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.class_outlined),
            selectedIcon: Icon(Icons.class_rounded),
            label: 'Classes',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'Students',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_outlined),
            selectedIcon: Icon(Icons.qr_code_scanner_rounded),
            label: 'QR Scan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
