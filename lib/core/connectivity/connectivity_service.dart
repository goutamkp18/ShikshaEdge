import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shiksha_edge/core/config/app_config.dart';
import 'package:shiksha_edge/core/constants/app_constants.dart';

enum SyncIndicatorStatus {
  online('Online'),
  offline('Offline'),
  synchronizing('Synchronizing'),
  syncFailed('Sync Failed'),
  changesPending('Changes Pending');

  const SyncIndicatorStatus(this.label);
  final String label;
}

class ConnectivityState {
  const ConnectivityState({
    required this.hasTransport,
    required this.isOnline,
    required this.isSyncing,
    required this.pendingCount,
    this.lastSyncAt,
    this.lastError,
  });

  final bool hasTransport;
  final bool isOnline;
  final bool isSyncing;
  final int pendingCount;
  final DateTime? lastSyncAt;
  final String? lastError;

  SyncIndicatorStatus get indicatorStatus {
    if (isSyncing) return SyncIndicatorStatus.synchronizing;
    if (!isOnline) return SyncIndicatorStatus.offline;
    if (lastError != null && lastError!.isNotEmpty) {
      return SyncIndicatorStatus.syncFailed;
    }
    if (pendingCount > 0) return SyncIndicatorStatus.changesPending;
    return SyncIndicatorStatus.online;
  }

  ConnectivityState copyWith({
    bool? hasTransport,
    bool? isOnline,
    bool? isSyncing,
    int? pendingCount,
    DateTime? lastSyncAt,
    String? lastError,
    bool clearError = false,
  }) {
    return ConnectivityState(
      hasTransport: hasTransport ?? this.hasTransport,
      isOnline: isOnline ?? this.isOnline,
      isSyncing: isSyncing ?? this.isSyncing,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

class ConnectivityNotifier extends StateNotifier<ConnectivityState> {
  ConnectivityNotifier({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity(),
        super(
          const ConnectivityState(
            hasTransport: false,
            isOnline: false,
            isSyncing: false,
            pendingCount: 0,
          ),
        ) {
    _init();
  }

  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _sub;
  VoidCallback? onBecameOnline;

  bool get isCurrentlyOnline => state.isOnline;

  Future<void> _init() async {
    final results = await _connectivity.checkConnectivity();
    await _evaluateTransport(results);
    _sub = _connectivity.onConnectivityChanged.listen(_evaluateTransport);
  }

  Future<void> _evaluateTransport(List<ConnectivityResult> results) async {
    final hasTransport =
        results.any((r) => r != ConnectivityResult.none);
    if (!hasTransport) {
      state = state.copyWith(hasTransport: false, isOnline: false);
      return;
    }

    final wasOnline = state.isOnline;
    final reachable = await probeSupabaseReachability();
    state = state.copyWith(hasTransport: true, isOnline: reachable);
    if (!wasOnline && reachable) {
      onBecameOnline?.call();
    }
  }

  /// Verifies real internet/Supabase reachability rather than trusting Wi-Fi/mobile alone.
  Future<bool> probeSupabaseReachability() async {
    try {
      final uri = Uri.parse('${AppConfig.supabaseUrl}/auth/v1/health');
      final response = await http
          .get(
            uri,
            headers: {'apikey': AppConfig.supabaseAnonKey},
          )
          .timeout(AppConstants.networkProbeTimeout);
      if (response.statusCode < 500) return true;
    } catch (_) {}

    try {
      final fallback = await http
          .head(Uri.parse('${AppConfig.supabaseUrl}/rest/v1/'))
          .timeout(AppConstants.networkProbeTimeout);
      return fallback.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  Future<bool> refreshStatus() async {
    final results = await _connectivity.checkConnectivity();
    await _evaluateTransport(results);
    return state.isOnline;
  }

  void setSyncing(bool syncing) {
    state = state.copyWith(isSyncing: syncing);
  }

  void setPendingCount(int count) {
    state = state.copyWith(pendingCount: count);
  }

  void recordSyncSuccess(DateTime timestamp, int pendingCount) {
    state = state.copyWith(
      isSyncing: false,
      lastSyncAt: timestamp,
      pendingCount: pendingCount,
      clearError: true,
    );
  }

  void recordSyncFailure(String error, int pendingCount) {
    state = state.copyWith(
      isSyncing: false,
      lastError: error,
      pendingCount: pendingCount,
    );
  }

  void markOfflineFromNetworkError() {
    state = state.copyWith(isOnline: false, isSyncing: false);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

typedef VoidCallback = void Function();

final connectivityProvider =
    StateNotifierProvider<ConnectivityNotifier, ConnectivityState>((ref) {
  return ConnectivityNotifier();
});
