import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

bool _webDbInitialized = false;

void initWebDatabaseFactoryIfNeeded() {
  if (!_webDbInitialized) {
    databaseFactory = databaseFactoryFfiWebNoWebWorker;
    _webDbInitialized = true;
  }
}
