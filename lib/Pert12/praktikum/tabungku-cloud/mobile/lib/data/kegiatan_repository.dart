import 'package:flutter/foundation.dart';

import '../config/api_config.dart';
import '../models/kategori.dart';
import '../models/kegiatan.dart';
import '../models/laporan.dart';
import '../services/kategori_api.dart';
import '../services/kegiatan_api.dart';
import '../services/laporan_api.dart';
import 'db_helper.dart';

/// Bumped only after a successful mutation; screens subscribe to reload.
final versiData = ValueNotifier<int>(0);

abstract class KegiatanRepository {
  Future<List<Kegiatan>> pada(String tanggal, {String? q});
  Future<Ringkasan> ringkasan(String tanggal);
  Future<LaporanHarian> laporanHarian(String tanggal);
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  );
  Future<List<Kategori>> daftarKategori();
  Future<void> tambah(Kegiatan k);
  Future<void> ubah(Kegiatan k);
  Future<void> setSelesai(Kegiatan k, bool selesai);
  Future<void> hapus(int id);
}

class ApiKegiatanRepository implements KegiatanRepository {
  ApiKegiatanRepository({
    KegiatanApi? kegiatan,
    LaporanApi? laporan,
    KategoriApi? kategori,
  })  : _kegiatan = kegiatan ?? KegiatanApi(),
        _laporan = laporan ?? LaporanApi(),
        _kategori = kategori ?? KategoriApi();

  final KegiatanApi _kegiatan;
  final LaporanApi _laporan;
  final KategoriApi _kategori;

  @override
  Future<List<Kegiatan>> pada(String tanggal, {String? q}) =>
      _kegiatan.daftar(tanggal: tanggal, q: q);

  @override
  Future<Ringkasan> ringkasan(String tanggal) async =>
      (await _laporan.harian(DateTime.parse(tanggal)));

  @override
  Future<LaporanHarian> laporanHarian(String tanggal) =>
      _laporan.harian(DateTime.parse(tanggal));

  @override
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  ) async =>
      (await _laporan.rentang(mulai, sampai))
          .harian
          .map((r) => MapEntry(r.tanggal, r))
          .toList();

  @override
  Future<List<Kategori>> daftarKategori() => _kategori.daftar();

  @override
  Future<void> tambah(Kegiatan k) async {
    await _kegiatan.tambah(k);
    versiData.value++;
  }

  @override
  Future<void> ubah(Kegiatan k) async {
    await _kegiatan.ubah(k.id!, k);
    versiData.value++;
  }

  @override
  Future<void> setSelesai(Kegiatan k, bool selesai) async {
    await _kegiatan.setSelesai(k.id!, selesai);
    versiData.value++;
  }

  @override
  Future<void> hapus(int id) async {
    await _kegiatan.hapus(id);
    versiData.value++;
  }
}

class SqliteKegiatanRepository implements KegiatanRepository {
  SqliteKegiatanRepository({DbHelper? db}) : _db = db ?? DbHelper();
  final DbHelper _db;

  @override
  Future<List<Kegiatan>> pada(String tanggal, {String? q}) =>
      _db.pada(tanggal, q: q);

  @override
  Future<Ringkasan> ringkasan(String tanggal) => _db.ringkasan(tanggal);

  @override
  Future<LaporanHarian> laporanHarian(String tanggal) =>
      _db.laporanHarian(tanggal);

  @override
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  ) =>
      _db.rentang(mulai, sampai);

  @override
  Future<List<Kategori>> daftarKategori() async => kategoriBawaan;

  @override
  Future<void> tambah(Kegiatan k) async {
    await _db.tambah(k);
    versiData.value++;
  }

  @override
  Future<void> ubah(Kegiatan k) async {
    await _db.ubah(k);
    versiData.value++;
  }

  @override
  Future<void> setSelesai(Kegiatan k, bool selesai) async {
    await _db.setSelesai(k.id!, selesai);
    versiData.value++;
  }

  @override
  Future<void> hapus(int id) async {
    await _db.hapus(id);
    versiData.value++;
  }
}

KegiatanRepository repo = modeData == 'lokal'
    ? SqliteKegiatanRepository()
    : ApiKegiatanRepository();
