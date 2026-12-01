import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

Future<bool> dnsLookupFallback(String host) async {
  try {
    final result =
        await InternetAddress.lookup(host).timeout(const Duration(seconds: 3));
    return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
  } catch (_) {
    return false;
  }
}

Future<bool> localFileExists(String path) async => File(path).exists();

Future<String?> readLocalTextFile(String path) async {
  final f = File(path);
  if (!await f.exists()) return null;
  return f.readAsString();
}

Future<String> getAppSupportPath() async {
  final dir = await getApplicationSupportDirectory();
  return dir.path;
}

Future<void> ensureDirExists(String path) async {
  final dir = Directory(path);
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
}

Future<void> deleteDirIfExists(String path) async {
  final dir = Directory(path);
  if (await dir.exists()) {
    await dir.delete(recursive: true);
  }
}

Future<void> deleteFileIfExists(String path) async {
  final file = File(path);
  if (await file.exists()) {
    await file.delete();
  }
}

Future<void> writeLocalBytes(String path, Uint8List bytes) async {
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes, flush: true);
}

Future<void> writeLocalText(String path, String text) async {
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsString(text, flush: true);
}

Future<int> getDirectorySizeBytes(String path) async {
  final dir = Directory(path);
  if (!await dir.exists()) return 0;
  int total = 0;
  await for (final entity in dir.list(recursive: true, followLinks: false)) {
    if (entity is File) {
      total += await entity.length();
    }
  }
  return total;
}
