import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Status autentikasi pemilik pada [AuthProvider].
enum AuthStatus { unauthenticated, authenticated }

/// Provider untuk mengelola sesi masuk, daftar, dan keluar pemilik kos.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository) {
    _currentUser = _repository.currentUser;
    _authSubscription = _repository.onAuthStateChange.listen(
      _handleAuthStateChange,
      onError: _handleAuthStreamError,
    );
  }

  final AuthRepository _repository;
  StreamSubscription<AuthState>? _authSubscription;

  User? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  User? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  AuthStatus get status =>
      isAuthenticated ? AuthStatus.authenticated : AuthStatus.unauthenticated;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Menghapus pesan error autentikasi terakhir.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Masuk ke akun pemilik menggunakan [email] dan [password].
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    if (_isLoading) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _repository.signInWithPassword(
        email: email,
        password: password,
      );
      final user =
          response.user ?? response.session?.user ?? _repository.currentUser;
      if (response.session == null || user == null) {
        _errorMessage = 'Sesi masuk tidak valid. Silakan coba lagi.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _currentUser = user;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = _mapErrorMessage(error);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Mendaftarkan akun pemilik baru dan langsung mengaktifkan sesi login.
  Future<bool> signUp({
    required String email,
    required String password,
  }) async {
    if (_isLoading) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _repository.signUp(
        email: email,
        password: password,
      );
      final user =
          response.user ?? response.session?.user ?? _repository.currentUser;
      if (response.session == null || user == null) {
        _errorMessage =
            'Pendaftaran belum menghasilkan sesi aktif. Pastikan konfirmasi email dinonaktifkan.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _currentUser = user;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = _mapErrorMessage(error, isSignUp: true);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Mengakhiri sesi login pemilik saat ini.
  Future<bool> signOut() async {
    if (_isLoading) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.signOut();
      _currentUser = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = _mapErrorMessage(error);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void _handleAuthStateChange(AuthState authState) {
    if (authState.event == AuthChangeEvent.signedOut) {
      _currentUser = null;
    } else {
      _currentUser = authState.session?.user ?? _repository.currentUser;
    }
    notifyListeners();
  }

  void _handleAuthStreamError(Object error) {
    _errorMessage = _mapErrorMessage(error);
    notifyListeners();
  }

  String _mapErrorMessage(Object error, {bool isSignUp = false}) {
    if (error is TimeoutException) {
      return 'Koneksi ke server melebihi batas waktu. Silakan coba lagi.';
    }
    if (error is AuthRetryableFetchException) {
      return 'Gagal terhubung ke server. Periksa koneksi internet Anda lalu coba lagi.';
    }
    if (error is AuthWeakPasswordException) {
      return 'Password terlalu lemah. Gunakan minimal 6 karakter.';
    }
    if (error is AuthException) {
      final code = error.code?.toLowerCase() ?? '';
      final message = error.message.toLowerCase();

      if (code == 'invalid_credentials' ||
          message.contains('invalid login credentials') ||
          message.contains('invalid_credentials')) {
        return 'Email atau password salah.';
      }
      if (code == 'user_already_exists' ||
          code == 'email_exists' ||
          message.contains('already registered') ||
          message.contains('already exists')) {
        return 'Email sudah terdaftar. Silakan masuk atau gunakan email lain.';
      }
      if (code == 'email_not_confirmed' ||
          message.contains('email not confirmed')) {
        return 'Email belum terkonfirmasi. Periksa pengaturan akun atau konfirmasi email.';
      }
      if (code == 'weak_password' ||
          message.contains('password should be at least')) {
        return 'Password terlalu lemah. Gunakan minimal 6 karakter.';
      }
      if (code == 'validation_failed' ||
          message.contains('unable to validate email') ||
          message.contains('invalid email')) {
        return 'Format email tidak valid.';
      }
      if (code == 'over_request_rate_limit' ||
          code == 'over_email_send_rate_limit' ||
          message.contains('rate limit')) {
        return 'Terlalu banyak percobaan. Silakan tunggu beberapa saat lalu coba lagi.';
      }
      if (code == 'request_timeout') {
        return 'Koneksi ke server melebihi batas waktu. Silakan coba lagi.';
      }
      if (error.message.trim().isNotEmpty) {
        return error.message.trim();
      }
    }

    final raw = error.toString().toLowerCase();
    if (raw.contains('socketexception') ||
        raw.contains('clientexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('network') ||
        raw.contains('connection')) {
      return 'Gagal terhubung ke server. Periksa koneksi internet Anda lalu coba lagi.';
    }

    return isSignUp
        ? 'Gagal mendaftar. Periksa data atau koneksi internet Anda lalu coba lagi.'
        : 'Proses autentikasi gagal. Silakan coba lagi.';
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
