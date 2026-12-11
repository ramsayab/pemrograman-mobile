import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../config/api_config.dart';
import '../state/sesi.dart';
import '../services/auth_api.dart';
import '../utils/format.dart';

class PengaturanPage extends StatefulWidget {
  const PengaturanPage({super.key});

  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  bool _menyimpanTarget = false;
  double? _draftTarget;

  Future<void> _simpanTarget(double nilai) async {
    if (_menyimpanTarget) return;
    setState(() => _menyimpanTarget = true);
    try {
      await AuthApi().ubahTarget(nilai.round());
      _draftTarget = null;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Target harian tersimpan di akun')),
        );
      }
    } catch (e) {
      _draftTarget = null;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Target tidak tersimpan. Nilai dikembalikan. $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _menyimpanTarget = false);
    }
  }

  Future<void> _keluar() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Sesi login di perangkat ini akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (konfirmasi != true) return;
    await hapusSesi();
    if (mounted) {
      Get.offAllNamed('/');
    }
  }

  Future<void> _ubahAlamatApi() async {
    final controller = TextEditingController(text: apiUrl);
    final formKey = GlobalKey<FormState>();
    final url = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alamat API'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'URL API',
              hintText: 'http://192.168.1.10:8000',
            ),
            validator: (value) {
              if (value == null || !urlApiValid(value.trim())) {
                return 'Masukkan URL http:// atau https:// yang valid';
              }
              return null;
            },
            onFieldSubmitted: (_) {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, controller.text.trim());
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, controller.text.trim());
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (url == null) return;
    await simpanApiUrl(url);
    if (mounted) setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alamat API berhasil disimpan')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          Obx(() {
            final akun = pengguna.value;
            return Card(
              margin: const EdgeInsets.all(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Akun'),
                    const SizedBox(height: 8),
                    Text(akun?.nama ?? '-'),
                    Text(akun?.email ?? '-'),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: akun == null ? null : _keluar,
                      icon: const Icon(Icons.logout),
                      label: const Text('Keluar'),
                    ),
                  ],
                ),
              ),
            );
          }),
          Obx(() {
            final akun = pengguna.value;
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Target tabungan harian: ${formatMoney((_draftTarget ?? (akun?.targetHarian ?? 20000).toDouble()))}',
                    ),
                    Slider(
                      min: 0,
                      max: 10000000,
                      divisions: 1000,
                      value:
                          (_draftTarget ??
                                  (akun?.targetHarian ?? 20000).toDouble())
                              .clamp(0, 10000000),
                      label: formatMoney(
                        _draftTarget ??
                            (akun?.targetHarian ?? 20000).toDouble(),
                      ),
                      onChanged: akun == null || _menyimpanTarget
                          ? null
                          : (v) => setState(() => _draftTarget = v),
                      onChangeEnd: akun == null || _menyimpanTarget
                          ? null
                          : _simpanTarget,
                    ),
                    if (_menyimpanTarget) const LinearProgressIndicator(),
                  ],
                ),
              ),
            );
          }),
          ListTile(
            leading: const Icon(Icons.cloud_outlined),
            title: const Text('Alamat API'),
            subtitle: Text(apiUrl),
            trailing: const Icon(Icons.edit),
            onTap: _ubahAlamatApi,
          ),
        ],
      ),
    );
  }
}
