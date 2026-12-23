class Kategori {
  const Kategori({required this.id, required this.nama});

  final int id;
  final String nama;

  factory Kategori.fromJson(Map<String, dynamic> json) => Kategori(
        id: (json['id'] as num).toInt(),
        nama: json['nama'] as String,
      );
}

/// Daftar kategori bawaan (id 1-5) untuk mode lokal SQLite.
const List<Kategori> kategoriBawaan = [
  Kategori(id: 1, nama: 'Makan'),
  Kategori(id: 2, nama: 'Transport'),
  Kategori(id: 3, nama: 'Belajar'),
  Kategori(id: 4, nama: 'Hiburan'),
  Kategori(id: 5, nama: 'Lainnya'),
];
