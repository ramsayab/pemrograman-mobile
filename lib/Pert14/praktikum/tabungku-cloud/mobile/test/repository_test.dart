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
import 'package:tabungku/pages/laporan_page.dart';
import 'package:tabungku/widgets/kegiatan_tile.dart';
import 'package:tabungku/services/cache_client.dart';
import 'package:tabungku/services/kegiatan_api.dart';
import 'package:tabungku/services/token_storage.dart';
import 'package:tabungku/data/cache_store.dart';
import 'package:tabungku/models/pengguna.dart';
import 'package:tabungku/state/sesi.dart';
import 'package:tabungku/state/offline_state.dart';

class FakeRepository implements KegiatanRepository {
  List<Kegiatan> daftar=[]; Object? galat; int jumlahPanggil=0;
  @override Future<List<Kegiatan>> pada(String tanggal,{String? q}) async {jumlahPanggil++;if(galat!=null)throw galat!;return q==null?daftar:daftar.where((k)=>k.judul.toLowerCase().contains(q.toLowerCase())).toList();}
  @override Future<Ringkasan> ringkasan(String tanggal) async=>Ringkasan(tanggal:DateTime.parse(tanggal),jumlahKegiatan:daftar.length,selesai:0,pemasukan:0,pengeluaran:0,tabungan:0);
  @override Future<LaporanHarian> laporanHarian(String tanggal) async=>LaporanHarian(tanggal:DateTime.parse(tanggal),jumlahKegiatan:0,selesai:0,pemasukan:0,pengeluaran:0,tabungan:0,perKategori:const[]);
  @override Future<LaporanBulanan> laporanBulanan(int tahun,int bulan) async=>LaporanBulanan(tahun:tahun,bulan:bulan,jumlahKegiatan:12,selesai:9,pemasukan:350000,pengeluaran:150000,tabungan:200000,perKategori:const[],jumlahHari:30,hariTargetTercapai:6);
  @override Future<List<MapEntry<DateTime,Ringkasan>>> rentang(DateTime a,DateTime b) async=>[];
  @override Future<List<Kategori>> daftarKategori() async => kategoriBawaan;
  @override Future<List<Pengumuman>> daftarPengumuman() async => const [];
  @override Future<Kegiatan> tambah(Kegiatan k) async {final baru=k.copyWith(id:daftar.length+1);daftar=[...daftar,baru];versiData.value++;return baru;}
  @override Future<Kegiatan> ubah(Kegiatan k) async {versiData.value++;return k;}
  @override Future<Kegiatan> unggahBukti(int id,List<int> isi,String nama) async {versiData.value++;return _kegiatan(id:id);}
  @override Future<Kegiatan> hapusBukti(int id) async {versiData.value++;return _kegiatan(id:id);}
  @override Future<void> setSelesai(Kegiatan k,bool selesai) async {versiData.value++;}
  @override Future<void> hapus(int id) async {daftar.removeWhere((k)=>k.id==id);versiData.value++;}
}

Widget _app()=>const MaterialApp(home:Scaffold(body:BerandaPage()));
Kegiatan _kegiatan({int id=1,String judul='Belajar Flutter'})=>Kegiatan(id:id,judul:judul,tanggal:DateTime.now(),tipe:Tipe.tanpa);

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  late KegiatanRepository previous;
  late CacheStore oldCacheStore;
  late TokenStorage oldTokenStorage;
  setUp(() {previous=repo;oldCacheStore=cacheStore;oldTokenStorage=penyimpanToken;statusOffline.value=null;});
  tearDown(() {repo=previous;cacheStore=oldCacheStore;penyimpanToken=oldTokenStorage;});

  testWidgets('galat, coba lagi, lalu data tampil',(tester)async{
    final fake=FakeRepository()..galat=Exception('server mati');repo=fake;
    await tester.pumpWidget(_app());await tester.pumpAndSettle();
    expect(find.text('Coba lagi'),findsOneWidget);
    fake.galat=null;fake.daftar=[_kegiatan()];await tester.tap(find.text('Coba lagi'));await tester.pumpAndSettle();
    expect(find.text('Belajar Flutter'),findsOneWidget);
  });

  testWidgets('menampilkan kegiatan dari repository palsu',(tester)async{
    final fake=FakeRepository()..daftar=[_kegiatan()];repo=fake;
    await tester.pumpWidget(_app());await tester.pumpAndSettle();
    expect(find.descendant(of:find.byType(KegiatanTile),matching:find.text('Belajar Flutter')),findsOneWidget);
  });

  testWidgets('hapus meminta muat ulang dari repository',(tester)async{
    final fake=FakeRepository()..daftar=[_kegiatan()];repo=fake;
    await tester.pumpWidget(_app());await tester.pumpAndSettle();final calls=fake.jumlahPanggil;
    await tester.tap(find.byType(PopupMenuButton<String>));await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));await tester.pumpAndSettle();
    expect(fake.jumlahPanggil,greaterThan(calls));
  });

  group('CacheClient network first',(){
    final uri=Uri.parse('https://api.test/kegiatan?tanggal=2026-11-30');
    test('online menyimpan cache dan offline memakai cache',()async{
      final store=MemoryCacheStore();var online=true;
      final client=CacheClient(MockClient((_)async{if(!online)throw Exception('offline');return http.Response('{"ok":true}',200);}),store:store,accountId:()=>7);
      expect((await client.get(uri)).statusCode,200);expect(store.panjang,1);
      online=false;final response=await client.get(uri);
      expect(response.body,'{"ok":true}');expect(response.statusCode,200);expect(statusOffline.value,isNotNull);client.close();
    });
    test('offline tanpa cache gagal dan POST tidak disimpan',()async{
      final store=MemoryCacheStore();final client=CacheClient(MockClient((_)async=>throw Exception('offline')),store:store,accountId:()=>2);
      await expectLater(client.get(uri),throwsException);await expectLater(client.post(uri),throwsException);
      expect(store.panjang,0);client.close();
    });
    test('akun lain tidak membaca cache akun sebelumnya dan keluar hapus cache',()async{
      final store=MemoryCacheStore();var id=1;var online=true;
      final client=CacheClient(MockClient((_)async{if(!online)throw Exception('offline');return http.Response('akun-$id',200);}),store:store,accountId:()=>id);
      await client.get(uri);id=2;online=false;await expectLater(client.get(uri),throwsException);
      cacheStore=store;penyimpanToken=MemoryTokenStorage();
      await simpanSesi('access','refresh',const Pengguna(id:2,nama:'Dua',email:'dua@test.id',targetHarian:100));
      await store.tulis('2|$uri','{}',DateTime.now());
      await hapusSesi();expect(store.panjang,0);client.close();
    });
  });

  test('API repository menaikkan versiData setelah tambah sukses',()async{
    final client=MockClient((_)async=>http.Response('{"id":8,"judul":"Baca","tanggal":"2026-11-30","selesai":false,"tipe":"tanpa","nominal":0,"kategori":"-"}',201));
    final api=KegiatanApi(client:client);final before=versiData.value;
    await ApiKegiatanRepository(kegiatan:api).tambah(Kegiatan(judul:'Baca',tanggal:DateTime(2026,11,30)));
    expect(versiData.value,before+1);
  });

  testWidgets('LaporanPage menampilkan kartu Bulan ini dan progress target harian',(tester)async{
    repo=FakeRepository();
    await tester.pumpWidget(const MaterialApp(home:LaporanPage()));
    await tester.pumpAndSettle();
    expect(find.text('Bulan ini'),findsOneWidget);
    expect(find.textContaining('Total 12 kegiatan'),findsOneWidget);
    expect(find.text('Target harian tercapai 6 dari 30 hari'),findsOneWidget);
    expect(find.byType(LinearProgressIndicator),findsOneWidget);
  });
}
