class Pengumuman {
  const Pengumuman({
    required this.id,
    required this.judul,
    required this.isi,
    this.penting = false,
    required this.mulaiTayang,
    required this.selesaiTayang,
  });

  final int id;
  final String judul;
  final String isi;
  final bool penting;
  final DateTime mulaiTayang;
  final DateTime selesaiTayang;

  factory Pengumuman.fromJson(Map<String, dynamic> json) => Pengumuman(
        id: (json['id'] as num).toInt(),
        judul: json['judul'] as String,
        isi: json['isi'] as String,
        penting: json['penting'] as bool? ?? false,
        mulaiTayang: DateTime.parse(json['mulai_tayang'] as String),
        selesaiTayang: DateTime.parse(json['selesai_tayang'] as String),
      );
}
