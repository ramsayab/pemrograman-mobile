import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/kegiatan_repository.dart';
import '../models/kegiatan.dart';
import '../widgets/galat_view.dart';

class FormKegiatanPage extends StatefulWidget {
  const FormKegiatanPage({super.key, this.initial});
  final Kegiatan? initial;
  @override
  State<FormKegiatanPage> createState() => _FormKegiatanPageState();
}

class _FormKegiatanPageState extends State<FormKegiatanPage> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _judul, _nominal, _catatan;
  late DateTime _tanggal;
  late Tipe _tipe;
  late String _kategori;
  bool _selesai = false, _menyimpan = false;
  static const _kategoriList = [
    'Makan',
    'Transport',
    'Belajar',
    'Hiburan',
    'Lainnya',
  ];
  @override
  void initState() {
    super.initState();
    final k = widget.initial;
    _judul = TextEditingController(text: k?.judul);
    _nominal = TextEditingController(
      text: k == null || k.nominal == 0 ? '' : k.nominal.toString(),
    );
    _catatan = TextEditingController(text: k?.catatan);
    _tanggal = k?.tanggal ?? DateTime.now();
    _tipe = k?.tipe ?? Tipe.tanpa;
    _kategori = _kategoriList.contains(k?.kategori) ? k!.kategori : 'Makan';
    _selesai = k?.selesai ?? false;
  }

  @override
  void dispose() {
    _judul.dispose();
    _nominal.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_key.currentState!.validate() || _menyimpan) return;
    final k = Kegiatan(
      id: widget.initial?.id,
      judul: _judul.text.trim(),
      tanggal: _tanggal,
      selesai: _selesai,
      tipe: _tipe,
      nominal: _tipe == Tipe.tanpa
          ? 0
          : (int.tryParse(_nominal.text.replaceAll('.', '')) ?? 0),
      kategori: _tipe == Tipe.pengeluaran ? _kategori : '-',
      catatan: _catatan.text.trim().isEmpty ? null : _catatan.text.trim(),
    );
    setState(() => _menyimpan = true);
    try {
      if (widget.initial == null) {
        await repo.tambah(k);
      } else {
        await repo.ubah(k);
      }
      if (mounted) Get.back<bool>(result: true);
    } catch (e) {
      if (mounted) tampilkanGalat(context, e);
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.initial == null ? 'Tambah kegiatan' : 'Ubah kegiatan'),
    ),
    body: Form(
      key: _key,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextFormField(
            controller: _judul,
            decoration: const InputDecoration(
              labelText: 'Judul kegiatan',
              border: OutlineInputBorder(),
            ),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Judul wajib diisi' : null,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<Tipe>(
            initialValue: _tipe,
            decoration: const InputDecoration(labelText: 'Jenis transaksi'),
            items: Tipe.values
                .map(
                  (e) => DropdownMenuItem(
                    value: e,
                    child: Text(switch (e) {
                      Tipe.tanpa => 'Tanpa transaksi',
                      Tipe.pemasukan => 'Pemasukan',
                      Tipe.pengeluaran => 'Pengeluaran',
                    }),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _tipe = v!),
          ),
          if (_tipe == Tipe.pengeluaran) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _kategori,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: _kategoriList
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setState(() => _kategori = v!),
            ),
          ],
          if (_tipe != Tipe.tanpa) ...[
            const SizedBox(height: 14),
            TextFormField(
              controller: _nominal,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal',
                prefixText: 'Rp ',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  _tipe != Tipe.tanpa &&
                      (int.tryParse((v ?? '').replaceAll('.', '')) ?? 0) <= 0
                  ? 'Nominal harus lebih dari 0'
                  : null,
            ),
          ],
          const SizedBox(height: 14),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Tanggal'),
            subtitle: Text(
              '${_tanggal.day}/${_tanggal.month}/${_tanggal.year}',
            ),
            trailing: IconButton(
              icon: const Icon(Icons.calendar_month),
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2035),
                  initialDate: _tanggal,
                );
                if (d != null) setState(() => _tanggal = d);
              },
            ),
          ),
          TextFormField(
            controller: _catatan,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Catatan (opsional)',
              border: OutlineInputBorder(),
            ),
          ),
          if (widget.initial != null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Selesai'),
              value: _selesai,
              onChanged: (v) => setState(() => _selesai = v),
            ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _menyimpan ? null : _simpan,
            icon: _menyimpan
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
            label: Text(_menyimpan ? 'Menyimpan…' : 'Simpan'),
          ),
        ],
      ),
    ),
  );
}
