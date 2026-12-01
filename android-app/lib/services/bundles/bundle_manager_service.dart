import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/app_config.dart';
import '../../core/database/database_helper.dart';
import '../../core/platform/platform_io.dart';
import '../connectivity/connectivity_service.dart';
import '../synchronization/sync_service.dart';

enum BundleInstallStage {
  idle,
  checking,
  downloading,
  verifying,
  extracting,
  importing,
  completed,
  failed,
}

class BundleInstallMetrics {
  final String classId;
  final int expectedBytes;
  final int downloadedBytes;
  final int downloadDurationMs;
  final double averageSpeedKbps;
  final int checksumDurationMs;
  final int extractionDurationMs;
  final int sqliteImportDurationMs;
  final int totalDurationMs;
  final int installedSizeBytes;

  BundleInstallMetrics({
    required this.classId,
    required this.expectedBytes,
    required this.downloadedBytes,
    required this.downloadDurationMs,
    required this.averageSpeedKbps,
    required this.checksumDurationMs,
    required this.extractionDurationMs,
    required this.sqliteImportDurationMs,
    required this.totalDurationMs,
    required this.installedSizeBytes,
  });
}

class BundleCatalogItem {
  final String bundleId;
  final String classId;
  final String version;
  final String storagePath;
  final int fileSizeBytes;
  final String sha256Hash;
  final int chapterCount;
  final int questionCount;
  final int revisionPageCount;
  final int audioCount;
  final String curriculumCoverage;
  final List<String> includedSubjects;
  final String status;

  BundleCatalogItem({
    required this.bundleId,
    required this.classId,
    required this.version,
    required this.storagePath,
    required this.fileSizeBytes,
    required this.sha256Hash,
    required this.chapterCount,
    required this.questionCount,
    required this.revisionPageCount,
    required this.audioCount,
    required this.curriculumCoverage,
    required this.includedSubjects,
    required this.status,
  });

  factory BundleCatalogItem.fromMap(Map<String, dynamic> map) {
    final rawSubj = map['included_subjects'];
    List<String> subjects = [];
    if (rawSubj is List) {
      subjects = rawSubj.map((e) => e.toString()).toList();
    } else if (rawSubj is String && rawSubj.isNotEmpty) {
      try {
        subjects = (json.decode(rawSubj) as List).map((e) => e.toString()).toList();
      } catch (_) {}
    }

    return BundleCatalogItem(
      bundleId: map['bundle_id'] as String,
      classId: map['class_id'] as String,
      version: map['version'] as String,
      storagePath: map['storage_path'] as String,
      fileSizeBytes: (map['file_size_bytes'] as num).toInt(),
      sha256Hash: map['sha256_hash'] as String,
      chapterCount: (map['chapter_count'] as num?)?.toInt() ?? 0,
      questionCount: (map['question_count'] as num?)?.toInt() ?? 0,
      revisionPageCount: (map['revision_page_count'] as num?)?.toInt() ?? 0,
      audioCount: (map['audio_count'] as num?)?.toInt() ?? 0,
      curriculumCoverage: (map['curriculum_coverage'] as String?) ?? '',
      includedSubjects: subjects,
      status: (map['status'] as String?) ?? 'published',
    );
  }
}

class InstalledBundleInfo {
  final String classId;
  final String bundleId;
  final String version;
  final String sha256Hash;
  final int fileSizeBytes;
  final String localDir;
  final int chapterCount;
  final int questionCount;
  final String curriculumCoverage;
  final List<String> includedSubjects;
  final String status;
  final String installedAt;

  InstalledBundleInfo({
    required this.classId,
    required this.bundleId,
    required this.version,
    required this.sha256Hash,
    required this.fileSizeBytes,
    required this.localDir,
    required this.chapterCount,
    required this.questionCount,
    required this.curriculumCoverage,
    required this.includedSubjects,
    required this.status,
    required this.installedAt,
  });

  factory InstalledBundleInfo.fromMap(Map<String, dynamic> map) {
    List<String> subjects = [];
    final rawSubj = map['included_subjects'];
    if (rawSubj is String && rawSubj.isNotEmpty) {
      try {
        subjects = (json.decode(rawSubj) as List).map((e) => e.toString()).toList();
      } catch (_) {}
    }
    return InstalledBundleInfo(
      classId: map['class_id'] as String,
      bundleId: map['bundle_id'] as String,
      version: map['version'] as String,
      sha256Hash: map['sha256_hash'] as String,
      fileSizeBytes: (map['file_size_bytes'] as num).toInt(),
      localDir: map['local_dir'] as String,
      chapterCount: (map['chapter_count'] as num?)?.toInt() ?? 0,
      questionCount: (map['question_count'] as num?)?.toInt() ?? 0,
      curriculumCoverage: (map['curriculum_coverage'] as String?) ?? '',
      includedSubjects: subjects,
      status: map['status'] as String,
      installedAt: map['installed_at'] as String,
    );
  }
}

enum AudioBundleStatus {
  notDownloaded,
  waitingForInternet,
  downloading,
  verifying,
  installing,
  offlineReady,
  updateAvailable,
  failed,
  unavailable,
}

class AudioBundleProgress {
  final AudioBundleStatus status;
  final double progress;
  final int downloadedBytes;
  final int totalBytes;
  final String message;
  final String? error;

  const AudioBundleProgress({
    required this.status,
    this.progress = 0.0,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.message = '',
    this.error,
  });
}

class AudioBundleCatalogItem {
  final String bundleId;
  final String classId;
  final String version;
  final String compatibleCurriculumVersion;
  final String storagePath;
  final int fileSizeBytes;
  final int extractedSizeBytes;
  final String sha256Hash;
  final int audioCount;
  final List<String> supportedLanguages;
  final String status;

  AudioBundleCatalogItem({
    required this.bundleId,
    required this.classId,
    required this.version,
    required this.compatibleCurriculumVersion,
    required this.storagePath,
    required this.fileSizeBytes,
    required this.extractedSizeBytes,
    required this.sha256Hash,
    required this.audioCount,
    required this.supportedLanguages,
    required this.status,
  });

  factory AudioBundleCatalogItem.fromMap(Map<String, dynamic> map) {
    final rawLangs = map['supported_languages'];
    List<String> langs = ['en', 'kn', 'hi'];
    if (rawLangs is List) {
      langs = rawLangs.map((e) => e.toString()).toList();
    } else if (rawLangs is String && rawLangs.isNotEmpty) {
      try {
        langs = (json.decode(rawLangs) as List).map((e) => e.toString()).toList();
      } catch (_) {}
    }

    return AudioBundleCatalogItem(
      bundleId: map['bundle_id'] as String,
      classId: map['class_id'] as String,
      version: map['version'] as String,
      compatibleCurriculumVersion: (map['compatible_curriculum_version'] as String?) ?? '1.2.0',
      storagePath: map['storage_path'] as String,
      fileSizeBytes: (map['file_size_bytes'] as num).toInt(),
      extractedSizeBytes: (map['extracted_size_bytes'] as num?)?.toInt() ?? 0,
      sha256Hash: map['sha256_hash'] as String,
      audioCount: (map['audio_count'] as num?)?.toInt() ?? 0,
      supportedLanguages: langs,
      status: (map['status'] as String?) ?? 'published',
    );
  }
}

class InstalledAudioBundleInfo {
  final String classId;
  final String bundleId;
  final String version;
  final String compatibleCurriculumVersion;
  final String sha256Hash;
  final int fileSizeBytes;
  final int extractedSizeBytes;
  final int audioCount;
  final String localDir;
  final String installedAt;

  InstalledAudioBundleInfo({
    required this.classId,
    required this.bundleId,
    required this.version,
    required this.compatibleCurriculumVersion,
    required this.sha256Hash,
    required this.fileSizeBytes,
    required this.extractedSizeBytes,
    required this.audioCount,
    required this.localDir,
    required this.installedAt,
  });

  factory InstalledAudioBundleInfo.fromMap(Map<String, dynamic> map) {
    return InstalledAudioBundleInfo(
      classId: map['class_id'] as String,
      bundleId: map['bundle_id'] as String,
      version: map['version'] as String,
      compatibleCurriculumVersion: (map['compatible_curriculum_version'] as String?) ?? '1.2.0',
      sha256Hash: map['sha256_hash'] as String,
      fileSizeBytes: (map['file_size_bytes'] as num).toInt(),
      extractedSizeBytes: (map['extracted_size_bytes'] as num?)?.toInt() ?? 0,
      audioCount: (map['audio_count'] as num?)?.toInt() ?? 0,
      localDir: map['local_dir'] as String,
      installedAt: map['installed_at'] as String,
    );
  }
}

class BundleManagerService {
  static const int maxExtractedBytes = 50 * 1024 * 1024; // 50 MB ZIP bomb guard

  final DatabaseHelper _dbHelper;
  final ConnectivityService _connectivity;
  final SyncService _syncService;
  final Set<String> _activeDownloads = {};
  final Set<String> _activeAudioDownloads = {};
  final Set<String> _cancelledAudioDownloads = {};
  final Map<String, http.Client> _audioHttpClients = {};
  final ValueNotifier<Map<String, AudioBundleProgress>> audioProgressNotifier = ValueNotifier({});
  final Map<String, BundleInstallMetrics> _lastMetrics = {};

  BundleManagerService({
    DatabaseHelper? dbHelper,
    ConnectivityService? connectivity,
    SyncService? syncService,
  })  : _dbHelper = dbHelper ?? DatabaseHelper.instance,
        _connectivity = connectivity ?? ConnectivityService(),
        _syncService = syncService ?? SyncService(autoSync: false);

  bool isDownloading(String classId) => _activeDownloads.contains(classId);
  BundleInstallMetrics? getMetricsForClass(String classId) => _lastMetrics[classId];

  Future<Map<String, InstalledBundleInfo>> getInstalledBundlesMap() async {
    final db = await _dbHelper.database;
    final rows = await db.query('installed_bundles');
    final map = <String, InstalledBundleInfo>{};
    for (var r in rows) {
      final info = InstalledBundleInfo.fromMap(r);
      final subjCount = Sqflite.firstIntValue(
            await db.rawQuery(
              'SELECT COUNT(*) FROM subjects WHERE class_id = ?',
              [info.classId],
            ),
          ) ??
          0;
      if (subjCount > 0) {
        map[info.classId] = info;
      }
    }
    return map;
  }

  Future<InstalledBundleInfo?> getInstalledBundle(String classId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'installed_bundles',
      where: 'class_id = ?',
      whereArgs: [classId],
    );
    if (rows.isEmpty) return null;
    final subjCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM subjects WHERE class_id = ?',
            [classId],
          ),
        ) ??
        0;
    if (subjCount == 0) return null;
    return InstalledBundleInfo.fromMap(rows.first);
  }

  /// Fetch published bundle catalogue from Supabase with explicit 15s timeout.
  /// Uses get_published_resource_catalog() RPC for all-grade descriptive metadata,
  /// falling back to direct table SELECT if the RPC is not yet deployed.
  Future<List<BundleCatalogItem>> fetchPublishedCatalogue() async {
    final isOnline = await _connectivity.checkIsOnline();
    if (!isOnline) {
      throw Exception('Internet connection is unavailable.');
    }
    final url = await AppConfig.getSavedSupabaseUrl();
    final anonKey = await AppConfig.getSavedSupabaseAnonKey();
    if (url == null || anonKey == null) {
      throw Exception('Cloud backend not configured.');
    }

    final client = SupabaseClient(url, anonKey);
    await _syncService.getOrCreateAuthenticatedUser(client).timeout(
      const Duration(seconds: 15),
      onTimeout: () => throw TimeoutException('Authentication timed out while checking bundles.'),
    );

    try {
      final rpcRes = await client
          .rpc('get_published_resource_catalog')
          .timeout(const Duration(seconds: 15));
      if (rpcRes is Map && rpcRes['curriculum'] is List) {
        final parsed = (rpcRes['curriculum'] as List)
            .map((r) => BundleCatalogItem.fromMap(Map<String, dynamic>.from(r as Map)))
            .toList();
        return _selectLatestByClass(parsed);
      }
    } catch (e) {
      debugPrint('[BundleManager] get_published_resource_catalog fallback: $e');
    }

    final rows = await client
        .from('content_bundles')
        .select()
        .eq('status', 'published')
        .order('class_id', ascending: true)
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw TimeoutException('Timed out fetching bundle catalogue.'),
        );

    final parsed = (rows as List)
        .map((r) => BundleCatalogItem.fromMap(Map<String, dynamic>.from(r)))
        .toList();
    return _selectLatestByClass(parsed);
  }

  int _compareSemVer(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (int i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  List<BundleCatalogItem> _selectLatestByClass(List<BundleCatalogItem> items) {
    final latest = <String, BundleCatalogItem>{};
    for (final item in items) {
      final existing = latest[item.classId];
      if (existing == null || _compareSemVer(item.version, existing.version) > 0) {
        latest[item.classId] = item;
      }
    }
    final result = latest.values.toList()
      ..sort((a, b) => a.classId.compareTo(b.classId));
    return result;
  }

  Future<BundleCatalogItem?> fetchBundleForClass(String classId) async {
    final list = await fetchPublishedCatalogue();
    for (var item in list) {
      if (item.classId == classId) return item;
    }
    return null;
  }

  /// Validates that a ZIP archive path is safe against path traversal.
  static bool isSafeZipPath(String entryName) {
    if (entryName.isEmpty) return false;
    if (entryName.startsWith('/') || entryName.startsWith('\\')) return false;
    if (entryName.contains('..')) return false;
    if (entryName.contains(':')) return false;
    return true;
  }

  Future<void> _assertApprovedForClass(String targetClassId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'students',
      columns: ['id', 'class_id', 'classroom_id', 'classroom_code'],
      orderBy: 'last_active_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) {
      throw Exception('Student profile is required before downloading learning resources.');
    }
    final stu = rows.first;
    final cid = stu['classroom_id'] as String?;
    final code = stu['classroom_code'] as String?;
    final hasApproved = (cid != null && cid.trim().isNotEmpty) ||
        (code != null && code.trim().isNotEmpty);
    if (!hasApproved) {
      throw Exception('Teacher approval is required before downloading learning resources.');
    }
    if (stu['class_id'] != targetClassId) {
      throw Exception('You can only download resources for your approved grade.');
    }
  }

  Future<http.Request> _buildPrivateStorageDownloadRequest({
    required SupabaseClient client,
    required String supabaseUrl,
    required String anonKey,
    required String storagePath,
  }) async {
    final accessToken = client.auth.currentSession?.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Authenticated session required for private storage download.');
    }

    try {
      final signedUrl = await client.storage
          .from('curriculum-bundles')
          .createSignedUrl(storagePath, 300)
          .timeout(const Duration(seconds: 15));
      if (signedUrl.isNotEmpty) {
        return http.Request('GET', Uri.parse(signedUrl));
      }
    } catch (e) {
      debugPrint('[BundleManager] createSignedUrl fallback to authenticated endpoint: $e');
    }

    final authUrl = '$supabaseUrl/storage/v1/object/authenticated/curriculum-bundles/$storagePath';
    final request = http.Request('GET', Uri.parse(authUrl));
    request.headers['apikey'] = anonKey;
    request.headers['Authorization'] = 'Bearer $accessToken';
    return request;
  }

  /// Downloads, validates SHA-256, extracts, verifies checksums, and imports bundle atomically.
  Future<InstalledBundleInfo> downloadAndInstallBundle(
    BundleCatalogItem item, {
    void Function(BundleInstallStage stage, double progress, String message)? onProgress,
  }) async {
    await _assertApprovedForClass(item.classId);
    if (_activeDownloads.contains(item.classId)) {
      throw Exception('Download already in progress for ${item.classId}.');
    }
    _activeDownloads.add(item.classId);

    final totalSw = Stopwatch()..start();
    String? stagingDirPath;
    http.Client? httpClient;

    try {
      onProgress?.call(BundleInstallStage.checking, 0.03, 'Checking network and authenticating...');
      final isOnline = await _connectivity.checkIsOnline();
      if (!isOnline) {
        throw Exception('No internet connection. Please connect and retry.');
      }

      final url = await AppConfig.getSavedSupabaseUrl();
      final anonKey = await AppConfig.getSavedSupabaseAnonKey();
      if (url == null || anonKey == null) {
        throw Exception('Cloud backend not configured.');
      }

      final client = SupabaseClient(url, anonKey);
      await _syncService.getOrCreateAuthenticatedUser(client).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw TimeoutException('Authentication timed out.'),
      );

      final supportPath = await getAppSupportPath();

      // 1. Stream download from private storage with real byte progress, speed (KB/s), and timeout
      final dlSw = Stopwatch()..start();
      onProgress?.call(BundleInstallStage.downloading, 0.05, 'Downloading ${item.classId.toUpperCase()}...');

      httpClient = http.Client();
      final request = await _buildPrivateStorageDownloadRequest(
        client: client,
        supabaseUrl: url,
        anonKey: anonKey,
        storagePath: item.storagePath,
      );

      final streamedResp = await httpClient.send(request).timeout(
        const Duration(seconds: 20),
        onTimeout: () => throw TimeoutException('Connection timed out reaching bundle storage.'),
      );

      if (streamedResp.statusCode != 200) {
        final errBody = await streamedResp.stream.bytesToString().timeout(const Duration(seconds: 5));
        throw Exception('Bundle download failed (HTTP ${streamedResp.statusCode}): $errBody');
      }

      final totalBytes = streamedResp.contentLength ?? item.fileSizeBytes;
      int received = 0;
      final zipBuffer = BytesBuilder(copy: false);

      await for (final chunk in streamedResp.stream.timeout(
        const Duration(seconds: 30),
        onTimeout: (sinkCtrl) => sinkCtrl.addError(TimeoutException('Download stream stalled.')),
      )) {
        zipBuffer.add(chunk);
        received += chunk.length;
        if (totalBytes > 0) {
          final pct = (received / totalBytes).clamp(0.0, 1.0);
          final elapsedSec = (dlSw.elapsedMilliseconds / 1000.0).clamp(0.05, 3600.0);
          final speedKbps = (received / 1024.0) / elapsedSec;
          onProgress?.call(
            BundleInstallStage.downloading,
            0.05 + pct * 0.65,
            'Downloading ${(received / 1024).toStringAsFixed(1)} / ${(totalBytes / 1024).toStringAsFixed(1)} KB (${speedKbps.toStringAsFixed(1)} KB/s)',
          );
        }
      }
      dlSw.stop();

      final dlDurationMs = dlSw.elapsedMilliseconds;
      final avgSpeedKbps = dlDurationMs > 0 ? (received / 1024.0) / (dlDurationMs / 1000.0) : 0.0;

      // 2. Validate file size and SHA-256 hash
      final chkSw = Stopwatch()..start();
      onProgress?.call(BundleInstallStage.verifying, 0.75, 'Verifying SHA-256 checksum...');
      final zipBytes = zipBuffer.takeBytes();
      final actualSize = zipBytes.length;
      if (item.fileSizeBytes > 0 && actualSize != item.fileSizeBytes) {
        throw Exception('Downloaded size mismatch ($actualSize vs ${item.fileSizeBytes} bytes).');
      }

      final actualSha = sha256.convert(zipBytes).toString();
      if (actualSha.toLowerCase() != item.sha256Hash.toLowerCase()) {
        throw Exception('Checksum mismatch: expected ${item.sha256Hash.substring(0, 12)}..., got ${actualSha.substring(0, 12)}...');
      }

      // 3. Extract safely with ZIP-slip & size protection
      final extSw = Stopwatch()..start();
      onProgress?.call(BundleInstallStage.extracting, 0.82, 'Extracting revision assets...');
      final targetPath = p.join(supportPath, 'bundles', item.classId);
      stagingDirPath = p.join(supportPath, 'tmp_bundles', '${item.classId}_extract');
      await deleteDirIfExists(stagingDirPath);
      await ensureDirExists(stagingDirPath);

      final archive = ZipDecoder().decodeBytes(zipBytes);
      int totalExtracted = 0;
      final extractedMap = <String, Uint8List>{};
      for (final file in archive) {
        if (!file.isFile) continue;
        if (!isSafeZipPath(file.name)) {
          throw Exception('Unsafe ZIP entry path rejected: ${file.name}');
        }
        final data = Uint8List.fromList(file.content as List<int>);
        totalExtracted += data.length;
        if (totalExtracted > maxExtractedBytes) {
          throw Exception('Bundle exceeds maximum allowed extraction size.');
        }
        extractedMap[file.name] = data;
      }
      extSw.stop();

      // 4. Validate manifest & internal checksums
      final manifestBytes = extractedMap['manifest.json'];
      final contentBytes = extractedMap['content.json'];
      final checksumsBytes = extractedMap['checksums.json'];

      if (manifestBytes == null || contentBytes == null || checksumsBytes == null) {
        throw Exception('Invalid bundle structure: missing manifest, content, or checksums.');
      }

      final manifest = json.decode(utf8.decode(manifestBytes)) as Map<String, dynamic>;
      if (manifest['class_id'] != item.classId) {
        throw Exception('Manifest class mismatch.');
      }

      final checksums = json.decode(utf8.decode(checksumsBytes)) as Map<String, dynamic>;
      for (final entry in checksums.entries) {
        if (!isSafeZipPath(entry.key)) {
          throw Exception('Invalid checksum path: ${entry.key}');
        }
        final targetBytes = extractedMap[entry.key];
        if (targetBytes == null) {
          throw Exception('Missing extracted file: ${entry.key}');
        }
        final fileHash = sha256.convert(targetBytes).toString();
        if (fileHash != entry.value) {
          throw Exception('File integrity check failed for ${entry.key}.');
        }
      }
      chkSw.stop();

      // 5. Persist validated assets to app-private bundle directory / web virtual store
      final impSw = Stopwatch()..start();
      onProgress?.call(BundleInstallStage.importing, 0.90, 'Importing into offline database...');
      await deleteDirIfExists(targetPath);
      await ensureDirExists(targetPath);
      for (final entry in extractedMap.entries) {
        await writeLocalBytes(p.join(targetPath, entry.key), entry.value);
      }

      // 6. Import structured content into SQLite (preserving student attempts & mastery)
      final contentJson = json.decode(utf8.decode(contentBytes)) as Map<String, dynamic>;

      await _importContentIntoSqlite(
        contentJson: contentJson,
        item: item,
        localDir: targetPath,
      );
      impSw.stop();
      await deleteDirIfExists(stagingDirPath);
      totalSw.stop();

      _lastMetrics[item.classId] = BundleInstallMetrics(
        classId: item.classId,
        expectedBytes: item.fileSizeBytes,
        downloadedBytes: actualSize,
        downloadDurationMs: dlDurationMs,
        averageSpeedKbps: avgSpeedKbps,
        checksumDurationMs: chkSw.elapsedMilliseconds,
        extractionDurationMs: extSw.elapsedMilliseconds,
        sqliteImportDurationMs: impSw.elapsedMilliseconds,
        totalDurationMs: totalSw.elapsedMilliseconds,
        installedSizeBytes: totalExtracted,
      );

      onProgress?.call(BundleInstallStage.completed, 1.0, 'Installed in ${(totalSw.elapsedMilliseconds / 1000).toStringAsFixed(1)}s');
      return (await getInstalledBundle(item.classId))!;
    } catch (e) {
      debugPrint('[BundleManager] Install error for ${item.classId}: $e');
      if (stagingDirPath != null) {
        try { await deleteDirIfExists(stagingDirPath); } catch (_) {}
      }
      rethrow;
    } finally {
      httpClient?.close();
      _activeDownloads.remove(item.classId);
    }
  }

  Future<void> _importContentIntoSqlite({
    required Map<String, dynamic> contentJson,
    required BundleCatalogItem item,
    required String localDir,
  }) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert('content_packs', {
        'id': item.bundleId,
        'name': contentJson['name'] ?? '${item.classId.toUpperCase()} Bundle',
        'class_id': item.classId,
        'version': item.version,
        'installed_at': DateTime.now().toIso8601String(),
        'is_bundled': 0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      await txn.insert('installed_bundles', {
        'class_id': item.classId,
        'bundle_id': item.bundleId,
        'version': item.version,
        'sha256_hash': item.sha256Hash,
        'file_size_bytes': item.fileSizeBytes,
        'local_dir': localDir,
        'chapter_count': item.chapterCount,
        'question_count': item.questionCount,
        'curriculum_coverage': item.curriculumCoverage,
        'included_subjects': json.encode(item.includedSubjects),
        'status': 'installed',
        'installed_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      final subjects = contentJson['subjects'] as List<dynamic>? ?? [];
      for (var s in subjects) {
        await _upsertById(txn, 'subjects', s['id'] as String, {
          'id': s['id'],
          'class_id': s['class_id'],
          'name': s['name'],
          'name_kn': s['name_kn'],
          'icon_name': s['icon_name'],
          'color_hex': s['color_hex'],
          'order_index': s['order_index'],
        });

        final topics = s['topics'] as List<dynamic>? ?? [];
        for (var t in topics) {
          await _upsertById(txn, 'topics', t['id'] as String, {
            'id': t['id'],
            'subject_id': t['subject_id'],
            'title': t['title'],
            'title_kn': t['title_kn'],
            'description': t['description'] ?? '',
            'description_kn': t['description_kn'] ?? '',
            'order_index': t['order_index'],
            'revision_page': t['revision_page'],
          });

          if (t['skills'] != null) {
            for (var sk in t['skills']) {
              await _upsertById(txn, 'skills', sk['id'] as String, {
                'id': sk['id'],
                'topic_id': t['id'],
                'name': sk['name'],
                'name_kn': sk['name_kn'],
                'initial_mastery': sk['initial_mastery'] ?? 0.30,
              });
            }
          }

          if (t['lessons'] != null) {
            for (var l in t['lessons']) {
              await _upsertById(txn, 'lessons', l['id'] as String, {
                'id': l['id'],
                'topic_id': l['topic_id'],
                'skill_id': l['skill_id'],
                'title': l['title'],
                'title_kn': l['title_kn'],
                'content_json': json.encode(l['slides']),
                'audio_en_path': l['audio_en_path'],
                'audio_kn_path': l['audio_kn_path'],
                'order_index': l['order_index'] ?? 1,
              });
            }
          }

          if (t['questions'] != null) {
            for (var q in t['questions']) {
              await _upsertById(txn, 'questions', q['id'] as String, {
                'id': q['id'],
                'topic_id': q['topic_id'],
                'skill_id': q['skill_id'],
                'difficulty': q['difficulty'],
                'question_text': q['question_text'],
                'question_text_kn': q['question_text_kn'],
                'question_text_hi': q['question_text_hi'],
                'illustration_type': q['illustration_type'],
                'illustration_data': q['illustration_data'],
                'explanation': q['explanation'],
                'explanation_kn': q['explanation_kn'],
                'explanation_hi': q['explanation_hi'],
                'hint': q['hint'],
                'hint_kn': q['hint_kn'],
                'hint_hi': q['hint_hi'],
                'audio_en_path': q['audio_en_path'],
                'audio_kn_path': q['audio_kn_path'],
              });

              if (q['options'] != null) {
                int optIdx = 0;
                for (var opt in q['options']) {
                  await _upsertById(txn, 'question_options', opt['id'] as String, {
                    'id': opt['id'],
                    'question_id': q['id'],
                    'option_text': opt['text'],
                    'option_text_kn': opt['text_kn'],
                    'option_text_hi': opt['text_hi'],
                    'is_correct': opt['is_correct'] == true ? 1 : 0,
                    'order_index': optIdx++,
                  });
                }
              }
            }
          }
        }
      }
    });
  }

  /// Non-destructive upsert that updates in-place instead of DELETE+INSERT (`ConflictAlgorithm.replace`),
  /// preventing `ON DELETE CASCADE` from wiping student attempts, mastery, or lesson progress.
  Future<void> _upsertById(
    Transaction txn,
    String table,
    String id,
    Map<String, Object?> values,
  ) async {
    final updated = await txn.update(
      table,
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (updated == 0) {
      await txn.insert(table, values);
    }
  }

  /// Removes downloaded bundle files & metadata while preserving all student attempts & mastery.
  Future<void> removeBundle(String classId) async {
    final info = await getInstalledBundle(classId);
    if (info != null) {
      await deleteDirIfExists(info.localDir);
    }
    final db = await _dbHelper.database;
    await db.delete('installed_bundles', where: 'class_id = ?', whereArgs: [classId]);
  }

  // ===========================================================================
  // Independent Optional Audio Bundles (Type B)
  // ===========================================================================

  bool isAudioDownloading(String classId) => _activeAudioDownloads.contains(classId);

  void _emitAudioProgress(String classId, AudioBundleProgress prog) {
    final next = Map<String, AudioBundleProgress>.from(audioProgressNotifier.value);
    next[classId] = prog;
    audioProgressNotifier.value = next;
  }

  void cancelAudioDownload(String classId) {
    _cancelledAudioDownloads.add(classId);
    _audioHttpClients[classId]?.close();
  }

  Future<Map<String, InstalledAudioBundleInfo>> getInstalledAudioBundlesMap() async {
    final db = await _dbHelper.database;
    final rows = await db.query('installed_audio_bundles');
    final map = <String, InstalledAudioBundleInfo>{};
    for (final r in rows) {
      final info = InstalledAudioBundleInfo.fromMap(r);
      map[info.classId] = info;
    }
    return map;
  }

  Future<InstalledAudioBundleInfo?> getInstalledAudioBundle(String classId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'installed_audio_bundles',
      where: 'class_id = ?',
      whereArgs: [classId],
    );
    if (rows.isEmpty) return null;
    return InstalledAudioBundleInfo.fromMap(rows.first);
  }

  Future<List<AudioBundleCatalogItem>> fetchPublishedAudioCatalogue() async {
    final isOnline = await _connectivity.checkIsOnline();
    if (!isOnline) {
      throw Exception('Internet connection is unavailable.');
    }
    final url = await AppConfig.getSavedSupabaseUrl();
    final anonKey = await AppConfig.getSavedSupabaseAnonKey();
    if (url == null || anonKey == null) {
      throw Exception('Cloud backend not configured.');
    }
    final client = SupabaseClient(url, anonKey);
    await _syncService.getOrCreateAuthenticatedUser(client).timeout(
      const Duration(seconds: 15),
      onTimeout: () => throw TimeoutException('Authentication timed out while checking audio bundles.'),
    );

    try {
      final rpcRes = await client
          .rpc('get_published_resource_catalog')
          .timeout(const Duration(seconds: 15));
      if (rpcRes is Map && rpcRes['audio'] is List) {
        return (rpcRes['audio'] as List)
            .map((r) => AudioBundleCatalogItem.fromMap(Map<String, dynamic>.from(r as Map)))
            .toList();
      }
    } catch (e) {
      debugPrint('[BundleManager] audio catalog RPC fallback: $e');
    }

    try {
      final rows = await client
          .from('audio_bundles')
          .select()
          .eq('status', 'published')
          .order('class_id', ascending: true)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () => throw TimeoutException('Timed out fetching audio bundle catalogue.'),
          );
      return (rows as List)
          .map((r) => AudioBundleCatalogItem.fromMap(Map<String, dynamic>.from(r)))
          .toList();
    } catch (e) {
      debugPrint('[BundleManager] fetchPublishedAudioCatalogue note: $e');
      return [];
    }
  }

  Future<AudioBundleCatalogItem?> fetchAudioBundleForClass(String classId) async {
    final list = await fetchPublishedAudioCatalogue();
    for (final item in list) {
      if (item.classId == classId) return item;
    }
    return null;
  }

  /// Checks whether installed audio is compatible with an installed curriculum bundle.
  bool _isCurriculumVersionCompatible(List<String> compat, String currVer) {
    if (compat.contains(currVer)) return true;
    final currParts = currVer.split('.');
    if (currParts.length >= 2) {
      final currMajorMinor = '${currParts[0]}.${currParts[1]}';
      return compat.any((v) {
        final p = v.split('.');
        return p.length >= 2 && '${p[0]}.${p[1]}' == currMajorMinor;
      });
    }
    return false;
  }

  Future<bool> isAudioCompatibleWithCurriculum(
    InstalledAudioBundleInfo audio,
    InstalledBundleInfo? curriculum,
  ) async {
    if (curriculum == null) return false;
    if (audio.classId != curriculum.classId) return false;
    final manifestText = await readLocalTextFile(p.join(audio.localDir, 'audio_manifest.json'));
    if (manifestText != null) {
      try {
        final data = json.decode(manifestText) as Map<String, dynamic>;
        final compat = (data['compatible_curriculum_versions'] as List?)?.map((e) => e.toString()).toList() ?? [];
        if (compat.isNotEmpty && !_isCurriculumVersionCompatible(compat, curriculum.version)) {
          return false;
        }
      } catch (_) {}
    }
    return true;
  }

  /// Resolves the local MP3 path for a chapter & language from independent audio storage
  /// (with fallback to legacy combined bundle audio folder if present).
  Future<String?> resolveChapterAudioPath({
    required String classId,
    required String chapterId,
    required String language,
  }) async {
    final numStr = classId.replaceAll('class_', '');
    final cf = 'class_${numStr.padLeft(2, '0')}';

    final audioBundle = await getInstalledAudioBundle(classId);
    if (audioBundle != null) {
      final curr = await getInstalledBundle(classId);
      if (curr == null || await isAudioCompatibleWithCurriculum(audioBundle, curr)) {
        final candidate = p.join(audioBundle.localDir, 'audio', cf, chapterId, '$language.mp3');
        if (await localFileExists(candidate)) return candidate;
      }
    }

    // Legacy combined-bundle migration fallback (read-only)
    final currBundle = await getInstalledBundle(classId);
    if (currBundle != null) {
      final legacy = p.join(currBundle.localDir, 'audio', cf, chapterId, '$language.mp3');
      if (await localFileExists(legacy)) return legacy;
    }
    return null;
  }

  /// Independently downloads, verifies SHA-256, and installs an optional audio bundle.
  /// Preserves any existing valid audio until replacement succeeds, and never touches curriculum/progress.
  Future<InstalledAudioBundleInfo> downloadAndInstallAudioBundle(AudioBundleCatalogItem item) async {
    await _assertApprovedForClass(item.classId);
    if (_activeAudioDownloads.contains(item.classId)) {
      throw Exception('Audio download already in progress for ${item.classId}.');
    }
    _activeAudioDownloads.add(item.classId);
    _cancelledAudioDownloads.remove(item.classId);

    http.Client? httpClient;

    try {
      _emitAudioProgress(
        item.classId,
        AudioBundleProgress(
          status: AudioBundleStatus.downloading,
          progress: 0.02,
          totalBytes: item.fileSizeBytes,
          message: 'Checking internet connection...',
        ),
      );
      if (!await _connectivity.checkIsOnline()) {
        _emitAudioProgress(
          item.classId,
          const AudioBundleProgress(
            status: AudioBundleStatus.waitingForInternet,
            message: 'Connect to the internet to download optional audio lectures.',
          ),
        );
        throw Exception('No internet connection.');
      }

      final url = await AppConfig.getSavedSupabaseUrl();
      final anonKey = await AppConfig.getSavedSupabaseAnonKey();
      if (url == null || anonKey == null) {
        throw Exception('Cloud backend not configured.');
      }

      final client = SupabaseClient(url, anonKey);
      await _syncService.getOrCreateAuthenticatedUser(client).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw TimeoutException('Authentication timed out.'),
      );

      final supportPath = await getAppSupportPath();

      httpClient = http.Client();
      _audioHttpClients[item.classId] = httpClient;

      final request = await _buildPrivateStorageDownloadRequest(
        client: client,
        supabaseUrl: url,
        anonKey: anonKey,
        storagePath: item.storagePath,
      );

      final streamedResponse = await httpClient.send(request).timeout(
        const Duration(seconds: 45),
        onTimeout: () => throw TimeoutException('Audio download timed out.'),
      );
      if (streamedResponse.statusCode != 200) {
        throw Exception('Audio download failed (HTTP ${streamedResponse.statusCode}).');
      }

      final totalBytes = streamedResponse.contentLength ?? item.fileSizeBytes;
      int downloadedBytes = 0;
      final zipBuffer = BytesBuilder(copy: false);
      await for (final chunk in streamedResponse.stream) {
        if (_cancelledAudioDownloads.contains(item.classId)) {
          throw Exception('Audio download cancelled.');
        }
        zipBuffer.add(chunk);
        downloadedBytes += chunk.length;
        final pct = totalBytes > 0 ? (downloadedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;
        _emitAudioProgress(
          item.classId,
          AudioBundleProgress(
            status: AudioBundleStatus.downloading,
            progress: pct * 0.75,
            downloadedBytes: downloadedBytes,
            totalBytes: totalBytes,
            message: 'Downloading ${(pct * 100).toInt()}%...',
          ),
        );
      }

      // Verify SHA-256 checksum
      _emitAudioProgress(
        item.classId,
        AudioBundleProgress(
          status: AudioBundleStatus.verifying,
          progress: 0.80,
          downloadedBytes: downloadedBytes,
          totalBytes: totalBytes,
          message: 'Verifying audio checksum...',
        ),
      );
      final zipBytes = zipBuffer.takeBytes();
      final actualSha = sha256.convert(zipBytes).toString();
      if (actualSha.toLowerCase() != item.sha256Hash.toLowerCase()) {
        throw Exception('Audio bundle checksum mismatch.');
      }

      // Extract safely
      _emitAudioProgress(
        item.classId,
        AudioBundleProgress(
          status: AudioBundleStatus.installing,
          progress: 0.88,
          downloadedBytes: downloadedBytes,
          totalBytes: totalBytes,
          message: 'Extracting offline audio lectures...',
        ),
      );

      final archive = ZipDecoder().decodeBytes(zipBytes);
      int totalExtracted = 0;
      final extractedAudio = <String, Uint8List>{};
      for (final entry in archive) {
        if (!isSafeZipPath(entry.name)) {
          throw Exception('Unsafe audio archive path: ${entry.name}');
        }
        if (!entry.isFile) continue;
        totalExtracted += entry.size;
        if (totalExtracted > maxExtractedBytes) {
          throw Exception('Audio archive exceeded maximum extracted size limit.');
        }
        extractedAudio[entry.name] = Uint8List.fromList(entry.content as List<int>);
      }

      final manifestBytes = extractedAudio['audio_manifest.json'];
      if (manifestBytes == null) {
        throw Exception('Missing audio_manifest.json in audio bundle.');
      }
      final manifestJson = json.decode(utf8.decode(manifestBytes)) as Map<String, dynamic>;
      if (manifestJson['class_id'] != item.classId || manifestJson['bundle_type'] != 'audio') {
        throw Exception('Audio bundle identity mismatch.');
      }

      final finalPath = p.join(supportPath, 'audio_bundles', item.classId);
      await deleteDirIfExists(finalPath);
      await ensureDirExists(finalPath);
      for (final entry in extractedAudio.entries) {
        await writeLocalBytes(p.join(finalPath, entry.key), entry.value);
      }

      final nowIso = DateTime.now().toIso8601String();
      final db = await _dbHelper.database;
      await db.insert('installed_audio_bundles', {
        'class_id': item.classId,
        'bundle_id': item.bundleId,
        'version': item.version,
        'compatible_curriculum_version': item.compatibleCurriculumVersion,
        'sha256_hash': item.sha256Hash,
        'file_size_bytes': item.fileSizeBytes,
        'extracted_size_bytes': totalExtracted,
        'audio_count': item.audioCount,
        'local_dir': finalPath,
        'installed_at': nowIso,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      final installed = InstalledAudioBundleInfo(
        classId: item.classId,
        bundleId: item.bundleId,
        version: item.version,
        compatibleCurriculumVersion: item.compatibleCurriculumVersion,
        sha256Hash: item.sha256Hash,
        fileSizeBytes: item.fileSizeBytes,
        extractedSizeBytes: totalExtracted,
        audioCount: item.audioCount,
        localDir: finalPath,
        installedAt: nowIso,
      );

      _emitAudioProgress(
        item.classId,
        AudioBundleProgress(
          status: AudioBundleStatus.offlineReady,
          progress: 1.0,
          downloadedBytes: downloadedBytes,
          totalBytes: totalBytes,
          message: 'Offline Ready',
        ),
      );
      return installed;
    } catch (e) {
      _emitAudioProgress(
        item.classId,
        AudioBundleProgress(
          status: AudioBundleStatus.failed,
          message: 'Download failed',
          error: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
      rethrow;
    } finally {
      _activeAudioDownloads.remove(item.classId);
      _cancelledAudioDownloads.remove(item.classId);
      _audioHttpClients.remove(item.classId)?.close();
      httpClient?.close();
    }
  }

  /// Removes only the optional audio bundle files and metadata, preserving curriculum & progress.
  Future<void> removeAudioBundle(String classId) async {
    final info = await getInstalledAudioBundle(classId);
    if (info != null) {
      await deleteDirIfExists(info.localDir);
    }
    final db = await _dbHelper.database;
    await db.delete('installed_audio_bundles', where: 'class_id = ?', whereArgs: [classId]);
    _emitAudioProgress(
      classId,
      const AudioBundleProgress(status: AudioBundleStatus.notDownloaded, message: 'Removed'),
    );
  }
}
