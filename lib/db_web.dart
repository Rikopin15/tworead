import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

// Chrome: needs web/sqlite3.wasm (run: dart run sqflite_common_ffi_web:setup)
Future<Database> openDb(String name, Future<void> Function(Database, int) create) =>
    databaseFactoryFfiWebNoWebWorker.openDatabase(name, options: OpenDatabaseOptions(version: 1, onCreate: create));
