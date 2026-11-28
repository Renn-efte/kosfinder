import 'package:supabase_flutter/supabase_flutter.dart';

/// Abstraksi akses Supabase Auth untuk registrasi, masuk, keluar, dan pantau sesi.
class AuthRepository {
  AuthRepository({
    this.client,
    this.timeout = const Duration(seconds: 15),
  });

  final SupabaseClient? client;
  final Duration timeout;

  SupabaseClient get _supabase => client ?? Supabase.instance.client;

  SupabaseClient? get _supabaseOrNull {
    if (client != null) {
      return client;
    }
    try {
      return Supabase.instance.client;
    } on AssertionError {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Pengguna yang sedang masuk saat ini, atau `null` jika belum ada sesi.
  User? get currentUser => _supabaseOrNull?.auth.currentUser;

  /// Stream perubahan status autentikasi dari Supabase Auth.
  Stream<AuthState> get onAuthStateChange =>
      _supabaseOrNull?.auth.onAuthStateChange ?? const Stream<AuthState>.empty();

  /// Masuk dengan [email] dan [password].
  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) {
    return _supabase.auth
        .signInWithPassword(
          email: email.trim(),
          password: password,
        )
        .timeout(timeout);
  }

  /// Mendaftar akun pemilik baru dengan [email] dan [password] (tanpa konfirmasi email).
  Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) {
    return _supabase.auth
        .signUp(
          email: email.trim(),
          password: password,
        )
        .timeout(timeout);
  }

  /// Keluar dari sesi aktif saat ini.
  Future<void> signOut() {
    return _supabase.auth.signOut().timeout(timeout);
  }
}
