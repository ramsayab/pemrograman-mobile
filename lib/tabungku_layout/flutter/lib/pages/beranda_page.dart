import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/kegiatan_repository.dart';
import '../models/kegiatan.dart';
import '../models/laporan.dart';
import '../utils/format.dart';
import '../state/sesi.dart';
import '../widgets/galat_view.dart';
import '../widgets/kegiatan_tile.dart';
import 'form_kegiatan_page.dart';

class _DataHari {
  const _DataHari(this.items, this.ringkasan);
  final List<Kegiatan> items;
  final Ringkasan ringkasan;
}

class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key});
  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  late Future<_DataHari> _future;
  bool _pernahMuat = false;
  String _query = '';
  Timer? _debounce;
  late final Worker _dataWatcher;
  @override
  void initState() {
    super.initState();
    _future = _ambil();
    _dataWatcher = ever<int>(versiData, (_) => _berubah());
  }

  @override
  void dispose() {
    _dataWatcher.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _berubah() => _muat();
  Future<_DataHari> _ambil() async {
    final tanggal = fmtTanggal(DateTime.now());
    final hasil = await Future.wait([
      repo.pada(tanggal, q: _query),
      repo.ringkasan(tanggal),
    ]);
    return _DataHari(hasil[0] as List<Kegiatan>, hasil[1] as Ringkasan);
  }

  void _muat() {
    if (!mounted) return;
    final future = _ambil();
    setState(() {
      _future = future;
    });
  }

  Future<void> _tarikSegarkan() async {
    final f = _ambil();
    setState(() {
      _future = f;
    });
    try {
      await f;
    } catch (_) {}
  }

  Future<void> _jalankan(Future<void> Function() aksi) async {
    try {
      await aksi();
    } catch (e) {
      if (mounted) tampilkanGalat(context, e);
    }
  }

  Future<void> _form([Kegiatan? item]) async {
    final saved = await Get.to<bool>(() => FormKegiatanPage(initial: item));
    if (saved == true) _muat();
  }

  Future<void> _hapus(Kegiatan k) async {
    await _jalankan(() => repo.hapus(k.id!));
  }

  Future<void> _centangOptimistis(Kegiatan k) async {
    final old = _future;
    setState(() {
      _future = old.then(
        (d) => _DataHari(
          d.items
              .map(
                (x) => x.id == k.id
                    ? Kegiatan.fromJson({
                        ...x.toJson(),
                        'id': x.id,
                        'selesai': !x.selesai,
                      })
                    : x,
              )
              .toList(),
          d.ringkasan,
        ),
      );
    });
    try {
      await repo.setSelesai(k, !k.selesai);
    } catch (e) {
      if (mounted) {
        setState(() => _future = old);
        tampilkanGalat(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Hari Ini'),
      actions: [
        IconButton(
          tooltip: 'Tambah kegiatan',
          onPressed: () => _form(),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    ),
    body: FutureBuilder<_DataHari>(
      future: _future,
      builder: (context, s) {
        if (s.hasError) {
          _pernahMuat = true;
          return GalatView(galat: s.error!, onCobaLagi: _muat);
        }
        if (!s.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final d = s.data!;
        _pernahMuat = true;
        return RefreshIndicator(
          onRefresh: _tarikSegarkan,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            children: [
              if (_pernahMuat && s.connectionState == ConnectionState.waiting)
                const SizedBox(
                  height: 2,
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              Text(
                'Halo, ${pengguna.value?.nama ?? 'Teman'}',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text('Ringkasan ${formatLongDate(DateTime.now())}'),
              const SizedBox(height: 16),
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Tabungan hari ini'),
                      Text(
                        formatMoney(d.ringkasan.tabungan.toDouble()),
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Pemasukan ${formatMoney(d.ringkasan.pemasukan.toDouble())}   •   Pengeluaran ${formatMoney(d.ringkasan.pengeluaran.toDouble())}',
                      ),
                      Text(
                        'Target akun: ${formatMoney((pengguna.value?.targetHarian ?? 20000).toDouble())}',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (v) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 350), () {
                    if (mounted) {
                      _query = v;
                      _muat();
                    }
                  });
                },
                decoration: const InputDecoration(
                  labelText: 'Cari judul kegiatan',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Kegiatan hari ini (${d.items.length})',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (d.items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Belum ada kegiatan. Tarik untuk memuat ulang atau tambahkan kegiatan.',
                  ),
                ),
              ...d.items.map(
                (k) => KegiatanTile(
                  item: k,
                  onToggle: () => _centangOptimistis(k),
                  onEdit: () => _form(k),
                  onDelete: () => _hapus(k),
                ),
              ),
            ],
          ),
        );
      },
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _form(),
      icon: const Icon(Icons.add),
      label: const Text('Kegiatan'),
    ),
  );
}
