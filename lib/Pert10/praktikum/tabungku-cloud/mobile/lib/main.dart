import 'package:flutter/material.dart';

import 'config/api_config.dart';
import 'models/pengguna.dart';
import 'pages/login_page.dart';
import 'pages/pengaturan_page.dart';
import 'pages/register_page.dart';
import 'pages/status_server_page.dart';
import 'state/sesi.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await muatApiUrl();
  await muatSesi();
  runApp(const TabungKuApp());
}

class TabungKuApp extends StatelessWidget {
  const TabungKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TabungKu',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      initialRoute: '/',
      routes: {
        '/': (context) => ValueListenableBuilder<Pengguna?>(
              valueListenable: pengguna,
              builder: (context, akun, _) => akun == null
                  ? const LoginPage()
                  : const ShellPage(),
            ),
        '/daftar': (context) => const RegisterPage(),
        '/status': (context) => const StatusServerPage(),
        '/pengaturan': (context) => const PengaturanPage(),
      },
    );
  }
}

class ShellPage extends StatelessWidget {
  const ShellPage({super.key});

  String _inisial(String nama) {
    final bagian = nama.trim().split(RegExp(r'\s+')).where((kata) => kata.isNotEmpty).toList();
    if (bagian.isEmpty) return '?';
    if (bagian.length == 1) {
      final panjang = bagian.first.length >= 2 ? 2 : 1;
      return bagian.first.substring(0, panjang).toUpperCase();
    }
    return '${bagian.first[0]}${bagian[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              child: Text(_inisial(pengguna.value?.nama ?? '')),
            ),
            const SizedBox(width: 10),
            const Text('Hari Ini'),
          ],
        ),
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.waving_hand_outlined),
            title: Text('Halo, ${pengguna.value?.nama ?? ''}'),
            subtitle: const Text('Sesi Anda sudah aktif.'),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_outlined),
            title: const Text('Status server'),
            subtitle: const Text('Periksa koneksi ke TabungKu API'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, '/status'),
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Pengaturan'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, '/pengaturan'),
          ),
        ],
      ),
    );
  }
}
