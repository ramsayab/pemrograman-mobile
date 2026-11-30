class Pengguna {
  const Pengguna({
    required this.id,
    required this.nama,
    required this.email,
    required this.targetHarian,
  });

  final int id;
  final String nama;
  final String email;
  final int targetHarian;

  factory Pengguna.fromJson(Map<String, dynamic> json) => Pengguna(
        id: json['id'] as int,
        nama: json['nama'] as String,
        email: json['email'] as String,
        targetHarian: (json['target_harian'] as num).toInt(),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'nama': nama,
        'email': email,
        'target_harian': targetHarian,
      };

  Pengguna copyWith({String? nama, int? targetHarian}) => Pengguna(
        id: id, nama: nama ?? this.nama, email: email,
        targetHarian: targetHarian ?? this.targetHarian,
      );
}
