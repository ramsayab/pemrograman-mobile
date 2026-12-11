import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/kegiatan_repository.dart';
import '../models/laporan.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';

class _DataLaporan {
  const _DataLaporan(
    this.harian,
    this.harian7,
    this.parallelMs,
    this.sequentialMs,
  );
  final LaporanHarian harian;
  final List<MapEntry<DateTime, Ringkasan>> harian7;
  final int parallelMs, sequentialMs;
}

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});
  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  DateTime _tanggal = DateTime.now();
  late Future<_DataLaporan> _future;
  bool _first = true;
  late final Worker _dataWatcher;
  @override
  void initState() {
    super.initState();
    _future = _ambil();
    _dataWatcher = ever<int>(versiData, (_) => _muat());
  }

  @override
  void dispose() {
    _dataWatcher.dispose();
    super.dispose();
  }

  Future<_DataLaporan> _ambil() async {
    final basis = _tanggal;
    final awal = DateTime(basis.year, basis.month, basis.day - 6);
    final swLama = Stopwatch()..start();
    await repo.laporanHarian(fmtTanggal(basis));
    await repo.rentang(awal, basis);
    swLama.stop();
    final sw = Stopwatch()..start();
    final hasil = await Future.wait([
      repo.laporanHarian(fmtTanggal(basis)),
      repo.rentang(awal, basis),
    ]);
    sw.stop();
    return _DataLaporan(
      hasil[0] as LaporanHarian,
      (hasil[1] as List<MapEntry<DateTime, Ringkasan>>).reversed.toList(),
      sw.elapsedMilliseconds,
      swLama.elapsedMilliseconds,
    );
  }

  void _muat() {
    if (!mounted) return;
    final future = _ambil();
    setState(() {
      _future = future;
    });
  }

  Future<void> _refresh() async {
    final f = _ambil();
    setState(() {
      _future = f;
    });
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Laporan')),
    body: FutureBuilder<_DataLaporan>(
      future: _future,
      builder: (context, s) {
        if (s.hasError) return GalatView(galat: s.error!, onCobaLagi: _muat);
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final d = s.data!;
        _first = false;
        final r = d.harian;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(18),
            children: [
              if (!_first && s.connectionState == ConnectionState.waiting)
                const LinearProgressIndicator(minHeight: 2),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tanggal laporan'),
                subtitle: Text(formatLongDate(_tanggal)),
                trailing: IconButton(
                  icon: const Icon(Icons.calendar_month),
                  onPressed: () async {
                    final v = await showDatePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                      initialDate: _tanggal,
                    );
                    if (v != null) setState(() => _tanggal = v);
                  },
                ),
              ),
              _metric(
                context,
                'Kegiatan',
                '${r.jumlahKegiatan}',
                Icons.checklist,
              ),
              _metric(
                context,
                'Pemasukan',
                formatMoney(r.pemasukan.toDouble()),
                Icons.trending_up,
              ),
              _metric(
                context,
                'Pengeluaran',
                formatMoney(r.pengeluaran.toDouble()),
                Icons.trending_down,
              ),
              _metric(
                context,
                'Tabungan bersih',
                formatMoney(r.tabungan.toDouble()),
                Icons.savings,
              ),
              const SizedBox(height: 16),
              Text(
                'Pengeluaran per kategori',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (r.perKategori.isEmpty)
                const ListTile(title: Text('Belum ada pengeluaran')),
              ...r.perKategori.map(
                (x) => ListTile(
                  leading: const Icon(Icons.circle, size: 12),
                  title: Text(x.kategori),
                  trailing: Text(formatMoney(x.total.toDouble())),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Tren 7 hari terakhir',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              ...d.harian7.map(
                (e) => ListTile(
                  title: Text(formatDate(e.key)),
                  subtitle: Text('${e.value.jumlahKegiatan} kegiatan'),
                  trailing: Text(formatMoney(e.value.tabungan.toDouble())),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Stopwatch: Future.wait ${d.parallelMs} ms • berurutan ${d.sequentialMs} ms',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
  Widget _metric(BuildContext c, String label, String value, IconData icon) =>
      Card(
        child: ListTile(
          leading: Icon(icon, color: Theme.of(c).colorScheme.primary),
          title: Text(label),
          trailing: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      );
}
