/// Representasi data kos pada tabel `public.kos`.
class Kos {
  const Kos({
    required this.id,
    required this.ownerId,
    required this.nama,
    required this.area,
    required this.alamat,
    required this.harga,
    required this.kamarTersedia,
    required this.fasilitas,
    required this.kontak,
    required this.createdAt,
  });

  final String id;
  final String ownerId;
  final String nama;
  final String area;
  final String alamat;
  final int harga;
  final int kamarTersedia;
  final List<String> fasilitas;
  final String kontak;
  final DateTime createdAt;

  /// Bernilai `true` apabila tidak ada kamar yang tersedia (`kamarTersedia <= 0`).
  bool get isPenuh => kamarTersedia <= 0;

  /// Membuat instance [Kos] dari map JSON (kolom snake_case Supabase).
  factory Kos.fromJson(Map<String, dynamic> json) {
    final rawFasilitas = json['fasilitas'] as List<dynamic>? ?? const [];
    final rawCreatedAt = json['created_at'];

    return Kos(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      nama: json['nama'] as String,
      area: json['area'] as String,
      alamat: json['alamat'] as String,
      harga: (json['harga'] as num).toInt(),
      kamarTersedia: (json['kamar_tersedia'] as num).toInt(),
      fasilitas: List<String>.unmodifiable(
        rawFasilitas.map((item) => item.toString()),
      ),
      kontak: json['kontak'] as String,
      createdAt: rawCreatedAt is DateTime
          ? rawCreatedAt
          : DateTime.parse(rawCreatedAt as String),
    );
  }

  /// Mengonversi instance [Kos] ke map JSON dengan key snake_case Supabase.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner_id': ownerId,
      'nama': nama,
      'area': area,
      'alamat': alamat,
      'harga': harga,
      'kamar_tersedia': kamarTersedia,
      'fasilitas': fasilitas,
      'kontak': kontak,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  /// Membuat salinan [Kos] dengan field tertentu yang diperbarui.
  Kos copyWith({
    String? id,
    String? ownerId,
    String? nama,
    String? area,
    String? alamat,
    int? harga,
    int? kamarTersedia,
    List<String>? fasilitas,
    String? kontak,
    DateTime? createdAt,
  }) {
    return Kos(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      nama: nama ?? this.nama,
      area: area ?? this.area,
      alamat: alamat ?? this.alamat,
      harga: harga ?? this.harga,
      kamarTersedia: kamarTersedia ?? this.kamarTersedia,
      fasilitas: List<String>.unmodifiable(fasilitas ?? this.fasilitas),
      kontak: kontak ?? this.kontak,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
