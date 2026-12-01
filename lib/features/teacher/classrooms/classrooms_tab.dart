import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shiksha_edge/core/constants/app_constants.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';
import 'package:shiksha_edge/shared/widgets/status_badge.dart';

class ClassroomsTab extends ConsumerStatefulWidget {
  const ClassroomsTab({super.key, required this.teacherId});

  final String teacherId;

  @override
  ConsumerState<ClassroomsTab> createState() => _ClassroomsTabState();
}

class _ClassroomsTabState extends ConsumerState<ClassroomsTab> {
  List<Classroom> _classrooms = const [];
  bool _loading = true;
  String _search = '';
  int? _gradeFilter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items =
        await ref.read(teacherRepositoryProvider).getClassrooms(widget.teacherId);
    if (mounted) {
      setState(() {
        _classrooms = items;
        _loading = false;
      });
    }
  }

  Future<void> _openClassroomForm({Classroom? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final sectionCtrl = TextEditingController(text: existing?.section ?? '');
    final yearCtrl =
        TextEditingController(text: existing?.academicYear ?? '2026-27');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    int selectedGrade = existing?.grade ?? 5;
    final formKey = GlobalKey<FormState>();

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
                    existing == null ? 'Create Classroom' : 'Edit Classroom',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Classroom Name *',
                      hintText: 'e.g. Mathematics 5A',
                    ),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Enter at least 2 characters.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: selectedGrade,
                          decoration:
                              const InputDecoration(labelText: 'Grade (3–8) *'),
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
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: sectionCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Section',
                            hintText: 'A',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: yearCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Academic Year *',
                    ),
                    validator: (v) => (v == null || v.trim().length < 4)
                        ? 'Academic year required.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Description (optional)',
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      final repo = ref.read(teacherRepositoryProvider);
                      if (existing == null) {
                        await repo.createClassroomOfflineFirst(
                          teacherId: widget.teacherId,
                          name: nameCtrl.text,
                          grade: selectedGrade,
                          section: sectionCtrl.text,
                          academicYear: yearCtrl.text,
                          description: descCtrl.text,
                        );
                      } else {
                        await repo.updateClassroomOfflineFirst(
                          existing: existing,
                          name: nameCtrl.text,
                          grade: selectedGrade,
                          section: sectionCtrl.text,
                          academicYear: yearCtrl.text,
                          description: descCtrl.text,
                        );
                      }
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    },
                    child: Text(
                      existing == null ? 'Save Classroom' : 'Update Classroom',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    nameCtrl.dispose();
    sectionCtrl.dispose();
    yearCtrl.dispose();
    descCtrl.dispose();

    if (saved == true) {
      await _load();
    }
  }

  Future<void> _confirmDelete(Classroom classroom) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Classroom'),
        content: Text(
          'Delete "${classroom.name}" (Grade ${classroom.grade})?\n\nIf offline, it will be marked for pending deletion and removed from Supabase when synced.',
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
    if (ok == true) {
      await ref
          .read(teacherRepositoryProvider)
          .deleteClassroomOfflineFirst(classroom);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.trim().toLowerCase();
    final filtered = _classrooms.where((c) {
      if (_gradeFilter != null && c.grade != _gradeFilter) return false;
      if (query.isNotEmpty) {
        final text = '${c.name} ${c.classroomCode} ${c.section ?? ''}'.toLowerCase();
        if (!text.contains(query)) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openClassroomForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Class'),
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
                hintText: 'Search classrooms or join codes...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All Grades'),
                    selected: _gradeFilter == null,
                    onSelected: (_) => setState(() => _gradeFilter = null),
                  ),
                  ...AppConstants.supportedGrades.map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: FilterChip(
                        label: Text('Grade $g'),
                        selected: _gradeFilter == g,
                        onSelected: (_) => setState(() => _gradeFilter = g),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (filtered.isEmpty)
              EmptyStateCard(
                icon: Icons.class_outlined,
                title: 'No Classrooms Found',
                subtitle:
                    'Tap "New Class" to create a Grade 3–8 classroom. Works seamlessly offline and syncs automatically.',
                actionLabel: 'Create Classroom',
                onAction: () => _openClassroomForm(),
              )
            else
              ...filtered.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  c.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              StatusBadge.fromSyncStatus(c.syncStatus),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Grade ${c.grade}${c.section != null ? ' • Section ${c.section}' : ''} • ${c.academicYear}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Join Code: ${c.classroomCode} • ${c.studentCount} student(s)',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () =>
                                    _openClassroomForm(existing: c),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit'),
                              ),
                              const SizedBox(width: 6),
                              TextButton.icon(
                                onPressed: () => _confirmDelete(c),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppTheme.errorRed,
                                ),
                                icon:
                                    const Icon(Icons.delete_outline, size: 18),
                                label: const Text('Delete'),
                              ),
                            ],
                          ),
                        ],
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
