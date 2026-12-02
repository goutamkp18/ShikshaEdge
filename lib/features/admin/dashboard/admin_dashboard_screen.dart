import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/teacher_profile.dart';
import 'package:shiksha_edge/repositories/admin_repository.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';
import 'package:shiksha_edge/shared/widgets/connectivity_banner.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';
import 'package:shiksha_edge/shared/widgets/stat_card.dart';
import 'package:shiksha_edge/shared/widgets/status_badge.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  int _tabIndex = 0;
  bool _loading = true;
  List<TeacherProfile> _teachers = const [];
  String _searchQuery = '';
  ApprovalStatus? _filterStatus;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    setState(() => _loading = true);
    final repo = ref.read(adminRepositoryProvider);
    final cached = await repo.getCachedTeachers();
    if (mounted) {
      setState(() {
        _teachers = cached;
        _loading = false;
      });
    }

    if (forceRefresh || ref.read(connectivityProvider).isOnline) {
      try {
        final remote = await repo.refreshTeachersFromServer();
        if (mounted) {
          setState(() => _teachers = remote);
        }
      } catch (e) {
        if (mounted && forceRefresh) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
          );
        }
      }
    }
  }

  Future<void> _approveTeacher(TeacherProfile teacher) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approve Teacher Registration'),
        content: Text(
          'Approve ${teacher.fullName} (${teacher.schoolName})?\n\nThis will enable their Teacher Portal access and trigger an approval welcome email to ${teacher.email}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Approve & Send Email'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final result =
          await ref.read(adminRepositoryProvider).approveTeacher(teacher.id);
      await _loadData(forceRefresh: true);
      if (!mounted) return;

      final emailNote = switch (result.emailStatus) {
        'sent' => 'Approval email sent to ${teacher.email}.',
        'already_sent' => 'Approval email was already sent earlier.',
        _ => 'Approved, but email failed: ${result.emailError ?? 'Unknown error'}. You can retry from details.',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${teacher.fullName} approved. $emailNote')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _rejectTeacher(TeacherProfile teacher) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Teacher Registration'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reject ${teacher.fullName} from ${teacher.schoolName}?'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                hintText: 'e.g. School details could not be verified',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();

    if (confirmed != true) return;

    try {
      await ref
          .read(adminRepositoryProvider)
          .rejectTeacher(teacherId: teacher.id, reason: reason);
      await _loadData(forceRefresh: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${teacher.fullName} marked as rejected (no email sent).'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _deleteTeacher(TeacherProfile teacher) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Teacher'),
        content: Text(
          'Permanently delete ${teacher.fullName} (${teacher.email})?\n\nThis removes their profile, auth account, and owned classrooms so the email can be re-registered if needed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(adminRepositoryProvider).deleteTeacher(teacher.id);
      await _loadData(forceRefresh: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${teacher.fullName} deleted.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  void _showTeacherDetails(TeacherProfile teacher) {
    final isOnline = ref.read(connectivityProvider).isOnline;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    teacher.fullName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                StatusBadge.fromApprovalStatus(teacher.approvalStatus),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              teacher.email,
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const Divider(height: 28),
            _DetailRow('School Name', teacher.schoolName),
            if (teacher.schoolLocation != null &&
                teacher.schoolLocation!.isNotEmpty)
              _DetailRow('School Address', teacher.schoolLocation!),
            if (teacher.district != null && teacher.district!.isNotEmpty)
              _DetailRow('District', teacher.district!),
            if (teacher.state != null && teacher.state!.isNotEmpty)
              _DetailRow('State', teacher.state!),
            if (teacher.schoolType != null && teacher.schoolType!.isNotEmpty)
              _DetailRow('School Type', teacher.schoolType!),
            if (teacher.contactNumber != null &&
                teacher.contactNumber!.isNotEmpty)
              _DetailRow('Phone Number', teacher.contactNumber!),
            if (teacher.gradesTaught.isNotEmpty)
              _DetailRow(
                'Grades Taught',
                teacher.gradesTaught.map((g) => 'Grade $g').join(', '),
              ),
            _DetailRow(
              'Registered On',
              DateFormat('dd MMM yyyy, hh:mm a')
                  .format(teacher.createdAt.toLocal()),
            ),
            if (teacher.rejectionReason != null &&
                teacher.rejectionReason!.isNotEmpty)
              _DetailRow('Rejection Reason', teacher.rejectionReason!),
            const SizedBox(height: 20),
            if (!isOnline)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Offline mode: viewing cached teacher request. Connect to the internet to approve or reject.',
                  style: TextStyle(
                    color: AppTheme.warningAmber,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (teacher.isPending || teacher.isRejected) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: isOnline
                    ? () {
                        Navigator.pop(ctx);
                        _approveTeacher(teacher);
                      }
                    : null,
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text('Approve & Send Email'),
              ),
            ],
            if (teacher.isPending) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: isOnline
                    ? () {
                        Navigator.pop(ctx);
                        _rejectTeacher(teacher);
                      }
                    : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.errorRed,
                  side: const BorderSide(color: AppTheme.errorRed),
                ),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Reject Request'),
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: isOnline
                  ? () {
                      Navigator.pop(ctx);
                      _deleteTeacher(teacher);
                    }
                  : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.errorRed,
                side: const BorderSide(color: AppTheme.errorRed),
              ),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Delete Teacher'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final pending = _teachers.where((t) => t.isPending).toList();
    final approved = _teachers.where((t) => t.isApprovedTeacher).toList();
    final rejected = _teachers.where((t) => t.isRejected).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Portal'),
        actions: [
          IconButton(
            tooltip: 'Refresh from Server',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _loadData(forceRefresh: true),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadData(forceRefresh: true),
        child: _tabIndex == 0
            ? _buildOverviewTab(
                authState.isOfflineSession,
                pending: pending,
                approved: approved,
                rejected: rejected,
              )
            : _buildTeachersTab(
                authState.isOfflineSession,
                fixedStatus: switch (_tabIndex) {
                  1 => ApprovalStatus.pending,
                  2 => ApprovalStatus.approved,
                  _ => null,
                },
              ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pending.isNotEmpty,
              label: Text('${pending.length}'),
              child: const Icon(Icons.pending_actions_outlined),
            ),
            label: 'Pending',
          ),
          const NavigationDestination(
            icon: Icon(Icons.verified_user_outlined),
            selectedIcon: Icon(Icons.verified_user_rounded),
            label: 'Approved',
          ),
          const NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'All Teachers',
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(
    bool isOfflineSession, {
    required List<TeacherProfile> pending,
    required List<TeacherProfile> approved,
    required List<TeacherProfile> rejected,
  }) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ConnectivityBanner(
          isOfflineSession: isOfflineSession,
          onSyncTap: () => _loadData(forceRefresh: true),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.28,
          children: [
            StatCard(
              label: 'Total Teachers',
              value: '${_teachers.length}',
              icon: Icons.groups_rounded,
              onTap: () => setState(() => _tabIndex = 3),
            ),
            StatCard(
              label: 'Pending Requests',
              value: '${pending.length}',
              icon: Icons.hourglass_top_rounded,
              accentColor: AppTheme.warningAmber,
              onTap: () => setState(() => _tabIndex = 1),
            ),
            StatCard(
              label: 'Approved Teachers',
              value: '${approved.length}',
              icon: Icons.verified_rounded,
              accentColor: AppTheme.successGreen,
              onTap: () => setState(() => _tabIndex = 2),
            ),
            StatCard(
              label: 'Rejected / Suspended',
              value: '${rejected.length}',
              icon: Icons.block_rounded,
              accentColor: AppTheme.errorRed,
              onTap: () => setState(() {
                _filterStatus = ApprovalStatus.rejected;
                _tabIndex = 3;
              }),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text(
          'Recent Pending Requests',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (pending.isEmpty)
          const EmptyStateCard(
            icon: Icons.check_circle_outline_rounded,
            title: 'No Pending Requests',
            subtitle: 'All teacher registration requests have been reviewed.',
          )
        else
          ...pending.take(5).map(_buildTeacherCard),
      ],
    );
  }

  Widget _buildTeachersTab(
    bool isOfflineSession, {
    ApprovalStatus? fixedStatus,
  }) {
    final activeStatus = fixedStatus ?? _filterStatus;
    final query = _searchQuery.trim().toLowerCase();

    final filtered = _teachers.where((t) {
      if (activeStatus != null) {
        if (activeStatus == ApprovalStatus.rejected) {
          if (!t.isRejected) return false;
        } else if (t.approvalStatus != activeStatus) {
          return false;
        }
      }
      if (query.isNotEmpty) {
        final haystack =
            '${t.fullName} ${t.email} ${t.schoolName} ${t.district ?? ''} ${t.state ?? ''}'
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ConnectivityBanner(
          isOfflineSession: isOfflineSession,
          onSyncTap: () => _loadData(forceRefresh: true),
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: const InputDecoration(
            hintText: 'Search by teacher, email, school, district...',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        if (fixedStatus == null) ...[
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _filterStatus == null,
                  onSelected: (_) => setState(() => _filterStatus = null),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Pending'),
                  selected: _filterStatus == ApprovalStatus.pending,
                  onSelected: (_) =>
                      setState(() => _filterStatus = ApprovalStatus.pending),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Approved'),
                  selected: _filterStatus == ApprovalStatus.approved,
                  onSelected: (_) =>
                      setState(() => _filterStatus = ApprovalStatus.approved),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Rejected'),
                  selected: _filterStatus == ApprovalStatus.rejected,
                  onSelected: (_) =>
                      setState(() => _filterStatus = ApprovalStatus.rejected),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyStateCard(
            icon: Icons.person_search_rounded,
            title: 'No Matching Teachers',
            subtitle: 'Try adjusting your search query or status filter.',
          )
        else
          ...filtered.map(_buildTeacherCard),
      ],
    );
  }

  Widget _buildTeacherCard(TeacherProfile teacher) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          onTap: () => _showTeacherDetails(teacher),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  teacher.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              StatusBadge.fromApprovalStatus(teacher.approvalStatus),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(teacher.email, style: const TextStyle(fontSize: 12.5)),
              const SizedBox(height: 2),
              Text(
                '${teacher.schoolName}${teacher.district != null ? ' • ${teacher.district}' : ''}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Delete Teacher',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppTheme.errorRed,
                ),
                onPressed: () => _deleteTeacher(teacher),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
