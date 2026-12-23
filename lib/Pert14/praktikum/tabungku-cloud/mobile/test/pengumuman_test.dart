import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabungku/data/kegiatan_repository.dart';
import 'package:tabungku/models/kategori.dart';
import 'package:tabungku/models/kegiatan.dart';
import 'package:tabungku/models/laporan.dart';
import 'package:tabungku/models/pengumuman.dart';
import 'package:tabungku/pages/beranda_page.dart';
import 'package:tabungku/services/pengumuman_api.dart';

class _RepoPengumuman implements KegiatanRepository {
  _RepoPengumuman(this.pengumumanList);
  final List<Pengumuman> pengumumanList;

  @override
  Future<List<Pengumuman>> daftarPengumuman() async => pengumumanList;

  @override
  Future<List<Kegiatan>> pada(String tanggal, {String? q}) async => const [];

  @override
  Future<Ringkasan> ringkasan(String tanggal) async => Ringkasan(
        tanggal: DateTime.parse(tanggal),
        jumlahKegiatan: 0,
        selesai: 0,
        pemasukan: 0,
        pengeluaran: 0,
        tabungan: 0,
      );

  @override
  Future<LaporanHarian> laporanHarian(String tanggal) async => LaporanHarian(
        tanggal: DateTime.parse(tanggal),
        jumlahKegiatan: 0,
        selesai: 0,
        pemasukan: 0,
        pengeluaran: 0,
        tabungan: 0,
        perKategori: const [],
      );

  @override
  Future<LaporanBulanan> laporanBulanan(int tahun, int bulan) async =>
      LaporanBulanan(
        tahun: tahun,
        bulan: bulan,
        jumlahKegiatan: 0,
        selesai: 0,
        pemasukan: 0,
        pengeluaran: 0,
        tabungan: 0,
        perKategori: const [],
        jumlahHari: 30,
        hariTargetTercapai: 0,
      );

  @override
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  ) async =>
      const [];

  @override
  Future<List<Kategori>> daftarKategori() async => kategoriBawaan;

  @override
  Future<Kegiatan> tambah(Kegiatan k) async => k.copyWith(id: 1);

  @override
  Future<Kegiatan> ubah(Kegiatan k) async => k;

  @override
  Future<Kegiatan> unggahBukti(int id, List<int> isi, String nama) async =>
      Kegiatan(id: id, judul: 'Uji', tanggal: DateTime(2026, 12, 23));

  @override
  Future<Kegiatan> hapusBukti(int id) async =>
      Kegiatan(id: id, judul: 'Uji', tanggal: DateTime(2026, 12, 23));

  @override
  Future<void> setSelesai(Kegiatan k, bool selesai) async {}

  @override
  Future<void> hapus(int id) async {}
}

void main() {
  late KegiatanRepository oldRepo;

  setUp(() => oldRepo = repo);
  tearDown(() => repo = oldRepo);

  test('PengumumanApi.daftar memetakan daftar pengumuman aktif', () async {
    final client = MockClient((req) async {
      expect(req.url.path, '/pengumuman');
      return http.Response(
        jsonEncode([
          {
            'id': 5,
            'judul': 'Pemeliharaan Malam Ini',
            'isi': 'Server diperbarui pukul 23.00 WIB',
            'penting': true,
            'mulai_tayang': '2026-12-22',
            'selesai_tayang': '2026-12-25',
          },
        ]),
        200,
      );
    });

    final daftar = await PengumumanApi(client: client).daftar();
    expect(daftar, hasLength(1));
    expect(daftar.single.judul, 'Pemeliharaan Malam Ini');
    expect(daftar.single.penting, isTrue);
  });

  testWidgets('banner pengumuman tampil di BerandaPage dan dapat ditutup', (tester) async {
    repo = _RepoPengumuman([
      Pengumuman(
        id: 9,
        judul: 'Info Pemeliharaan Server',
        isi: 'Sinkronisasi diperbarui pukul 23.00 WIB.',
        penting: true,
        mulaiTayang: DateTime(2026, 12, 22),
        selesaiTayang: DateTime(2026, 12, 25),
      ),
    ]);

    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: BerandaPage())));
    await tester.pumpAndSettle();

    expect(find.text('Info Pemeliharaan Server'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup pengumuman'));
    await tester.pumpAndSettle();
    expect(find.text('Info Pemeliharaan Server'), findsNothing);
  });
}
