import 'package:flutter/material.dart';

import '../data/kegiatan_repository.dart';
import '../models/kategori.dart';
import '../models/kegiatan.dart';
import '../widgets/bukti_struk.dart';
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
  Future<List<Kategori>>? _daftarKategori;
  Kategori? _kategori;
  String? _galatKategori;
  FotoBaru? _fotoBaru;
  bool _hapusFotoLama = false;
  bool _selesai = false;
  bool _menyimpan = false;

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
    _selesai = k?.selesai ?? false;
    if (k != null && k.tipe == Tipe.pengeluaran && k.kategoriId != null) {
      _kategori = Kategori(id: k.kategoriId!, nama: k.kategori);
    }
    if (_tipe == Tipe.pengeluaran) {
      _daftarKategori = _ambilKategori();
    }
  }

  Future<List<Kategori>> _ambilKategori() {
    final future = repo.daftarKategori();
    // Hindari unhandled async error bila Future gagal sebelum FutureBuilder terpasang.
    future.then<void>((_) {}, onError: (_) {});
    return future;
  }

  void _muatKategori() {
    setState(() {
      _daftarKategori = _ambilKategori();
    });
  }

  @override
  void dispose() {
    _judul.dispose();
    _nominal.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final formValid = _key.currentState!.validate();
    final perluKategori = _tipe == Tipe.pengeluaran && _kategori == null;
    if (perluKategori) {
      setState(() => _galatKategori = 'Pilih kategori pengeluaran');
    } else if (_galatKategori != null) {
      setState(() => _galatKategori = null);
    }
    if (!formValid || perluKategori || _menyimpan) return;

    final adaUang = _tipe != Tipe.tanpa;
    final k = Kegiatan(
      id: widget.initial?.id,
      judul: _judul.text.trim(),
      tanggal: _tanggal,
      selesai: _selesai,
      tipe: _tipe,
      nominal: !adaUang
          ? 0
          : (int.tryParse(_nominal.text.replaceAll('.', '')) ?? 0),
      kategoriId: _tipe == Tipe.pengeluaran ? _kategori!.id : null,
      kategori: _tipe == Tipe.pengeluaran ? _kategori!.nama : '-',
      catatan: _catatan.text.trim().isEmpty ? null : _catatan.text.trim(),
      bukti: widget.initial?.bukti,
    );

    setState(() => _menyimpan = true);
    final Kegiatan tersimpan;
    try {
      tersimpan =
          widget.initial == null ? await repo.tambah(k) : await repo.ubah(k);
    } catch (e) {
      if (mounted) {
        tampilkanGalat(context, e);
        setState(() => _menyimpan = false);
      }
      return;
    }

    // Foto diunggah SETELAH kegiatan tersimpan karena butuh id kegiatan.
    try {
      final foto = _fotoBaru;
      if (adaUang && foto != null) {
        await repo.unggahBukti(tersimpan.id!, foto.isi, foto.nama);
      } else if ((_hapusFotoLama || !adaUang) &&
          widget.initial?.bukti != null) {
        await repo.hapusBukti(tersimpan.id!);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kegiatan tersimpan, foto gagal diproses: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(
            widget.initial == null ? 'Tambah kegiatan' : 'Ubah kegiatan',
          ),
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
                onChanged: (v) => setState(() {
                  _tipe = v!;
                  if (_tipe == Tipe.pengeluaran) {
                    _daftarKategori ??= _ambilKategori();
                  } else {
                    _galatKategori = null;
                  }
                }),
              ),
              if (_tipe == Tipe.pengeluaran) ...[
                const SizedBox(height: 14),
                Text(
                  'Kategori',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                FutureBuilder<List<Kategori>>(
                  future: _daftarKategori,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return TextButton.icon(
                        onPressed: _muatKategori,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Gagal memuat kategori. Coba lagi'),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const LinearProgressIndicator();
                    }
                    final daftar = [...snapshot.data!];
                    final dipilih = _kategori;
                    if (dipilih != null &&
                        !daftar.any((c) => c.id == dipilih.id)) {
                      daftar.add(dipilih);
                    }
                    return Wrap(
                      spacing: 8,
                      children: [
                        for (final c in daftar)
                          ChoiceChip(
                            label: Text(c.nama),
                            selected: _kategori?.id == c.id,
                            onSelected: (_) => setState(() {
                              _kategori = c;
                              _galatKategori = null;
                            }),
                          ),
                      ],
                    );
                  },
                ),
                if (_galatKategori != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _galatKategori!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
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
                  validator: (v) => _tipe != Tipe.tanpa &&
                          (int.tryParse((v ?? '').replaceAll('.', '')) ?? 0) <=
                              0
                      ? 'Nominal harus lebih dari 0'
                      : null,
                ),
                const SizedBox(height: 14),
                BuktiStrukField(
                  fotoBaru: _fotoBaru,
                  urlLama: widget.initial?.buktiUrl,
                  hapusLama: _hapusFotoLama,
                  onPilih: (foto) => setState(() {
                    _fotoBaru = foto;
                    _hapusFotoLama = false;
                  }),
                  onHapus: () => setState(() {
                    _fotoBaru = null;
                    _hapusFotoLama = true;
                  }),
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
