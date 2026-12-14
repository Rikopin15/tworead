import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Android / iOS use sqflite; Windows / Linux / macOS use the FFI version.
Future<Database> openDb(String name, Future<void> Function(Database, int) create) async {
  DatabaseFactory f = databaseFactory;
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    f = databaseFactoryFfi;
  }
  final path = '${await f.getDatabasesPath()}/$name';
  return f.openDatabase(path, options: OpenDatabaseOptions(version: 1, onCreate: create));
}
