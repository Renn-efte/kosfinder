import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/auth_screen.dart';
import 'package:kosfinder/screens/main_shell.dart';
import 'package:kosfinder/screens/my_kos_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuthRepository implements AuthRepository {
  User? fakeCurrentUser;
  AuthResponse? nextSignInResponse;
  AuthResponse? nextSignUpResponse;
  Object? errorToThrow;

  int signInCallCount = 0;
  int signUpCallCount = 0;
  int signOutCallCount = 0;
  String? lastEmail;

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
    signInCallCount++;
    lastEmail = email.trim();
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
    signUpCallCount++;
    lastEmail = email.trim();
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

class FakeKosRepository implements KosRepository, KosFilterableRepository {
  @override
  SupabaseClient? get client => null;

  @override
  Duration get timeout => const Duration(seconds: 15);

  @override
  Future<List<Kos>> fetchAllKos() async => const [];

  @override
  Future<Kos?> fetchKosById(String id) async => null;

  @override
  Future<List<Kos>> fetchFilteredKos({
    String searchQuery = '',
    int? maxHarga,
    List<String> fasilitas = const [],
  }) async => const [];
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

Widget _wrapWithProviders({
  required AuthProvider authProvider,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<KosProvider>(
        create: (_) => KosProvider(FakeKosRepository()),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  late FakeAuthRepository authRepository;
  late AuthProvider authProvider;

  setUp(() {
    authRepository = FakeAuthRepository();
    authProvider = AuthProvider(authRepository);
  });

  tearDown(() async {
    authProvider.dispose();
    await authRepository.close();
  });

  group('AuthScreen validasi & mode Masuk/Daftar', () {
    testWidgets('memvalidasi email dan password sebelum mengirim ke repository',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          child: const AuthScreen(),
        ),
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Password wajib diisi.'), findsOneWidget);
      expect(authRepository.signInCallCount, 0);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'bukan-email',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        '123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Format email tidak valid.'), findsOneWidget);
      expect(find.text('Password minimal 6 karakter.'), findsOneWidget);
      expect(authRepository.signInCallCount, 0);
    });

    testWidgets('berpindah antara mode Masuk dan Daftar', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          child: const AuthScreen(),
        ),
      );

      expect(find.text('Masuk Pemilik'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);

      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Pemilik'), findsOneWidget);
      expect(find.text('Buat Akun Pemilik Kos'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Daftar'), findsOneWidget);
    });

    testWidgets(
      'US05-AC2: menampilkan error saat kredensial salah dan tetap di AuthScreen',
      (WidgetTester tester) async {
        authRepository.errorToThrow = const AuthApiException(
          'Invalid login credentials',
          statusCode: '400',
          code: 'invalid_credentials',
        );

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            child: const AuthScreen(),
          ),
        );

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'),
          'salah@kos.id',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'),
          'password123',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
        await tester.pumpAndSettle();

        expect(authRepository.signInCallCount, 1);
        expect(find.text('Email atau password salah.'), findsOneWidget);
        expect(find.text('Masuk Pemilik'), findsOneWidget);
        expect(authProvider.isAuthenticated, isFalse);

        await tester.tap(find.text('Daftar'));
        await tester.pumpAndSettle();
        expect(find.text('Email atau password salah.'), findsNothing);
      },
    );
  });

  group('Integrasi MyKosScreen, AuthScreen, dan MainShell', () {
    testWidgets(
      'saat belum masuk mengarahkan ke AuthScreen dan daftar tanpa konfirmasi email membuka Kos Saya',
      (WidgetTester tester) async {
        final newUser = _sampleUser(id: 'owner-2', email: 'baru@kos.id');
        authRepository.nextSignUpResponse = AuthResponse(
          user: newUser,
          session: _sampleSession(user: newUser),
        );

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            child: const MainShell(),
          ),
        );

        await tester.tap(find.text('Kos Saya'));
        await tester.pumpAndSettle();

        expect(find.text('Masuk sebagai Pemilik Kos'), findsOneWidget);
        await tester.tap(find.text('Masuk / Daftar Pemilik'));
        await tester.pumpAndSettle();

        expect(find.text('Masuk Pemilik'), findsOneWidget);
        await tester.tap(find.text('Daftar'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'),
          'baru@kos.id',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'),
          'password123',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
        await tester.pumpAndSettle();

        expect(authRepository.signUpCallCount, 1);
        expect(find.text('Akun Pemilik Aktif'), findsOneWidget);
        expect(find.text('baru@kos.id'), findsOneWidget);
        expect(find.text('Logout'), findsOneWidget);
      },
    );

    testWidgets(
      'US05-AC1 & Logout: login sukses masuk ke Kos Saya dan tombol Logout mengakhiri sesi',
      (WidgetTester tester) async {
        final user = _sampleUser(email: 'pemilik@kos.id');
        authRepository.nextSignInResponse = AuthResponse(
          user: user,
          session: _sampleSession(user: user),
        );

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            child: const MyKosScreen(),
          ),
        );

        await tester.tap(find.text('Masuk / Daftar Pemilik'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'),
          'pemilik@kos.id',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'),
          'password123',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
        await tester.pumpAndSettle();

        expect(find.text('Akun Pemilik Aktif'), findsOneWidget);
        expect(find.text('pemilik@kos.id'), findsOneWidget);

        await tester.tap(find.text('Logout'));
        await tester.pumpAndSettle();

        expect(authRepository.signOutCallCount, 1);
        expect(find.text('Masuk / Daftar Pemilik'), findsOneWidget);
        expect(authProvider.isAuthenticated, isFalse);
      },
    );

    testWidgets('menampilkan error koneksi jika Logout gagal', (
      WidgetTester tester,
    ) async {
      final user = _sampleUser(email: 'pemilik@kos.id');
      final loggedInRepo = FakeAuthRepository()..fakeCurrentUser = user;
      final loggedInProvider = AuthProvider(loggedInRepo);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: loggedInProvider,
          child: const MyKosScreen(),
        ),
      );

      expect(find.text('pemilik@kos.id'), findsOneWidget);

      loggedInRepo.errorToThrow = AuthRetryableFetchException(
        message: 'Network error',
      );
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      expect(find.textContaining('koneksi internet'), findsOneWidget);
      expect(find.text('pemilik@kos.id'), findsOneWidget);

      loggedInProvider.dispose();
      await loggedInRepo.close();
    });
  });
}
