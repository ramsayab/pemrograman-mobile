import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class CacheEntry {
  const CacheEntry(this.body, this.waktu);
  final String body;
  final DateTime waktu;
}

abstract interface class CacheStore {
  Future<CacheEntry?> baca(String kunci);
  Future<void> tulis(String kunci, String isi, DateTime waktu);
  Future<void> hapusSemua();
}

/// Production cache: a small SQLite DB separate from app data.
class SqliteCacheStore implements CacheStore {
  SqliteCacheStore({this._factory});
  final DatabaseFactory? _factory;
  DatabaseFactory get _databaseFactory => _factory ?? databaseFactory;
  Database? _db;
  Future<Database> get database async =>
      _db ??= await _databaseFactory.openDatabase(
        join(await _databaseFactory.getDatabasesPath(), 'tabungku_cache.db'),
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) => db.execute(
            'CREATE TABLE cache(kunci TEXT PRIMARY KEY, isi TEXT NOT NULL, waktu TEXT NOT NULL)',
          ),
        ),
      );
  @override
  Future<CacheEntry?> baca(String kunci) async {
    final rows = await (await database).query(
      'cache',
      where: 'kunci = ?',
      whereArgs: [kunci],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CacheEntry(
      rows.first['isi']! as String,
      DateTime.parse(rows.first['waktu']! as String),
    );
  }

  @override
  Future<void> tulis(String kunci, String isi, DateTime waktu) async {
    await (await database).insert('cache', {
      'kunci': kunci,
      'isi': isi,
      'waktu': waktu.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> hapusSemua() async => (await database).delete('cache');
}

/// Versioned in-memory store keeps cache tests independent of device plugins.
class MemoryCacheStore implements CacheStore {
  final Map<String, CacheEntry> _values = {};
  int versi = 0;
  @override
  Future<CacheEntry?> baca(String kunci) async => _values[kunci];
  @override
  Future<void> tulis(String kunci, String isi, DateTime waktu) async {
    _values[kunci] = CacheEntry(isi, waktu);
    versi++;
  }

  @override
  Future<void> hapusSemua() async {
    _values.clear();
    versi++;
  }

  int get panjang => _values.length;
}

CacheStore cacheStore = SqliteCacheStore();
