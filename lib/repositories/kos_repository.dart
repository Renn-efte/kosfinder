import 'package:kosfinder/models/kos.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Abstraksi akses data tabel `kos` di Supabase.
class KosRepository {
  KosRepository({
    this.client,
    this.timeout = const Duration(seconds: 15),
  });

  final SupabaseClient? client;
  final Duration timeout;

  SupabaseClient get _supabase => client ?? Supabase.instance.client;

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
}
