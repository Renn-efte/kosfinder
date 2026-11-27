import 'package:supabase_flutter/supabase_flutter.dart';

/// Konfigurasi dan validasi runtime Supabase melalui `--dart-define`.
class SupabaseConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Memvalidasi [url] (HTTP/HTTPS dengan host valid) dan [anonKey] tidak kosong.
  /// Mengembalikan pesan error jika tidak valid, atau `null` jika valid.
  static String? validate({
    String url = supabaseUrl,
    String anonKey = supabaseAnonKey,
  }) {
    final trimmedUrl = url.trim();
    final trimmedKey = anonKey.trim();

    if (trimmedUrl.isEmpty) {
      return 'SUPABASE_URL belum diatur melalui --dart-define.';
    }

    final uri = Uri.tryParse(trimmedUrl);
    final hasValidScheme = uri?.scheme == 'https' || uri?.scheme == 'http';
    if (uri == null || !hasValidScheme || uri.host.isEmpty) {
      return 'SUPABASE_URL tidak valid.';
    }

    if (trimmedKey.isEmpty) {
      return 'SUPABASE_ANON_KEY belum diatur melalui --dart-define.';
    }

    return null;
  }

  /// Bernilai `true` jika konfigurasi `--dart-define` Supabase valid.
  static bool get isConfigured => validate() == null;

  /// Menginisialisasi instance Supabase menggunakan konfigurasi runtime.
  static Future<void> initialize({
    String url = supabaseUrl,
    String anonKey = supabaseAnonKey,
  }) async {
    final validationError = validate(url: url, anonKey: anonKey);
    if (validationError != null) {
      throw StateError(validationError);
    }

    await Supabase.initialize(
      url: url.trim(),
      publishableKey: anonKey.trim(),
    );
  }
}
