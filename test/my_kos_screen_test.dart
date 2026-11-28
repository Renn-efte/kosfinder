import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/my_kos_screen.dart';
import 'package:kosfinder/widgets/kos_card.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository implements AuthRepository {
  User? fakeCurrentUser;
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
    return AuthResponse();
  }

  @override
  Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) async {
    return AuthResponse();
  }

  @override
  Future<void> signOut() async {
    fakeCurrentUser = null;
  }

  Future<void> close() => authStateController.close();
}

class _FakeOwnerKosRepository
    implements KosRepository, KosOwnerReadableRepository {
  List<Kos> allItems = const [];
  Object? errorToThrow;
  Completer<List<Kos>>? pendingCompleter;
  final List<String> requestedOwnerIds = [];

  @override
  SupabaseClient? get client => null;

  @override
  Duration get timeout => const Duration(seconds: 15);

  @override
  Future<List<Kos>> fetchAllKos() async => allItems;

  @override
  Future<Kos?> fetchKosById(String id) async {
    for (final kos in allItems) {
      if (kos.id == id) return kos;
    }
    return null;
  }

  @override
  Future<List<Kos>> fetchKosByOwner(String ownerId) {
    requestedOwnerIds.add(ownerId);
    if (pendingCompleter != null) {
      return pendingCompleter!.future;
    }
    if (errorToThrow != null) {
      return Future.error(errorToThrow!);
    }
    final filtered =
        allItems.where((kos) => kos.ownerId == ownerId).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Future.value(filtered);
  }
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

Kos _buildKos({
  required String id,
  required String ownerId,
  required String nama,
  String area = 'Kampus Tengah',
  int harga = 850000,
  int kamarTersedia = 2,
  DateTime? createdAt,
}) {
  return Kos(
    id: id,
    ownerId: ownerId,
    nama: nama,
    area: area,
    alamat: 'Jl. Contoh No. 10',
    harga: harga,
    kamarTersedia: kamarTersedia,
    fasilitas: const ['WiFi', 'Kasur'],
    kontak: '081234567890',
    createdAt: createdAt ?? DateTime.utc(2026, 11, 28, 10),
  );
}

Widget _wrapWithProviders({
  required AuthProvider authProvider,
  required KosProvider kosProvider,
  Widget child = const MyKosScreen(),
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  late _FakeAuthRepository authRepository;
  late AuthProvider authProvider;
  late _FakeOwnerKosRepository kosRepository;
  late KosProvider kosProvider;

  setUp(() {
    authRepository = _FakeAuthRepository();
    authProvider = AuthProvider(authRepository);
    kosRepository = _FakeOwnerKosRepository();
    kosProvider = KosProvider(kosRepository);
  });

  tearDown(() async {
    authProvider.dispose();
    await authRepository.close();
  });

  group('KosProvider Kos Saya (unit test)', () {
    test('loadMyKos bertransisi loading -> data dan hanya memuat milik ownerId', () async {
      final states = <KosViewState>[];
      kosProvider.addListener(() => states.add(kosProvider.myKosState));

      kosRepository.allItems = [
        _buildKos(
          id: 'kos-other',
          ownerId: 'owner-2',
          nama: 'Kos Orang Lain',
        ),
        _buildKos(
          id: 'kos-lama',
          ownerId: 'owner-1',
          nama: 'Kos Lama Saya',
          createdAt: DateTime.utc(2026, 11, 26),
        ),
        _buildKos(
          id: 'kos-baru',
          ownerId: 'owner-1',
          nama: 'Kos Baru Saya',
          createdAt: DateTime.utc(2026, 11, 28),
        ),
      ];

      await kosProvider.loadMyKos('owner-1');

      expect(states, [KosViewState.loading, KosViewState.data]);
      expect(kosRepository.requestedOwnerIds, ['owner-1']);
      expect(kosProvider.loadedOwnerId, 'owner-1');
      expect(kosProvider.myKosList.map((k) => k.id).toList(), [
        'kos-baru',
        'kos-lama',
      ]);
      expect(kosProvider.myKosErrorMessage, isNull);
    });

    test('loadMyKos bertransisi loading -> empty saat pemilik belum punya kos', () async {
      kosRepository.allItems = [
        _buildKos(id: 'kos-other', ownerId: 'owner-2', nama: 'Kos Lain'),
      ];

      await kosProvider.loadMyKos('owner-1');

      expect(kosProvider.myKosState, KosViewState.empty);
      expect(kosProvider.myKosList, isEmpty);
      expect(kosProvider.myKosErrorMessage, isNull);
    });

    test('loadMyKos bertransisi loading -> error saat gagal dan clearMyKos mereset state', () async {
      kosRepository.errorToThrow = TimeoutException('timeout');
      await kosProvider.loadMyKos('owner-1');

      expect(kosProvider.myKosState, KosViewState.error);
      expect(kosProvider.myKosErrorMessage, contains('batas waktu'));

      kosProvider.clearMyKos();
      expect(kosProvider.myKosState, KosViewState.initial);
      expect(kosProvider.myKosList, isEmpty);
      expect(kosProvider.myKosErrorMessage, isNull);
      expect(kosProvider.loadedOwnerId, isNull);
    });

    test('clearMyKos membatalkan efek request lama yang masih berjalan', () async {
      final completer = Completer<List<Kos>>();
      kosRepository.pendingCompleter = completer;

      final future = kosProvider.loadMyKos('owner-1');
      expect(kosProvider.myKosState, KosViewState.loading);

      kosProvider.clearMyKos();
      completer.complete([
        _buildKos(id: 'kos-1', ownerId: 'owner-1', nama: 'Kos Telat'),
      ]);
      await future;

      expect(kosProvider.myKosState, KosViewState.initial);
      expect(kosProvider.myKosList, isEmpty);
    });
  });

  group('MyKosScreen', () {
    testWidgets(
      'US06-AC1: menampilkan empty state dan tombol tambah kos saat pemilik belum punya kos',
      (WidgetTester tester) async {
        authRepository.fakeCurrentUser = _sampleUser(id: 'owner-1');
        authProvider = AuthProvider(authRepository);
        kosRepository.allItems = [
          _buildKos(id: 'kos-2', ownerId: 'owner-2', nama: 'Kos Pemilik Lain'),
        ];

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
          ),
        );
        await tester.pumpAndSettle();

        expect(kosRepository.requestedOwnerIds, ['owner-1']);
        expect(find.text('Daftar Kos Saya'), findsOneWidget);
        expect(find.textContaining('Belum ada kos milik Anda'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Tambah Kos'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(find.byType(KosCard), findsNothing);
        expect(find.text('Kos Pemilik Lain'), findsNothing);

        await tester.tap(find.widgetWithText(FilledButton, 'Tambah Kos'));
        await tester.pump();
        expect(
          find.text('Form tambah kos akan tersedia pada tahap berikutnya.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'menampilkan daftar kos milik sendiri saja dan dapat membuka detail kos',
      (WidgetTester tester) async {
        authRepository.fakeCurrentUser = _sampleUser(id: 'owner-1');
        authProvider = AuthProvider(authRepository);
        kosRepository.allItems = [
          _buildKos(
            id: 'kos-1',
            ownerId: 'owner-1',
            nama: 'Kos Melati Milikku',
            kamarTersedia: 3,
          ),
          _buildKos(
            id: 'kos-2',
            ownerId: 'owner-1',
            nama: 'Kos Kenanga Penuh',
            kamarTersedia: 0,
          ),
          _buildKos(
            id: 'kos-3',
            ownerId: 'owner-2',
            nama: 'Kos Tetangga',
          ),
        ];

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(KosCard), findsNWidgets(2));
        expect(find.text('Kos Melati Milikku'), findsOneWidget);
        expect(find.text('Kos Kenanga Penuh'), findsOneWidget);
        expect(find.text('Penuh'), findsOneWidget);
        expect(find.text('Kos Tetangga'), findsNothing);

        await tester.tap(find.text('Kos Melati Milikku'));
        await tester.pumpAndSettle();

        expect(find.text('Detail Kos'), findsOneWidget);
        expect(find.text('Jl. Contoh No. 10'), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan error state dan tombol Coba Lagi yang memuat ulang daftar Kos Saya',
      (WidgetTester tester) async {
        authRepository.fakeCurrentUser = _sampleUser(id: 'owner-1');
        authProvider = AuthProvider(authRepository);
        kosRepository.errorToThrow = Exception('network error');

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Gagal memuat data kos'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);

        kosRepository.errorToThrow = null;
        kosRepository.allItems = [
          _buildKos(
            id: 'kos-pulih',
            ownerId: 'owner-1',
            nama: 'Kos Pulih Saya',
          ),
        ];

        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();

        expect(find.text('Kos Pulih Saya'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsNothing);
      },
    );

    testWidgets(
      'membersihkan daftar Kos Saya saat logout dan memuat milik akun baru saat login ulang',
      (WidgetTester tester) async {
        final owner1 = _sampleUser(id: 'owner-1', email: 'satu@kos.id');
        final owner2 = _sampleUser(id: 'owner-2', email: 'dua@kos.id');
        authRepository.fakeCurrentUser = owner1;
        authProvider = AuthProvider(authRepository);
        kosRepository.allItems = [
          _buildKos(id: 'k1', ownerId: 'owner-1', nama: 'Kos Pemilik Satu'),
          _buildKos(id: 'k2', ownerId: 'owner-2', nama: 'Kos Pemilik Dua'),
        ];

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kos Pemilik Satu'), findsOneWidget);
        expect(find.text('Kos Pemilik Dua'), findsNothing);

        await tester.tap(find.text('Logout'));
        await tester.pumpAndSettle();

        expect(find.text('Masuk sebagai Pemilik Kos'), findsOneWidget);
        expect(kosProvider.myKosList, isEmpty);
        expect(kosProvider.myKosState, KosViewState.initial);

        authRepository.authStateController.add(
          AuthState(
            AuthChangeEvent.signedIn,
            Session(
              accessToken: 'token-2',
              tokenType: 'bearer',
              refreshToken: 'refresh-2',
              user: owner2,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('dua@kos.id'), findsOneWidget);
        expect(find.text('Kos Pemilik Dua'), findsOneWidget);
        expect(find.text('Kos Pemilik Satu'), findsNothing);
      },
    );
  });
}
