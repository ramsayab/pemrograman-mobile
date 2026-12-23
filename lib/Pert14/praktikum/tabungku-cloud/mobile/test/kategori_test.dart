import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tabungku/data/db_helper.dart';
import 'package:tabungku/data/kegiatan_repository.dart';
import 'package:tabungku/models/kategori.dart';
import 'package:tabungku/models/kegiatan.dart';
import 'package:tabungku/models/laporan.dart';
import 'package:tabungku/models/pengumuman.dart';
import 'package:tabungku/pages/form_kegiatan_page.dart';
import 'package:tabungku/services/kategori_api.dart';

class _FakeRepo implements KegiatanRepository {
  List<Kategori> kategoriList = const [
    Kategori(id: 10, nama: 'Kos'),
    Kategori(id: 11, nama: 'Transport'),
  ];
  Object? galatKategori;
  final List<Kegiatan> tersimpan = [];
  final List<Kegiatan> diubah = [];

  @override
  Future<List<Kategori>> daftarKategori() async {
    await Future<void>.delayed(Duration.zero);
    if (galatKategori != null) throw galatKategori!;
    return kategoriList;
  }

  @override
  Future<List<Pengumuman>> daftarPengumuman() async => const [];

  @override
  Future<Kegiatan> tambah(Kegiatan k) async {
    final baru = k.copyWith(id: tersimpan.length + 1);
    tersimpan.add(baru);
    return baru;
  }

  @override
  Future<Kegiatan> ubah(Kegiatan k) async {
    diubah.add(k);
    return k;
  }

  @override
  Future<Kegiatan> unggahBukti(int id, List<int> isi, String namaBerkas) async =>
      Kegiatan(id: id, judul: 'Bukti', tanggal: DateTime(2026, 12, 1));

  @override
  Future<Kegiatan> hapusBukti(int id) async =>
      Kegiatan(id: id, judul: 'Bukti', tanggal: DateTime(2026, 12, 1));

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
  Future<List<Kegiatan>> pada(String tanggal, {String? q}) async => [];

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
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  ) async =>
      [];

  @override
  Future<void> setSelesai(Kegiatan k, bool selesai) async {}

  @override
  Future<void> hapus(int id) async {}
}

void main() {
  late KegiatanRepository prevRepo;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() {
    prevRepo = repo;
  });

  tearDown(() {
    repo = prevRepo;
  });

  test('KategoriApi.daftar memetakan JSON kategori dari server', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/kategori');
      return http.Response(
        jsonEncode([
          {'id': 3, 'nama': 'Belajar'},
          {'id': 1, 'nama': 'Makan'},
        ]),
        200,
      );
    });

    final hasil = await KategoriApi(client: client).daftar();
    expect(hasil.map((e) => '${e.id}:${e.nama}').toList(), ['3:Belajar', '1:Makan']);
    client.close();
  });

  test('DbHelper mode lokal menyimpan nama dan mengisi kategoriId dari kategoriBawaan', () async {
    final factory = databaseFactoryFfi;
    final dbPath = await factory.getDatabasesPath();
    await factory.deleteDatabase('$dbPath/tabungku.db');

    final helper = DbHelper(factory: factory);
    await helper.tambah(
      Kegiatan(
        judul: 'Beli buku',
        tanggal: DateTime(2026, 12, 18),
        tipe: Tipe.pengeluaran,
        nominal: 25000,
        kategoriId: 3,
        kategori: 'Belajar',
      ),
    );

    final hasil = await helper.pada('2026-12-18');
    expect(hasil, hasLength(1));
    expect(hasil.single.kategori, 'Belajar');
    expect(hasil.single.kategoriId, 3);
  });

  testWidgets('gagal memuat kategori menampilkan tombol coba lagi lalu berhasil', (tester) async {
    final fake = _FakeRepo()..galatKategori = Exception('jaringan putus');
    repo = fake;

    await tester.pumpWidget(const MaterialApp(home: FormKegiatanPage()));
    await tester.tap(find.byType(DropdownButtonFormField<Tipe>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengeluaran').last);
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat kategori. Coba lagi'), findsOneWidget);

    fake.galatKategori = null;
    await tester.tap(find.text('Gagal memuat kategori. Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ChoiceChip, 'Kos'), findsOneWidget);
  });

  testWidgets('chip kategori berasal dari repository', (tester) async {
    final fake = _FakeRepo();
    repo = fake;

    await tester.pumpWidget(const MaterialApp(home: FormKegiatanPage()));
    await tester.tap(find.byType(DropdownButtonFormField<Tipe>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengeluaran').last);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ChoiceChip, 'Kos'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Transport'), findsOneWidget);
  });

  testWidgets('pengeluaran tanpa kategori ditolak lalu berhasil setelah memilih chip', (tester) async {
    final fake = _FakeRepo();
    repo = fake;

    await tester.pumpWidget(const MaterialApp(home: FormKegiatanPage()));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Judul kegiatan'),
      'Bayar kos',
    );
    await tester.tap(find.byType(DropdownButtonFormField<Tipe>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengeluaran').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nominal'),
      '500000',
    );
    await tester.scrollUntilVisible(
      find.text('Simpan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih kategori pengeluaran'), findsOneWidget);
    expect(fake.tersimpan, isEmpty);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Kos'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih kategori pengeluaran'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Simpan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(fake.tersimpan, hasLength(1));
    expect(fake.tersimpan.single.kategoriId, 10);
    expect(fake.tersimpan.single.kategori, 'Kos');
  });

  testWidgets('kategori nonaktif milik kegiatan lama tetap tampil terpilih', (tester) async {
    final fake = _FakeRepo();
    repo = fake;

    final lama = Kegiatan(
      id: 7,
      judul: 'Tiket konser',
      tanggal: DateTime(2026, 12, 1),
      tipe: Tipe.pengeluaran,
      nominal: 100000,
      kategoriId: 99,
      kategori: 'Hiburan Lama',
    );

    await tester.pumpWidget(MaterialApp(home: FormKegiatanPage(initial: lama)));
    await tester.pumpAndSettle();

    final chipFinder = find.widgetWithText(ChoiceChip, 'Hiburan Lama');
    expect(chipFinder, findsOneWidget);
    final chip = tester.widget<ChoiceChip>(chipFinder);
    expect(chip.selected, isTrue);

    await tester.scrollUntilVisible(
      find.text('Simpan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(fake.diubah, hasLength(1));
    expect(fake.diubah.single.kategoriId, 99);
    expect(fake.diubah.single.kategori, 'Hiburan Lama');
  });
}
