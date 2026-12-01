import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shiksha_edge/core/constants/app_constants.dart';
import 'package:shiksha_edge/models/teacher_profile.dart';

class CachedSessionMetadata {
  const CachedSessionMetadata({
    required this.userId,
    required this.email,
    required this.role,
    required this.isApproved,
    required this.approvalStatus,
    required this.lastAuthenticatedAt,
    required this.keepMeSignedIn,
  });

  final String userId;
  final String email;
  final UserRole role;
  final bool isApproved;
  final ApprovalStatus approvalStatus;
  final DateTime lastAuthenticatedAt;
  final bool keepMeSignedIn;

  bool get isExpired {
    final age = DateTime.now().toUtc().difference(lastAuthenticatedAt);
    return age > AppConstants.offlineSessionMaxAge;
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'email': email,
        'role': role.value,
        'is_approved': isApproved,
        'approval_status': approvalStatus.value,
        'last_authenticated_at': lastAuthenticatedAt.toIso8601String(),
        'keep_me_signed_in': keepMeSignedIn,
      };

  factory CachedSessionMetadata.fromJson(Map<String, dynamic> json) {
    return CachedSessionMetadata(
      userId: json['user_id'] as String,
      email: json['email'] as String,
      role: UserRole.fromString(json['role'] as String?),
      isApproved: json['is_approved'] == true,
      approvalStatus:
          ApprovalStatus.fromString(json['approval_status'] as String?),
      lastAuthenticatedAt:
          DateTime.parse(json['last_authenticated_at'] as String).toUtc(),
      keepMeSignedIn: json['keep_me_signed_in'] == true,
    );
  }
}

/// Stores sensitive session authorization metadata in encrypted storage.
/// Never stores plaintext passwords.
class SecureSessionStorage {
  SecureSessionStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const String _sessionKey = 'shikshaedge_cached_session_v1';
  static const String _keepSignedInPrefKey = 'shikshaedge_keep_signed_in';
  static const String _lastSyncPrefKey = 'shikshaedge_last_sync_at';

  final FlutterSecureStorage _storage;

  Future<void> saveSessionMetadata(CachedSessionMetadata metadata) async {
    await _storage.write(
      key: _sessionKey,
      value: jsonEncode(metadata.toJson()),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keepSignedInPrefKey, metadata.keepMeSignedIn);
  }

  Future<CachedSessionMetadata?> readSessionMetadata() async {
    final raw = await _storage.read(key: _sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return CachedSessionMetadata.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<bool> getKeepMeSignedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keepSignedInPrefKey) ?? true;
  }

  Future<void> setKeepMeSignedIn(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keepSignedInPrefKey, value);
  }

  Future<DateTime?> getLastSyncAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastSyncPrefKey);
    if (raw == null) return null;
    return DateTime.tryParse(raw)?.toUtc();
  }

  Future<void> setLastSyncAt(DateTime timestamp) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _lastSyncPrefKey,
      timestamp.toUtc().toIso8601String(),
    );
  }

  Future<void> clearAll() async {
    await _storage.delete(key: _sessionKey);
  }
}
