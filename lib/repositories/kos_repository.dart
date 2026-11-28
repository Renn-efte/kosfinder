import 'package:kosfinder/models/kos.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Kontrak opsional untuk fake/mock repository pada pengujian pencarian dan filter.
abstract interface class KosFilterableRepository {
  Future<List<Kos>> fetchFilteredKos({
    String searchQuery = '',
    int? maxHarga,
    List<String> fasilitas = const [],
  });
}

/// Kontrak opsional untuk fake/mock repository pada pengujian daftar Kos Saya.
abstract interface class KosOwnerReadableRepository {
  Future<List<Kos>> fetchKosByOwner(String ownerId);
}

/// Kontrak opsional untuk fake/mock repository pada pengujian tambah kos.
abstract interface class KosInsertableRepository {
  Future<Kos> insertKos({
    required String ownerId,
    required String nama,
    required String area,
    required String alamat,
    required int harga,
    required int kamarTersedia,
    required List<String> fasilitas,
    required String kontak,
  });
}

/// Kontrak opsional untuk fake/mock repository pada pengujian ubah kos.
abstract interface class KosUpdatableRepository {
  Future<Kos> updateKos({
    required String id,
    required String ownerId,
    required String nama,
    required String area,
    required String alamat,
    required int harga,
    required int kamarTersedia,
    required List<String> fasilitas,
    required String kontak,
  });
}

/// Kontrak opsional untuk fake/mock repository pada pengujian hapus kos.
abstract interface class KosDeletableRepository {
  Future<void> deleteKos({
    required String id,
    required String ownerId,
  });
}

/// Abstraksi akses data tabel `kos` di Supabase.
class KosRepository {
  KosRepository({
    this.client,
    this.timeout = const Duration(seconds: 15),
  });

  final SupabaseClient? client;
  final Duration timeout;

  SupabaseClient get _supabase => client ?? Supabase.instance.client;

  static SupabaseClient? _resolveSupabaseOrNull(
    SupabaseClient? injectedClient,
  ) {
    if (injectedClient != null) {
      return injectedClient;
    }
    try {
      return Supabase.instance.client;
    } on AssertionError {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Mengambil seluruh daftar kos publik terurut dari yang terbaru (`created_at DESC`).
  Future<List<Kos>> fetchAllKos() async {
    final response = await _supabase
        .from('kos')
        .select()
        .order('created_at', ascending: false)
        .timeout(timeout);

    return (response as List<dynamic>)
        .map((row) => Kos.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  /// Mengambil detail satu kos berdasarkan [id], atau `null` jika tidak ditemukan.
  Future<Kos?> fetchKosById(String id) async {
    final response = await _supabase
        .from('kos')
        .select()
        .eq('id', id)
        .maybeSingle()
        .timeout(timeout);

    if (response == null) {
      return null;
    }

    return Kos.fromJson(Map<String, dynamic>.from(response));
  }

  /// Mengamankan teks pencarian untuk pola `ilike` di dalam filter PostgREST `.or(...)`.
  static String escapeIlikeValue(String value) {
    return value
        .replaceAll(r'\', r'\\')
        .replaceAll('"', r'\"')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }

  /// Membangun ekspresi `.or(...)` PostgREST untuk pencarian *case-insensitive*
  /// pada kolom `nama`, `area`, dan `alamat`.
  static String buildSearchOrFilter(String searchQuery) {
    final trimmed = searchQuery.trim();
    if (trimmed.isEmpty) {
      return '';
    }

    final escaped = escapeIlikeValue(trimmed);
    final pattern = '"%$escaped%"';
    return 'nama.ilike.$pattern,area.ilike.$pattern,alamat.ilike.$pattern';
  }

  /// Menormalisasi daftar fasilitas terpilih (trim, hapus kosong, dan unik).
  static List<String> normalizeFasilitas(List<String> fasilitas) {
    final seen = <String>{};
    final result = <String>[];

    for (final item in fasilitas) {
      final trimmed = item.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        result.add(trimmed);
      }
    }

    return List.unmodifiable(result);
  }

  /// Menyaring daftar [items] secara lokal dengan semantik `AND` yang sama
  /// seperti query Supabase (pencarian teks case-insensitive, `harga <= maxHarga`,
  /// dan seluruh [fasilitas] terpilih terpenuhi).
  static List<Kos> filterKosLocally(
    List<Kos> items, {
    String searchQuery = '',
    int? maxHarga,
    List<String> fasilitas = const [],
  }) {
    final normalizedQuery = searchQuery.trim().toLowerCase();
    final normalizedFasilitas = normalizeFasilitas(fasilitas);

    return items.where((kos) {
      if (normalizedQuery.isNotEmpty) {
        final matchesText =
            kos.nama.toLowerCase().contains(normalizedQuery) ||
            kos.area.toLowerCase().contains(normalizedQuery) ||
            kos.alamat.toLowerCase().contains(normalizedQuery);
        if (!matchesText) {
          return false;
        }
      }

      if (maxHarga != null && kos.harga > maxHarga) {
        return false;
      }

      if (normalizedFasilitas.isNotEmpty) {
        final hasAllFasilitas = normalizedFasilitas.every(
          kos.fasilitas.contains,
        );
        if (!hasAllFasilitas) {
          return false;
        }
      }

      return true;
    }).toList();
  }
}

/// Ekstensi query pencarian dan filter pada [KosRepository].
extension KosRepositoryFilter on KosRepository {
  /// Mengambil daftar kos publik berdasarkan [searchQuery] (pencarian *case-insensitive*
  /// pada `nama`, `area`, dan `alamat`), [maxHarga] (`harga <= maxHarga`), serta
  /// seluruh [fasilitas] terpilih dengan logika `AND`, terurut dari terbaru.
  Future<List<Kos>> fetchFilteredKos({
    String searchQuery = '',
    int? maxHarga,
    List<String> fasilitas = const [],
  }) async {
    if (this is KosFilterableRepository) {
      return (this as KosFilterableRepository).fetchFilteredKos(
        searchQuery: searchQuery,
        maxHarga: maxHarga,
        fasilitas: fasilitas,
      );
    }

    var query = _supabase.from('kos').select();

    final orFilter = KosRepository.buildSearchOrFilter(searchQuery);
    if (orFilter.isNotEmpty) {
      query = query.or(orFilter);
    }

    if (maxHarga != null) {
      query = query.lte('harga', maxHarga);
    }

    final normalizedFasilitas = KosRepository.normalizeFasilitas(fasilitas);
    if (normalizedFasilitas.isNotEmpty) {
      query = query.contains('fasilitas', normalizedFasilitas);
    }

    final response = await query
        .order('created_at', ascending: false)
        .timeout(timeout);

    return (response as List<dynamic>)
        .map((row) => Kos.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }
}

/// Ekstensi query daftar kos milik pemilik pada [KosRepository].
extension KosRepositoryOwner on KosRepository {
  /// Mengambil daftar kos milik [ownerId] terurut dari yang terbaru (`created_at DESC`).
  Future<List<Kos>> fetchKosByOwner(String ownerId) async {
    final normalizedOwnerId = ownerId.trim();
    if (normalizedOwnerId.isEmpty) {
      return const [];
    }

    if (this is KosOwnerReadableRepository) {
      return (this as KosOwnerReadableRepository).fetchKosByOwner(
        normalizedOwnerId,
      );
    }

    // Menjaga kompatibilitas fake/mock dari task sebelumnya yang hanya
    // mengimplementasikan KosRepository tanpa KosOwnerReadableRepository.
    if (KosRepository._resolveSupabaseOrNull(client) == null &&
        runtimeType != KosRepository) {
      final items = await fetchAllKos();
      return items
          .where((kos) => kos.ownerId == normalizedOwnerId)
          .toList();
    }

    final response = await _supabase
        .from('kos')
        .select()
        .eq('owner_id', normalizedOwnerId)
        .order('created_at', ascending: false)
        .timeout(timeout);

    return (response as List<dynamic>)
        .map((row) => Kos.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }
}

/// Ekstensi mutasi tambah kos pada [KosRepository].
extension KosRepositoryInsert on KosRepository {
  /// Menambahkan data kos baru ke tabel `kos` dengan [ownerId] pemilik aktif.
  Future<Kos> insertKos({
    required String ownerId,
    required String nama,
    required String area,
    required String alamat,
    required int harga,
    required int kamarTersedia,
    required List<String> fasilitas,
    required String kontak,
  }) async {
    final normalizedOwnerId = ownerId.trim();
    final normalizedNama = nama.trim();
    final normalizedArea = area.trim();
    final normalizedAlamat = alamat.trim();
    final normalizedFasilitas = KosRepository.normalizeFasilitas(fasilitas);
    final normalizedKontak = kontak.trim();

    if (this is KosInsertableRepository) {
      return (this as KosInsertableRepository).insertKos(
        ownerId: normalizedOwnerId,
        nama: normalizedNama,
        area: normalizedArea,
        alamat: normalizedAlamat,
        harga: harga,
        kamarTersedia: kamarTersedia,
        fasilitas: normalizedFasilitas,
        kontak: normalizedKontak,
      );
    }

    final payload = <String, dynamic>{
      'owner_id': normalizedOwnerId,
      'nama': normalizedNama,
      'area': normalizedArea,
      'alamat': normalizedAlamat,
      'harga': harga,
      'kamar_tersedia': kamarTersedia,
      'fasilitas': normalizedFasilitas,
      'kontak': normalizedKontak,
    };

    final response = await _supabase
        .from('kos')
        .insert(payload)
        .select()
        .single()
        .timeout(timeout);

    return Kos.fromJson(Map<String, dynamic>.from(response));
  }
}

/// Ekstensi mutasi ubah kos pada [KosRepository].
extension KosRepositoryUpdate on KosRepository {
  /// Memperbarui data kos [id] milik [ownerId] pada tabel `kos`.
  /// Kebijakan RLS Supabase (`auth.uid() = owner_id`) memastikan hanya pemilik sah
  /// yang dapat mengubah baris terkait.
  Future<Kos> updateKos({
    required String id,
    required String ownerId,
    required String nama,
    required String area,
    required String alamat,
    required int harga,
    required int kamarTersedia,
    required List<String> fasilitas,
    required String kontak,
  }) async {
    final normalizedId = id.trim();
    final normalizedOwnerId = ownerId.trim();
    final normalizedNama = nama.trim();
    final normalizedArea = area.trim();
    final normalizedAlamat = alamat.trim();
    final normalizedFasilitas = KosRepository.normalizeFasilitas(fasilitas);
    final normalizedKontak = kontak.trim();

    if (this is KosUpdatableRepository) {
      return (this as KosUpdatableRepository).updateKos(
        id: normalizedId,
        ownerId: normalizedOwnerId,
        nama: normalizedNama,
        area: normalizedArea,
        alamat: normalizedAlamat,
        harga: harga,
        kamarTersedia: kamarTersedia,
        fasilitas: normalizedFasilitas,
        kontak: normalizedKontak,
      );
    }

    final payload = <String, dynamic>{
      'nama': normalizedNama,
      'area': normalizedArea,
      'alamat': normalizedAlamat,
      'harga': harga,
      'kamar_tersedia': kamarTersedia,
      'fasilitas': normalizedFasilitas,
      'kontak': normalizedKontak,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    final response = await _supabase
        .from('kos')
        .update(payload)
        .eq('id', normalizedId)
        .eq('owner_id', normalizedOwnerId)
        .select()
        .maybeSingle()
        .timeout(timeout);

    if (response == null) {
      throw const PostgrestException(
        message:
            'Perubahan ditolak karena bukan pemilik sah atau data kos tidak ditemukan.',
        code: '42501',
      );
    }

    return Kos.fromJson(Map<String, dynamic>.from(response));
  }
}

/// Ekstensi mutasi hapus kos pada [KosRepository].
extension KosRepositoryDelete on KosRepository {
  /// Menghapus permanen data kos [id] milik [ownerId] dari tabel `kos`.
  /// Kebijakan RLS Supabase (`auth.uid() = owner_id`) memastikan hanya pemilik sah
  /// yang dapat menghapus baris terkait.
  Future<void> deleteKos({
    required String id,
    required String ownerId,
  }) async {
    final normalizedId = id.trim();
    final normalizedOwnerId = ownerId.trim();

    if (this is KosDeletableRepository) {
      return (this as KosDeletableRepository).deleteKos(
        id: normalizedId,
        ownerId: normalizedOwnerId,
      );
    }

    final response = await _supabase
        .from('kos')
        .delete()
        .eq('id', normalizedId)
        .eq('owner_id', normalizedOwnerId)
        .select('id')
        .maybeSingle()
        .timeout(timeout);

    if (response == null) {
      throw const PostgrestException(
        message:
            'Penghapusan ditolak karena bukan pemilik sah atau data kos tidak ditemukan.',
        code: '42501',
      );
    }
  }
}
