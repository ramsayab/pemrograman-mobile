import 'package:flutter/material.dart';

import '../services/graphql_service.dart';

class GraphqlPage extends StatefulWidget {
  const GraphqlPage({super.key});

  @override
  State<GraphqlPage> createState() => _GraphqlPageState();
}

class _GraphqlPageState extends State<GraphqlPage> {
  final _controller = TextEditingController();
  late Future<List<Map<String, dynamic>>> _catatan;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _catatan = ambilCatatan();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _muatUlang() async {
    setState(() => _catatan = ambilCatatan());
  }

  Future<void> _tambah() async {
    final isi = _controller.text.trim();
    if (isi.isEmpty || _menyimpan) return;
    setState(() => _menyimpan = true);
    try {
      await tambahCatatan(isi);
      _controller.clear();
      if (mounted) {
        setState(() => _catatan = ambilCatatan());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan tersimpan melalui GraphQL')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contoh GraphQL'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _muatUlang,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Query mengambil daftar catatan. Mutation menyimpan catatan ke MySQL.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            maxLength: 255,
            decoration: const InputDecoration(
              labelText: 'Catatan',
              hintText: 'Contoh: Mulai menabung hari ini',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _tambah(),
          ),
          FilledButton.icon(
            onPressed: _menyimpan ? null : _tambah,
            icon: _menyimpan
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send),
            label: const Text('Simpan dengan mutation'),
          ),
          const SizedBox(height: 24),
          Text(
            'Daftar catatan (query)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _catatan,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return ListTile(title: Text('Gagal memuat: ${snapshot.error}'));
              }
              final rows = snapshot.data ?? [];
              if (rows.isEmpty) {
                return const ListTile(title: Text('Belum ada catatan'));
              }
              return Column(
                children: rows
                    .map(
                      (row) => ListTile(
                        leading: CircleAvatar(child: Text('${row['id']}')),
                        title: Text(row['isi'] as String),
                        subtitle: Text(row['dibuatPada'] as String),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
