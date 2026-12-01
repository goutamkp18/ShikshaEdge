import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';

enum NetworkReachability {
  online,
  internetOnlySupabaseUnreachable,
  offline,
}

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();

  Stream<bool> get isOnlineStream {
    return _connectivity.onConnectivityChanged.asyncMap((results) async {
      if (results.isEmpty || results.every((r) => r == ConnectivityResult.none)) {
        return false;
      }
      return checkIsOnline();
    });
  }

  Future<bool> _hasDnsOrSocketReachability(String host, int port) async {
    try {
      final result = await InternetAddress.lookup(host).timeout(const Duration(seconds: 3));
      if (result.isNotEmpty && result.first.rawAddress.isNotEmpty) {
        return true;
      }
    } catch (_) {}

    try {
      final socket = await Socket.connect(host, port, timeout: const Duration(seconds: 3));
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Checks real internet reachability (not just OS interface state).
  Future<bool> checkIsOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      final hasTransport =
          results.isNotEmpty && results.any((r) => r != ConnectivityResult.none);
      if (!hasTransport) {
        return false;
      }
    } catch (_) {
      // Some test/emulator environments throw on platform channels; fall through to socket check.
    }

    if (await _hasDnsOrSocketReachability('ckvjmsctfuzhykxxjqbh.supabase.co', 443)) {
      return true;
    }
    return _hasDnsOrSocketReachability('dns.google', 443);
  }

  /// Distinguishes general internet connectivity from Supabase backend availability.
  Future<NetworkReachability> checkReachability() async {
    final supabaseOk =
        await _hasDnsOrSocketReachability('ckvjmsctfuzhykxxjqbh.supabase.co', 443);
    if (supabaseOk) {
      return NetworkReachability.online;
    }
    final generalInternetOk = await _hasDnsOrSocketReachability('dns.google', 443);
    if (generalInternetOk) {
      return NetworkReachability.internetOnlySupabaseUnreachable;
    }
    return NetworkReachability.offline;
  }
}
