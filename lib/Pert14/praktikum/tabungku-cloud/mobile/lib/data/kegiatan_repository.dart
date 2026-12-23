import 'package:flutter/foundation.dart';

import '../config/api_config.dart';
import '../models/kategori.dart';
import '../models/kegiatan.dart';
import '../models/laporan.dart';
import '../models/pengumuman.dart';
import '../services/api_exception.dart';
import '../services/kategori_api.dart';
import '../services/kegiatan_api.dart';
import '../services/laporan_api.dart';
import '../services/pengumuman_api.dart';
import '../state/sesi.dart';
import '../utils/format.dart';
import 'db_helper.dart';

/// Bumped only after a successful mutation; screens subscribe to reload.
final versiData = ValueNotifier<int>(0);

abstract class KegiatanRepository {
  Future<List<Kegiatan>> pada(String tanggal, {String? q});
  Future<Ringkasan> ringkasan(String tanggal);
  Future<LaporanHarian> laporanHarian(String tanggal);
  Future<LaporanBulanan> laporanBulanan(int tahun, int bulan);
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  );
  Future<List<Kategori>> daftarKategori();
  Future<List<Pengumuman>> daftarPengumuman();
  Future<Kegiatan> tambah(Kegiatan k);
  Future<Kegiatan> ubah(Kegiatan k);
  Future<Kegiatan> unggahBukti(int id, List<int> isi, String namaBerkas);
  Future<Kegiatan> hapusBukti(int id);
  Future<void> setSelesai(Kegiatan k, bool selesai);
  Future<void> hapus(int id);
}

class ApiKegiatanRepository implements KegiatanRepository {
  ApiKegiatanRepository({
    KegiatanApi? kegiatan,
    LaporanApi? laporan,
    KategoriApi? kategori,
    PengumumanApi? pengumuman,
  })  : _kegiatan = kegiatan ?? KegiatanApi(),
        _laporan = laporan ?? LaporanApi(),
        _kategori = kategori ?? KategoriApi(),
        _pengumuman = pengumuman ?? PengumumanApi();

  final KegiatanApi _kegiatan;
  final LaporanApi _laporan;
  final KategoriApi _kategori;
  final PengumumanApi _pengumuman;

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
  Future<LaporanBulanan> laporanBulanan(int tahun, int bulan) =>
      _laporan.bulanan(tahun, bulan);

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
  Future<List<Pengumuman>> daftarPengumuman() => _pengumuman.daftar();

  @override
  Future<Kegiatan> tambah(Kegiatan k) async {
    final hasil = await _kegiatan.tambah(k);
    versiData.value++;
    return hasil;
  }

  @override
  Future<Kegiatan> ubah(Kegiatan k) async {
    final hasil = await _kegiatan.ubah(k.id!, k);
    versiData.value++;
    return hasil;
  }

  @override
  Future<Kegiatan> unggahBukti(int id, List<int> isi, String namaBerkas) async {
    final hasil = await _kegiatan.unggahBukti(id, isi, namaBerkas);
    versiData.value++;
    return hasil;
  }

  @override
  Future<Kegiatan> hapusBukti(int id) async {
    final hasil = await _kegiatan.hapusBukti(id);
    versiData.value++;
    return hasil;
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
  Future<LaporanBulanan> laporanBulanan(int tahun, int bulan) async {
    final jumlahHari = DateTime(tahun, bulan + 1, 0).day;
    final mulai = DateTime(tahun, bulan, 1);
    final sampai = DateTime(tahun, bulan, jumlahHari);
    final harian = await _db.rentang(mulai, sampai);
    var totalKegiatan = 0;
    var selesai = 0;
    var pemasukan = 0;
    var pengeluaran = 0;
    var tercapai = 0;
    final target = pengguna.value?.targetHarian ?? 20000;
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    final perKat = <String, int>{};

    for (final entry in harian) {
      totalKegiatan += entry.value.jumlahKegiatan;
      selesai += entry.value.selesai;
      pemasukan += entry.value.pemasukan;
      pengeluaran += entry.value.pengeluaran;
      if (!entry.key.isAfter(hariIni) && entry.value.tabungan >= target) {
        tercapai++;
      }
      final items = await _db.pada(fmtTanggal(entry.key));
      for (final item in items.where((k) => k.tipe == Tipe.pengeluaran)) {
        perKat[item.kategori] = (perKat[item.kategori] ?? 0) + item.nominal;
      }
    }

    return LaporanBulanan(
      tahun: tahun,
      bulan: bulan,
      jumlahKegiatan: totalKegiatan,
      selesai: selesai,
      pemasukan: pemasukan,
      pengeluaran: pengeluaran,
      tabungan: pemasukan - pengeluaran,
      perKategori: perKat.entries
          .map((e) => TotalKategori(kategori: e.key, total: e.value))
          .toList(),
      jumlahHari: jumlahHari,
      hariTargetTercapai: tercapai,
    );
  }

  @override
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  ) =>
      _db.rentang(mulai, sampai);

  @override
  Future<List<Kategori>> daftarKategori() async => kategoriBawaan;

  @override
  Future<List<Pengumuman>> daftarPengumuman() async => const [];

  @override
  Future<Kegiatan> tambah(Kegiatan k) async {
    final id = await _db.tambah(k);
    versiData.value++;
    return k.copyWith(id: id);
  }

  @override
  Future<Kegiatan> ubah(Kegiatan k) async {
    await _db.ubah(k);
    versiData.value++;
    return k;
  }

  @override
  Future<Kegiatan> unggahBukti(int id, List<int> isi, String namaBerkas) =>
      Future.error(
        const ApiException('Bukti struk hanya tersedia saat memakai server'),
      );

  @override
  Future<Kegiatan> hapusBukti(int id) =>
      Future.error(
        const ApiException('Bukti struk hanya tersedia saat memakai server'),
      );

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
