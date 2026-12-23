import '../config/api_config.dart';

enum Tipe { tanpa, pemasukan, pengeluaran }

class Kegiatan {
  const Kegiatan({
    this.id,
    required this.judul,
    required this.tanggal,
    this.selesai = false,
    this.tipe = Tipe.tanpa,
    this.nominal = 0,
    this.kategoriId,
    this.kategori = '-',
    this.catatan,
    this.bukti,
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String judul;
  final DateTime tanggal;
  final bool selesai;
  final Tipe tipe;
  final int nominal;
  final int? kategoriId;
  final String kategori;
  final String? catatan;
  final String? bukti;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// URL lengkap foto bukti. Disusun di klien karena alamat API dapat
  /// berbeda (emulator 10.0.2.2, HP fisik memakai IP laptop).
  String? get buktiUrl =>
      bukti == null ? null : '${apiUrl.replaceFirst(RegExp(r'/+$'), '')}/$bukti';

  Kegiatan copyWith({
    int? id,
    bool? selesai,
    String? bukti,
  }) =>
      Kegiatan(
        id: id ?? this.id,
        judul: judul,
        tanggal: tanggal,
        selesai: selesai ?? this.selesai,
        tipe: tipe,
        nominal: nominal,
        kategoriId: kategoriId,
        kategori: kategori,
        catatan: catatan,
        bukti: bukti ?? this.bukti,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  Map<String, Object?> toJson() => {
        'judul': judul,
        'tanggal': tanggal.toIso8601String().substring(0, 10),
        'selesai': selesai,
        'tipe': tipe.name,
        'nominal': nominal,
        'kategori_id': kategoriId,
        'catatan': catatan,
      };

  factory Kegiatan.fromJson(Map<String, dynamic> json) => Kegiatan(
        id: json['id'] as int?,
        judul: json['judul'] as String,
        tanggal: DateTime.parse(json['tanggal'] as String),
        selesai: json['selesai'] as bool,
        tipe: Tipe.values.byName(json['tipe'] as String),
        nominal: (json['nominal'] as num).toInt(),
        kategoriId: (json['kategori_id'] as num?)?.toInt(),
        kategori: (json['kategori'] as String?) ?? '-',
        catatan: json['catatan'] as String?,
        bukti: json['bukti'] as String?,
        createdAt: json['created_at'] == null
            ? null
            : DateTime.parse(json['created_at'] as String),
        updatedAt: json['updated_at'] == null
            ? null
            : DateTime.parse(json['updated_at'] as String),
      );
}
