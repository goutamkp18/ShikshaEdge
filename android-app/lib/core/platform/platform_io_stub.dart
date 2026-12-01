import 'dart:typed_data';

Future<bool> dnsLookupFallback(String host) async => false;

Future<bool> localFileExists(String path) async => false;

Future<String?> readLocalTextFile(String path) async => null;

Future<String> getAppSupportPath() async => 'web_virtual';

Future<void> ensureDirExists(String path) async {}

Future<void> deleteDirIfExists(String path) async {}

Future<void> deleteFileIfExists(String path) async {}

Future<void> writeLocalBytes(String path, Uint8List bytes) async {}

Future<void> writeLocalText(String path, String text) async {}

Future<int> getDirectorySizeBytes(String path) async => 0;
