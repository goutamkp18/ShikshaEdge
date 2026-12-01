import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../core/platform/platform_io.dart';

enum NetworkReachability {
  checking,
  online,
  internetOnlySupabaseUnreachable,
  offline,
}

class ConnectivitySnapshot {
  final NetworkReachability reachability;
  final String transport; // 'wifi', 'mobile', 'ethernet', 'vpn', 'none', 'unknown'
  final DateTime updatedAt;

  const ConnectivitySnapshot({
    required this.reachability,
    required this.transport,
    required this.updatedAt,
  });

  bool get isOnline => reachability == NetworkReachability.online;
  bool get hasInternet =>
      reachability == NetworkReachability.online ||
      reachability == NetworkReachability.internetOnlySupabaseUnreachable;
}

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  final http.Client _httpClient;
  StreamSubscription<List<ConnectivityResult>>? _transportSub;
  int _checkGeneration = 0;

  final ValueNotifier<ConnectivitySnapshot> statusNotifier = ValueNotifier(
    ConnectivitySnapshot(
      reachability: NetworkReachability.checking,
      transport: 'unknown',
      updatedAt: DateTime.now(),
    ),
  );

  ConnectivityService({http.Client? httpClient, bool startListening = true})
      : _httpClient = httpClient ?? http.Client() {
    if (startListening) {
      _initTransportListener();
    }
  }

  void _initTransportListener() {
    _transportSub = _connectivity.onConnectivityChanged.listen((results) {
      final transport = _describeTransport(results);
      debugPrint('[Connectivity] Transport changed: $transport ($results)');
      if (results.isEmpty || results.every((r) => r == ConnectivityResult.none)) {
        _checkGeneration++;
        statusNotifier.value = ConnectivitySnapshot(
          reachability: NetworkReachability.offline,
          transport: 'none',
          updatedAt: DateTime.now(),
        );
      } else {
        refreshStatus();
      }
    });
    // Trigger initial non-blocking check
    unawaited(refreshStatus());
  }

  String _describeTransport(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.wifi)) return 'wifi';
    if (results.contains(ConnectivityResult.mobile)) return 'mobile';
    if (results.contains(ConnectivityResult.ethernet)) return 'ethernet';
    if (results.contains(ConnectivityResult.vpn)) return 'vpn';
    if (results.isEmpty || results.every((r) => r == ConnectivityResult.none)) {
      return 'none';
    }
    return 'unknown';
  }

  Stream<bool> get isOnlineStream {
    return _connectivity.onConnectivityChanged.asyncMap((results) async {
      if (results.isEmpty || results.every((r) => r == ConnectivityResult.none)) {
        return false;
      }
      return checkIsOnline();
    });
  }

  Future<bool> _checkHttpsEndpoint(
    String url, {
    Map<String, String>? headers,
  }) async {
    try {
      final resp = await _httpClient
          .get(Uri.parse(url), headers: headers)
          .timeout(const Duration(seconds: 4));
      final ok = resp.statusCode >= 200 && resp.statusCode < 500;
      debugPrint('[Connectivity] HTTPS probe $url -> ${resp.statusCode} (ok=$ok)');
      return ok;
    } catch (e) {
      debugPrint('[Connectivity] HTTPS probe failed for $url: $e');
      return false;
    }
  }

  Future<bool> _hasDnsFallback(String host) => dnsLookupFallback(host);

  /// Refreshes [statusNotifier] using interface detection + HTTPS verification,
  /// preventing stale async checks from overwriting newer transitions.
  Future<ConnectivitySnapshot> refreshStatus() async {
    final gen = ++_checkGeneration;
    String transport = 'unknown';

    try {
      final results = await _connectivity.checkConnectivity();
      transport = _describeTransport(results);
      if (results.isEmpty || results.every((r) => r == ConnectivityResult.none)) {
        if (gen == _checkGeneration) {
          final snap = ConnectivitySnapshot(
            reachability: NetworkReachability.offline,
            transport: 'none',
            updatedAt: DateTime.now(),
          );
          statusNotifier.value = snap;
          return snap;
        }
        return statusNotifier.value;
      }
    } catch (e) {
      debugPrint('[Connectivity] checkConnectivity unavailable: $e');
    }

    if (gen == _checkGeneration &&
        statusNotifier.value.reachability == NetworkReachability.offline) {
      statusNotifier.value = ConnectivitySnapshot(
        reachability: NetworkReachability.checking,
        transport: transport,
        updatedAt: DateTime.now(),
      );
    }

    String supabaseUrl = AppConfig.defaultSupabaseUrl;
    String anonKey = AppConfig.defaultSupabaseAnonKey;
    try {
      supabaseUrl = (await AppConfig.getSavedSupabaseUrl()) ?? AppConfig.defaultSupabaseUrl;
      anonKey = (await AppConfig.getSavedSupabaseAnonKey()) ?? AppConfig.defaultSupabaseAnonKey;
    } catch (_) {}

    final supabaseOk = await _checkHttpsEndpoint(
      '$supabaseUrl/auth/v1/settings',
      headers: {'apikey': anonKey},
    );

    if (gen != _checkGeneration) return statusNotifier.value;

    if (supabaseOk) {
      final snap = ConnectivitySnapshot(
        reachability: NetworkReachability.online,
        transport: transport,
        updatedAt: DateTime.now(),
      );
      statusNotifier.value = snap;
      return snap;
    }

    final generalInternetOk = kIsWeb
        ? transport != 'none'
        : (await _checkHttpsEndpoint('https://clients3.google.com/generate_204') ||
            await _hasDnsFallback('dns.google'));

    if (gen != _checkGeneration) return statusNotifier.value;

    final snap = ConnectivitySnapshot(
      reachability: generalInternetOk
          ? NetworkReachability.internetOnlySupabaseUnreachable
          : NetworkReachability.offline,
      transport: transport,
      updatedAt: DateTime.now(),
    );
    statusNotifier.value = snap;
    return snap;
  }

  /// Checks real internet reachability (HTTPS + interface check).
  Future<bool> checkIsOnline() async {
    final snap = await refreshStatus();
    return snap.hasInternet;
  }

  /// Distinguishes general internet connectivity from Supabase backend availability.
  Future<NetworkReachability> checkReachability() async {
    final snap = await refreshStatus();
    return snap.reachability;
  }

  void dispose() {
    _transportSub?.cancel();
    statusNotifier.dispose();
    _httpClient.close();
  }
}
