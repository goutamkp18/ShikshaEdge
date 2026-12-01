import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/features/teacher/students/student_detail_screen.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';
import 'package:shiksha_edge/shared/widgets/status_badge.dart';

class StudentsTab extends ConsumerStatefulWidget {
  const StudentsTab({super.key, required this.teacherId});

  final String teacherId;

  @override
  ConsumerState<StudentsTab> createState() => _StudentsTabState();
}

class _StudentsTabState extends ConsumerState<StudentsTab> {
  List<StudentProfile> _students = const [];
  List<Classroom> _classrooms = const [];
  bool _loading = true;
  String _search = '';
  String? _classroomFilter;
  BktCategory? _bktFilter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = ref.read(teacherRepositoryProvider);
    final classrooms = await repo.getClassrooms(widget.teacherId);
    final students = await repo.getApprovedStudents(
      widget.teacherId,
      classroomId: _classroomFilter,
    );
    if (mounted) {
      setState(() {
        _classrooms = classrooms;
        _students = students;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.trim().toLowerCase();
    final filtered = _students.where((s) {
      if (_bktFilter != null && s.bktCategory != _bktFilter) return false;
      if (query.isNotEmpty) {
        final hay =
            '${s.fullName} ${s.studentCode ?? ''} ${s.classroomName ?? ''}'
                .toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(teacherRepositoryProvider).syncNow(widget.teacherId);
          await _load();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Search approved students by name or ID...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 10),
            if (_classrooms.isNotEmpty)
              DropdownButtonFormField<String?>(
                initialValue: _classroomFilter,
                decoration: const InputDecoration(
                  labelText: 'Filter by Classroom',
                  prefixIcon: Icon(Icons.class_outlined),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('All Classrooms'),
                  ),
                  ..._classrooms.map(
                    (c) => DropdownMenuItem<String?>(
                      value: c.id,
                      child: Text('${c.name} (Grade ${c.grade})'),
                    ),
                  ),
                ],
                onChanged: (v) {
                  setState(() => _classroomFilter = v);
                  _load();
                },
              ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: _bktFilter == null,
                    onSelected: (_) => setState(() => _bktFilter = null),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Remediation'),
                    selected: _bktFilter == BktCategory.remediation,
                    onSelected: (_) =>
                        setState(() => _bktFilter = BktCategory.remediation),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('On Track'),
                    selected: _bktFilter == BktCategory.onTrack,
                    onSelected: (_) =>
                        setState(() => _bktFilter = BktCategory.onTrack),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Peer Mentors'),
                    selected: _bktFilter == BktCategory.peerMentor,
                    onSelected: (_) =>
                        setState(() => _bktFilter = BktCategory.peerMentor),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (filtered.isEmpty)
              EmptyStateCard(
                icon: Icons.school_outlined,
                title: 'No Approved Students Yet',
                subtitle:
                    'Students appear here only after they request to join your classroom in the Student app and you approve their request.',
                actionLabel: 'Sync Now',
                onAction: () async {
                  await ref
                      .read(teacherRepositoryProvider)
                      .syncNow(widget.teacherId);
                  await _load();
                },
              )
            else
              ...filtered.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      onTap: () => Navigator.of(context)
                          .push(
                            MaterialPageRoute<void>(
                              builder: (_) => StudentDetailScreen(
                                student: s,
                                teacherId: widget.teacherId,
                              ),
                            ),
                          )
                          .then((_) => _load()),
                      leading: CircleAvatar(
                        backgroundColor:
                            AppTheme.primaryBlue.withValues(alpha: 0.1),
                        child: Text(
                          s.fullName.isNotEmpty
                              ? s.fullName[0].toUpperCase()
                              : 'S',
                          style: const TextStyle(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.fullName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          StatusBadge.fromBktCategory(s.bktCategory),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            'Grade ${s.grade ?? '--'}${s.studentCode != null ? ' • ${s.studentCode}' : ''}${s.classroomName != null ? ' • ${s.classroomName}' : ''}',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          if (s.overallMastery != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'BKT Mastery: ${(s.overallMastery! * 100).round()}%',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                          ],
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
