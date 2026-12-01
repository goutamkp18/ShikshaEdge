import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shiksha_edge/core/constants/app_constants.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/features/teacher/students/student_detail_screen.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';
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
    final students = await repo.getStudents(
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

  Future<void> _openStudentForm({StudentProfile? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.fullName ?? '');
    int selectedGrade = existing?.grade ?? 5;
    String? selectedClassroomId = existing?.classroomId ??
        (_classrooms.isNotEmpty ? _classrooms.first.id : null);
    final formKey = GlobalKey<FormState>();
    final schoolId = ref.read(authControllerProvider).profile?.schoolId;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null ? 'Add Student' : 'Edit Student',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Student Full Name *',
                    ),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Enter at least 2 characters.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: selectedGrade,
                    decoration: const InputDecoration(labelText: 'Grade (3–8) *'),
                    items: AppConstants.supportedGrades
                        .map((g) => DropdownMenuItem(
                              value: g,
                              child: Text('Grade $g'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setSheetState(() => selectedGrade = v);
                      }
                    },
                  ),
                  if (_classrooms.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      initialValue: selectedClassroomId,
                      decoration: const InputDecoration(
                        labelText: 'Assign to Classroom',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Unassigned'),
                        ),
                        ..._classrooms.map(
                          (c) => DropdownMenuItem<String?>(
                            value: c.id,
                            child: Text('${c.name} (Grade ${c.grade})'),
                          ),
                        ),
                      ],
                      onChanged: (v) =>
                          setSheetState(() => selectedClassroomId = v),
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      await ref
                          .read(teacherRepositoryProvider)
                          .createOrUpdateStudentOfflineFirst(
                            teacherId: widget.teacherId,
                            existingId: existing?.id,
                            fullName: nameCtrl.text,
                            grade: selectedGrade,
                            schoolId: schoolId,
                            classroomId: selectedClassroomId,
                          );
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    },
                    child: Text(existing == null ? 'Save Student' : 'Update'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    nameCtrl.dispose();
    if (saved == true) await _load();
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openStudentForm(),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add Student'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(teacherRepositoryProvider).syncNow(widget.teacherId);
          await _load();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Search students by name or ID...',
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
                title: 'No Students Available',
                subtitle:
                    'Add students locally, scan a student progress QR code, or sync with Supabase.',
                actionLabel: 'Add Student',
                onAction: () => _openStudentForm(),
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
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (s.overallMastery != null)
                                Text(
                                  'BKT Mastery: ${(s.overallMastery! * 100).round()}%  ',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.primaryBlue,
                                  ),
                                ),
                              if (s.syncStatus.isPending)
                                StatusBadge.fromSyncStatus(s.syncStatus),
                            ],
                          ),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed: () => _openStudentForm(existing: s),
                      ),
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
