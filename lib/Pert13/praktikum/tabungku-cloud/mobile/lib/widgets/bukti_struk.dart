import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class FotoBaru {
  const FotoBaru(this.isi, this.nama);

  final List<int> isi;
  final String nama;
}

class BuktiStrukField extends StatelessWidget {
  const BuktiStrukField({
    super.key,
    required this.fotoBaru,
    required this.urlLama,
    required this.hapusLama,
    required this.onPilih,
    required this.onHapus,
  });

  final FotoBaru? fotoBaru;
  final String? urlLama;
  final bool hapusLama;
  final ValueChanged<FotoBaru> onPilih;
  final VoidCallback onHapus;

  bool get _adaFoto => fotoBaru != null || (urlLama != null && !hapusLama);

  Future<void> _ambil(BuildContext context, ImageSource sumber) async {
    try {
      // Diperkecil di HP agar unggahan cepat dan di bawah batas 2 MB server.
      final f = await ImagePicker().pickImage(
        source: sumber,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (f == null) return; // pengguna membatalkan
      onPilih(FotoBaru(await f.readAsBytes(), f.name));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka kamera/galeri')),
      );
    }
  }

  void _bukaLayarPenuh(BuildContext context) {
    final Widget gambar = fotoBaru != null
        ? Image.memory(Uint8List.fromList(fotoBaru!.isi))
        : Image.network(urlLama!);

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Bukti struk')),
          backgroundColor: Colors.black,
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4,
              child: gambar,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baru = fotoBaru;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bukti struk (opsional)',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        if (_adaFoto) ...[
          GestureDetector(
            onTap: () => _bukaLayarPenuh(context),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 180,
                width: double.infinity,
                child: baru != null
                    ? Image.memory(
                        Uint8List.fromList(baru.isi),
                        fit: BoxFit.cover,
                      )
                    : Image.network(
                        urlLama!,
                        fit: BoxFit.cover,
                        loadingBuilder: (_, child, progress) =>
                            progress == null
                                ? child
                                : const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                        errorBuilder: (_, _, _) => const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.broken_image_outlined),
                              SizedBox(height: 4),
                              Text('Gagal memuat foto bukti'),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
          ),
          if (baru != null) ...[
            const SizedBox(height: 6),
            Text(
              'Ukuran berkas: ${(baru.isi.length / 1024).toStringAsFixed(1)} KB',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _ambil(context, ImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Kamera'),
            ),
            OutlinedButton.icon(
              onPressed: () => _ambil(context, ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Galeri'),
            ),
            if (_adaFoto)
              TextButton.icon(
                onPressed: onHapus,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus foto'),
              ),
          ],
        ),
      ],
    );
  }
}
