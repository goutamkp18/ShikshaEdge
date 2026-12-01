import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/models/sync_operation.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';
import 'package:shiksha_edge/repositories/teacher_repository.dart';
import 'package:shiksha_edge/shared/widgets/connectivity_banner.dart';
import 'package:shiksha_edge/shared/widgets/empty_state_card.dart';

class SyncCenterScreen extends ConsumerStatefulWidget {
  const SyncCenterScreen({super.key});

  @override
  ConsumerState<SyncCenterScreen> createState() => _SyncCenterScreenState();
}

class _SyncCenterScreenState extends ConsumerState<SyncCenterScreen> {
  List<SyncOperation> _ops = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = ref.read(authControllerProvider).profile?.id;
    if (userId == null) return;
    final list = await ref.read(teacherRepositoryProvider).getSyncQueue(userId);
    if (mounted) {
      setState(() {
        _ops = list;
        _loading = false;
      });
    }
  }

  Future<void> _syncNow() async {
    final userId = ref.read(authControllerProvider).profile?.id;
    if (userId == null) return;
    final res =
        await ref.read(teacherRepositoryProvider).retryFailedOperations(userId);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.errorMessage ??
              'Synced ${res.syncedCount}, Failed ${res.failedCount}, Conflicts ${res.conflictCount}.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Synchronization Center')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ConnectivityBanner(
            isOfflineSession: authState.isOfflineSession,
            onSyncTap: _syncNow,
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_ops.isEmpty)
            const EmptyStateCard(
              icon: Icons.cloud_done_rounded,
              title: 'All Changes Synchronized',
              subtitle:
                  'There are no pending offline mutations or conflicts in the local queue.',
            )
          else
            ..._ops.map(
              (op) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${op.entityType.value.toUpperCase()} • ${op.operationType.value.toUpperCase()}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Chip(
                              label: Text(
                                op.status.value.toUpperCase(),
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Record ID: ${op.recordId}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        Text(
                          'Updated: ${DateFormat('dd MMM, hh:mm a').format(op.updatedAt.toLocal())} • Retries: ${op.retryCount}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        if (op.errorDetails != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            op.errorDetails!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.errorRed,
                            ),
                          ),
                        ],
                        if (op.status == QueueItemStatus.failed) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    await ref
                                        .read(teacherRepositoryProvider)
                                        .discardFailedOperation(op);
                                    await _load();
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.errorRed,
                                  ),
                                  child: const Text('Discard'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  onPressed: _syncNow,
                                  child: const Text('Retry'),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (op.status == QueueItemStatus.conflict) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    await ref
                                        .read(teacherRepositoryProvider)
                                        .resolveConflictAcceptServer(op);
                                    await _load();
                                  },
                                  child: const Text('Accept Server'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  onPressed: () async {
                                    await ref
                                        .read(teacherRepositoryProvider)
                                        .resolveConflictKeepLocal(op);
                                    await _syncNow();
                                  },
                                  child: const Text('Keep Local'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
