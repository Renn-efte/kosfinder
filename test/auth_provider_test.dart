import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuthRepository implements AuthRepository {
  User? fakeCurrentUser;
  AuthResponse? nextSignInResponse;
  AuthResponse? nextSignUpResponse;
  Object? errorToThrow;

  String? lastSignInEmail;
  String? lastSignInPassword;
  String? lastSignUpEmail;
  String? lastSignUpPassword;
  int signOutCallCount = 0;

  final StreamController<AuthState> authStateController =
      StreamController<AuthState>.broadcast();

  @override
  SupabaseClient? get client => null;

  @override
  Duration get timeout => const Duration(seconds: 15);

  @override
  User? get currentUser => fakeCurrentUser;

  @override
  Stream<AuthState> get onAuthStateChange => authStateController.stream;

  @override
  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) async {
    lastSignInEmail = email.trim();
    lastSignInPassword = password;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    final response = nextSignInResponse ?? AuthResponse();
    if (response.session != null) {
      fakeCurrentUser = response.user ?? response.session?.user;
    }
    return response;
  }

  @override
  Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) async {
    lastSignUpEmail = email.trim();
    lastSignUpPassword = password;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    final response = nextSignUpResponse ?? AuthResponse();
    if (response.session != null) {
      fakeCurrentUser = response.user ?? response.session?.user;
    }
    return response;
  }

  @override
  Future<void> signOut() async {
    signOutCallCount++;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    fakeCurrentUser = null;
  }

  Future<void> close() => authStateController.close();
}

User _sampleUser({String id = 'owner-1', String email = 'pemilik@kos.id'}) {
  return User(
    id: id,
    appMetadata: const {},
    userMetadata: const {},
    aud: 'authenticated',
    email: email,
    createdAt: '2026-11-28T00:00:00.000Z',
  );
}

Session _sampleSession({User? user}) {
  return Session(
    accessToken: 'fake-access-token',
    tokenType: 'bearer',
    refreshToken: 'fake-refresh-token',
    user: user ?? _sampleUser(),
  );
}

void main() {
  late FakeAuthRepository repository;
  late AuthProvider provider;

  setUp(() {
    repository = FakeAuthRepository();
    provider = AuthProvider(repository);
  });

  tearDown(() async {
    provider.dispose();
    await repository.close();
  });

  group('AuthRepository', () {
    test('aman diakses saat Supabase belum diinisialisasi', () async {
      final uninitializedRepo = AuthRepository();
      expect(uninitializedRepo.currentUser, isNull);
      expect(await uninitializedRepo.onAuthStateChange.isEmpty, isTrue);
    });
  });

  group('AuthProvider status awal', () {
    test('unauthenticated saat belum ada sesi aktif', () {
      expect(provider.currentUser, isNull);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.status, AuthStatus.unauthenticated);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('authenticated saat sesi awal sudah tersedia', () async {
      final existingUser = _sampleUser(id: 'owner-99');
      final repoWithSession = FakeAuthRepository()
        ..fakeCurrentUser = existingUser;
      final sessionProvider = AuthProvider(repoWithSession);

      expect(sessionProvider.currentUser?.id, 'owner-99');
      expect(sessionProvider.isAuthenticated, isTrue);
      expect(sessionProvider.status, AuthStatus.authenticated);

      sessionProvider.dispose();
      await repoWithSession.close();
    });
  });

  group('AuthProvider masuk & daftar (US05-AC1)', () {
    test('signIn sukses menyimpan currentUser dan mengubah status authenticated',
        () async {
      final loadingStates = <bool>[];
      provider.addListener(() => loadingStates.add(provider.isLoading));

      final user = _sampleUser(email: 'owner@example.com');
      repository.nextSignInResponse = AuthResponse(
        user: user,
        session: _sampleSession(user: user),
      );

      final result = await provider.signIn(
        email: ' owner@example.com ',
        password: 'password123',
      );

      expect(result, isTrue);
      expect(loadingStates, [true, false]);
      expect(repository.lastSignInEmail, 'owner@example.com');
      expect(provider.currentUser?.email, 'owner@example.com');
      expect(provider.isAuthenticated, isTrue);
      expect(provider.status, AuthStatus.authenticated);
      expect(provider.errorMessage, isNull);
    });

    test('signUp sukses langsung aktif tanpa konfirmasi email', () async {
      final user = _sampleUser(id: 'owner-new', email: 'baru@example.com');
      repository.nextSignUpResponse = AuthResponse(
        user: user,
        session: _sampleSession(user: user),
      );

      final result = await provider.signUp(
        email: 'baru@example.com',
        password: 'password123',
      );

      expect(result, isTrue);
      expect(provider.currentUser?.id, 'owner-new');
      expect(provider.isAuthenticated, isTrue);
      expect(provider.status, AuthStatus.authenticated);
      expect(provider.errorMessage, isNull);
      expect(provider.isLoading, isFalse);
    });

    test('signUp tanpa sesi aktif ditolak dengan pesan error jelas', () async {
      final user = _sampleUser(id: 'owner-pending');
      repository.nextSignUpResponse = AuthResponse(
        user: user,
        session: null,
      );

      final result = await provider.signUp(
        email: 'pending@example.com',
        password: 'password123',
      );

      expect(result, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
      expect(provider.errorMessage, contains('konfirmasi email'));
    });
  });

  group('AuthProvider penanganan error auth & koneksi (US05-AC2)', () {
    test('signIn gagal karena email/password salah menampilkan pesan spesifik',
        () async {
      repository.errorToThrow = const AuthApiException(
        'Invalid login credentials',
        statusCode: '400',
        code: 'invalid_credentials',
      );

      final result = await provider.signIn(
        email: 'salah@example.com',
        password: 'wrong',
      );

      expect(result, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, 'Email atau password salah.');
    });

    test('signUp gagal karena email sudah terdaftar', () async {
      repository.errorToThrow = const AuthApiException(
        'User already registered',
        statusCode: '422',
        code: 'user_already_exists',
      );

      final result = await provider.signUp(
        email: 'terdaftar@example.com',
        password: 'password123',
      );

      expect(result, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.errorMessage, contains('Email sudah terdaftar'));
    });

    test('signUp gagal karena password lemah', () async {
      repository.errorToThrow = AuthWeakPasswordException(
        message: 'Password should be at least 6 characters.',
        statusCode: '422',
        reasons: const ['length'],
      );

      final result = await provider.signUp(
        email: 'user@example.com',
        password: '123',
      );

      expect(result, isFalse);
      expect(provider.errorMessage, contains('Password terlalu lemah'));
    });

    test('error jaringan AuthRetryableFetchException ditangani tanpa crash',
        () async {
      repository.errorToThrow = AuthRetryableFetchException(
        message: 'Failed host lookup',
      );

      final result = await provider.signIn(
        email: 'user@example.com',
        password: 'password123',
      );

      expect(result, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, contains('koneksi internet'));
    });

    test('TimeoutException saat daftar/masuk menampilkan pesan batas waktu',
        () async {
      repository.errorToThrow = TimeoutException('timeout');

      final result = await provider.signUp(
        email: 'user@example.com',
        password: 'password123',
      );

      expect(result, isFalse);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, contains('batas waktu'));
    });

    test('clearError menghapus pesan error terakhir', () async {
      repository.errorToThrow = TimeoutException('timeout');
      await provider.signIn(email: 'a@b.com', password: 'password123');
      expect(provider.errorMessage, isNotNull);

      provider.clearError();
      expect(provider.errorMessage, isNull);
    });
  });

  group('AuthProvider keluar & perubahan stream sesi', () {
    test('signOut sukses membersihkan sesi pengguna', () async {
      final user = _sampleUser();
      repository.nextSignInResponse = AuthResponse(
        user: user,
        session: _sampleSession(user: user),
      );
      await provider.signIn(email: 'pemilik@kos.id', password: 'password123');
      expect(provider.isAuthenticated, isTrue);

      final result = await provider.signOut();

      expect(result, isTrue);
      expect(repository.signOutCallCount, 1);
      expect(provider.currentUser, isNull);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.status, AuthStatus.unauthenticated);
      expect(provider.errorMessage, isNull);
    });

    test('signOut gagal mempertahankan sesi dan mengisi errorMessage', () async {
      final user = _sampleUser();
      repository.nextSignInResponse = AuthResponse(
        user: user,
        session: _sampleSession(user: user),
      );
      await provider.signIn(email: 'pemilik@kos.id', password: 'password123');

      repository.errorToThrow = TimeoutException('timeout');
      final result = await provider.signOut();

      expect(result, isFalse);
      expect(provider.isAuthenticated, isTrue);
      expect(provider.currentUser?.id, user.id);
      expect(provider.errorMessage, contains('batas waktu'));
    });

    test('mendengarkan onAuthStateChange untuk signedIn dan signedOut',
        () async {
      final user = _sampleUser(id: 'stream-user');
      final session = _sampleSession(user: user);

      repository.authStateController.add(
        AuthState(AuthChangeEvent.signedIn, session),
      );
      await Future<void>.delayed(Duration.zero);

      expect(provider.isAuthenticated, isTrue);
      expect(provider.currentUser?.id, 'stream-user');

      repository.authStateController.add(
        const AuthState(AuthChangeEvent.signedOut, null),
      );
      await Future<void>.delayed(Duration.zero);

      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
    });

    test('error pada stream onAuthStateChange ditangani tanpa crash', () async {
      repository.authStateController.addError(
        AuthRetryableFetchException(message: 'Network error'),
      );
      await Future<void>.delayed(Duration.zero);

      expect(provider.errorMessage, contains('koneksi internet'));
    });
  });
}
