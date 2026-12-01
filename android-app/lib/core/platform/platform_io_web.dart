import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';

final Map<String, Uint8List> _webMemoryBytes = <String, Uint8List>{};

Future<bool> dnsLookupFallback(String host) async => false;

Future<bool> localFileExists(String path) async {
  if (_webMemoryBytes.containsKey(path)) return true;
  final prefs = await SharedPreferences.getInstance();
  return prefs.containsKey('vfile_$path');
}

Future<String?> readLocalTextFile(String path) async {
  final mem = _webMemoryBytes[path];
  if (mem != null) return utf8.decode(mem);
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('vfile_$path');
}

Future<String> getAppSupportPath() async => 'web_virtual';

Future<void> ensureDirExists(String path) async {}

Future<void> deleteDirIfExists(String path) async {
  _webMemoryBytes.removeWhere((k, _) => k.startsWith(path));
}

Future<void> deleteFileIfExists(String path) async {
  _webMemoryBytes.remove(path);
}

Future<void> writeLocalBytes(String path, Uint8List bytes) async {
  _webMemoryBytes[path] = bytes;
}

Future<void> writeLocalText(String path, String text) async {
  _webMemoryBytes[path] = Uint8List.fromList(utf8.encode(text));
  if (text.length < 100000) {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('vfile_$path', text);
  }
}

Future<int> getDirectorySizeBytes(String path) async {
  int total = 0;
  for (final entry in _webMemoryBytes.entries) {
    if (entry.key.startsWith(path)) {
      total += entry.value.length;
    }
  }
  return total;
}
