import 'package:flutter/material.dart';

import '../services/api_exception.dart';

class GalatView extends StatelessWidget {
  const GalatView({super.key, required this.galat, required this.onCobaLagi});
  final Object galat;
  final VoidCallback onCobaLagi;
  @override
  Widget build(BuildContext context) {
    final server = galat is ApiException;
    final pesan = server
        ? (galat as ApiException).pesan
        : 'Tidak dapat terhubung ke server. Periksa koneksi dan coba lagi.';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(server ? Icons.error_outline : Icons.cloud_off, size: 56),
            const SizedBox(height: 12),
            Text(pesan, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCobaLagi,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

void tampilkanGalat(BuildContext context, Object e) {
  final pesan = e is ApiException
      ? e.pesan
      : 'Operasi gagal. Periksa koneksi lalu coba lagi.';
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
}
