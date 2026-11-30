import 'package:flutter/material.dart';
import 'pages/beranda_page.dart';
import 'pages/laporan_page.dart';
import 'services/cache_client.dart';
import 'state/offline_state.dart';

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

class ShellPage extends StatefulWidget {
  const ShellPage({super.key});
  @override State<ShellPage> createState()=>_ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _index=0;
  static const _pages=[BerandaPage(),LaporanPage(),PengaturanPage()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children:[
        ValueListenableBuilder<DateTime?>(valueListenable:statusOffline,builder:(context,waktu,_)=>waktu==null?const SizedBox.shrink():Material(color:Colors.orange.shade100,child:Padding(padding:const EdgeInsets.symmetric(horizontal:14,vertical:9),child:Row(children:[const Icon(Icons.cloud_off_outlined,size:18),const SizedBox(width:8),Expanded(child:Text('Offline: menampilkan data tersimpan (terakhir diperbarui pukul ${waktu.hour.toString().padLeft(2,'0')}:${waktu.minute.toString().padLeft(2,'0')})',style:const TextStyle(fontSize:12)))])))),
        Expanded(child:IndexedStack(index:_index,children:_pages)),
      ]),
      bottomNavigationBar:NavigationBar(selectedIndex:_index,onDestinationSelected:(i)=>setState(()=>_index=i),destinations:const[
        NavigationDestination(icon:Icon(Icons.today_outlined),selectedIcon:Icon(Icons.today),label:'Hari Ini'),
        NavigationDestination(icon:Icon(Icons.bar_chart_outlined),selectedIcon:Icon(Icons.bar_chart),label:'Laporan'),
        NavigationDestination(icon:Icon(Icons.settings_outlined),selectedIcon:Icon(Icons.settings),label:'Pengaturan'),
      ]),
    );
  }
}
