import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/kategori.dart';
import '../models/kegiatan.dart';
import '../models/laporan.dart';
import '../utils/format.dart';

/// SQLite implementation retained for the local mode and older exercises.
class DbHelper {
  DbHelper({DatabaseFactory? factory}) : _overrideFactory = factory;
  final DatabaseFactory? _overrideFactory;
  DatabaseFactory get _factory => _overrideFactory ?? databaseFactory;
  Database? _database;

  Future<Database> get database async => _database ??= await _factory.openDatabase(
        join(await _factory.getDatabasesPath(), 'tabungku.db'),
        options: OpenDatabaseOptions(
          version: 2,
          onCreate: (db, _) => db.execute('''CREATE TABLE kegiatan(
            id INTEGER PRIMARY KEY AUTOINCREMENT, judul TEXT NOT NULL,
            tanggal TEXT NOT NULL, selesai INTEGER NOT NULL DEFAULT 0,
            tipe TEXT NOT NULL, nominal INTEGER NOT NULL DEFAULT 0,
            kategori TEXT NOT NULL, catatan TEXT)'''),
          onUpgrade: (db, oldVersion, _) async {
            if (oldVersion < 2) {
              await db.execute('ALTER TABLE kegiatan ADD COLUMN catatan TEXT');
            }
          },
        ),
      );

  Kegiatan _fromDb(Map<String, Object?> row) {
    final nama = (row['kategori'] as String?) ?? '-';
    int? kategoriId;
    for (final k in kategoriBawaan) {
      if (k.nama == nama) {
        kategoriId = k.id;
        break;
      }
    }
    return Kegiatan.fromJson({
      ...row,
      'selesai': row['selesai'] == 1,
      'kategori_id': kategoriId,
    });
  }

  Future<List<Kegiatan>> semua() async => (await (await database).query(
        'kegiatan', orderBy: 'tanggal DESC, id DESC')).map(_fromDb).toList();

  Future<List<Kegiatan>> pada(String tanggal, {String? q}) async {
    final rows = await (await database).query('kegiatan',
      where: q == null || q.isEmpty ? 'tanggal = ?' : 'tanggal = ? AND judul LIKE ?',
      whereArgs: q == null || q.isEmpty ? [tanggal] : [tanggal, '%$q%'],
      orderBy: 'id DESC');
    return rows.map(_fromDb).toList();
  }

  Future<List<Kegiatan>> _antara(DateTime mulai, DateTime sampai) async {
    final rows = await (await database).query('kegiatan',
      where: 'tanggal BETWEEN ? AND ?', whereArgs: [fmtTanggal(mulai), fmtTanggal(sampai)]);
    return rows.map(_fromDb).toList();
  }

  Future<Ringkasan> ringkasan(String tanggal) async {
    final d = DateTime.parse(tanggal); final items = await pada(tanggal);
    final income = items.where((e) => e.tipe == Tipe.pemasukan).fold<int>(0, (s,e)=>s+e.nominal);
    final expense = items.where((e) => e.tipe == Tipe.pengeluaran).fold<int>(0, (s,e)=>s+e.nominal);
    return Ringkasan(tanggal:d, jumlahKegiatan:items.length,
      selesai:items.where((e)=>e.selesai).length, pemasukan:income,
      pengeluaran:expense, tabungan:income-expense);
  }

  Future<LaporanHarian> laporanHarian(String tanggal) async {
    final r = await ringkasan(tanggal); final items = await pada(tanggal);
    final totals = <String,int>{};
    for (final k in items.where((e)=>e.tipe == Tipe.pengeluaran)) {
      totals[k.kategori] = (totals[k.kategori] ?? 0) + k.nominal;
    }
    return LaporanHarian(tanggal:r.tanggal, jumlahKegiatan:r.jumlahKegiatan,
      selesai:r.selesai, pemasukan:r.pemasukan, pengeluaran:r.pengeluaran,
      tabungan:r.tabungan, perKategori:totals.entries.map((e)=>TotalKategori(kategori:e.key,total:e.value)).toList());
  }

  Future<List<MapEntry<DateTime,Ringkasan>>> rentang(DateTime mulai, DateTime sampai) async {
    final items = await _antara(mulai,sampai); final out=<MapEntry<DateTime,Ringkasan>>[];
    for (var d=DateTime(mulai.year,mulai.month,mulai.day); !d.isAfter(sampai); d=d.add(const Duration(days:1))) {
      final day=items.where((e)=>fmtTanggal(e.tanggal)==fmtTanggal(d)).toList();
      final income=day.where((e)=>e.tipe==Tipe.pemasukan).fold<int>(0,(s,e)=>s+e.nominal);
      final expense=day.where((e)=>e.tipe==Tipe.pengeluaran).fold<int>(0,(s,e)=>s+e.nominal);
      out.add(MapEntry(d,Ringkasan(tanggal:d,jumlahKegiatan:day.length,selesai:day.where((e)=>e.selesai).length,pemasukan:income,pengeluaran:expense,tabungan:income-expense)));
    }
    return out;
  }

  Future<void> tambah(Kegiatan k) async { await (await database).insert('kegiatan', _map(k)); }
  Future<void> ubah(Kegiatan k) async { await (await database).update('kegiatan',_map(k),where:'id = ?',whereArgs:[k.id]); }
  Future<void> setSelesai(int id,bool selesai) async { await (await database).update('kegiatan',{'selesai':selesai?1:0},where:'id = ?',whereArgs:[id]); }
  Future<void> hapus(int id) async { await (await database).delete('kegiatan',where:'id = ?',whereArgs:[id]); }
  Map<String, Object?> _map(Kegiatan k) {
    var namaKategori = k.kategori;
    if (k.tipe == Tipe.pengeluaran &&
        (namaKategori == '-' || namaKategori.isEmpty) &&
        k.kategoriId != null) {
      for (final item in kategoriBawaan) {
        if (item.id == k.kategoriId) {
          namaKategori = item.nama;
          break;
        }
      }
    }
    return {
      'judul': k.judul,
      'tanggal': fmtTanggal(k.tanggal),
      'selesai': k.selesai ? 1 : 0,
      'tipe': k.tipe.name,
      'nominal': k.nominal,
      'kategori': namaKategori,
      'catatan': k.catatan,
    };
  }
}
