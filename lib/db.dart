import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'db_io.dart' if (dart.library.js_interop) 'db_web.dart';

int uid = 0; // logged-in user id

Future<Database> _init() async {
  final d = await openDb('two_read.db', (d, v) async {
    await d.execute('CREATE TABLE users(id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT UNIQUE, hash TEXT, salt TEXT)');
    await d.execute('CREATE TABLE manga(id TEXT PRIMARY KEY, title TEXT)');
    await d.execute('CREATE TABLE history(user_id INTEGER, manga_id TEXT, opened_at INTEGER, PRIMARY KEY(user_id, manga_id))');
    await d.execute('CREATE TABLE settings(k TEXT PRIMARY KEY, v TEXT)');
  });
  // keep the manga table in sync with assets/manga/index.json on every launch
  for (final m in jsonDecode(await rootBundle.loadString('assets/manga/index.json'))) {
    await d.insert('manga', {'id': m['id'], 'title': m['title']}, conflictAlgorithm: ConflictAlgorithm.replace);
  }
  return d;
}

final _open = _init();
Future<Database> get db => _open;

String _hash(String p, String salt) => sha256.convert(utf8.encode('$salt$p')).toString();

/// Returns an error message, or null on success.
Future<String?> signUp(String u, String p) async {
  if (p.length < 4) return 'Password must be at least 4 characters';
  final salt = base64Url.encode(List.generate(16, (_) => Random.secure().nextInt(256)));
  try {
    uid = await (await db).insert('users', {'username': u, 'hash': _hash(p, salt), 'salt': salt});
  } on DatabaseException {
    return 'Username already taken';
  }
  return null;
}

Future<bool> signIn(String u, String p) async {
  final r = await (await db).query('users', where: 'username = ?', whereArgs: [u]);
  if (r.isEmpty || r.first['hash'] != _hash(p, r.first['salt'] as String)) return false;
  uid = r.first['id'] as int;
  return true;
}

Future<String?> getSetting(String k) async {
  final r = await (await db).query('settings', where: 'k = ?', whereArgs: [k]);
  return r.isEmpty ? null : r.first['v'] as String;
}

Future<void> setSetting(String k, String? v) async {
  final d = await db;
  if (v == null) {
    await d.delete('settings', where: 'k = ?', whereArgs: [k]);
  } else {
    await d.insert('settings', {'k': k, 'v': v}, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

Future<List<Map<String, dynamic>>> mangaRows() async =>
    [for (final r in await (await db).query('manga', orderBy: 'id')) Map<String, dynamic>.from(r)];

Future<List<Map<String, dynamic>>> historyRows() async => [
      for (final r in await (await db).rawQuery(
          'SELECT m.id, m.title FROM history h JOIN manga m ON m.id = h.manga_id WHERE h.user_id = ? ORDER BY h.opened_at DESC', [uid]))
        Map<String, dynamic>.from(r)
    ];

Future<void> saveHistory(String id) async {
  await (await db).insert('history', {'user_id': uid, 'manga_id': id, 'opened_at': DateTime.now().millisecondsSinceEpoch},
      conflictAlgorithm: ConflictAlgorithm.replace);
}

Future<void> clearHistory() async {
  await (await db).delete('history', where: 'user_id = ?', whereArgs: [uid]);
}
