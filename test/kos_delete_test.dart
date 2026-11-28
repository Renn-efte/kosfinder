import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:kosfinder/screens/my_kos_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.fakeCurrentUser);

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
  }) async => AuthResponse();

  @override
  Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) async => AuthResponse();

  @override
  Future<void> signOut() async {
    fakeCurrentUser = null;
  }

  Future<void> close() => authStateController.close();
}

class _FakeDeleteKosRepository
    implements
        KosRepository,
        KosOwnerReadableRepository,
        KosDeletableRepository {
  final List<Kos> storedItems = [];
  Object? deleteError;
  int deleteCallCount = 0;

  @override
  SupabaseClient? get client => null;

  @override
  Duration get timeout => const Duration(seconds: 15);

  @override
  Future<List<Kos>> fetchAllKos() async => List<Kos>.unmodifiable(storedItems);

  @override
  Future<Kos?> fetchKosById(String id) async {
    for (final kos in storedItems) {
      if (kos.id == id) return kos;
    }
    return null;
  }

  @override
  Future<List<Kos>> fetchKosByOwner(String ownerId) async {
    return storedItems.where((kos) => kos.ownerId == ownerId).toList();
  }

  @override
  Future<void> deleteKos({
    required String id,
    required String ownerId,
  }) async {
    deleteCallCount++;
    if (deleteError != null) {
      throw deleteError!;
    }

    final index = storedItems.indexWhere((kos) => kos.id == id);
    if (index < 0 || storedItems[index].ownerId != ownerId) {
      // Meniru penolakan RLS Supabase DELETE (auth.uid() = owner_id).
      throw const PostgrestException(
        message:
            'Penghapusan ditolak karena bukan pemilik sah atau data kos tidak ditemukan.',
        code: '42501',
      );
    }

    storedItems.removeAt(index);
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

Kos _sampleKos({
  required String id,
  required String ownerId,
  required String nama,
}) {
  return Kos(
    id: id,
    ownerId: ownerId,
    nama: nama,
    area: 'Kampus Tengah',
    alamat: 'Jl. Dewi Sartika No. 5',
    harga: 850000,
    kamarTersedia: 2,
    fasilitas: const ['WiFi', 'Kasur'],
    kontak: '081234567890',
    createdAt: DateTime.utc(2026, 11, 28, 10),
  );
}

Widget _wrapWithProviders({
  required AuthProvider authProvider,
  required KosProvider kosProvider,
  required Widget child,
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
  group('KosProvider.deleteKos (unit test)', () {
    late _FakeDeleteKosRepository repository;
    late KosProvider provider;

    setUp(() {
      repository = _FakeDeleteKosRepository();
      provider = KosProvider(repository);
    });

    test(
      'US08-AC1: deleteKos menghapus kos dari Kos Saya, daftar publik, dan detail',
      () async {
        repository.storedItems.addAll([
          _sampleKos(id: 'kos-1', ownerId: 'owner-1', nama: 'Kos Dihapus'),
          _sampleKos(id: 'kos-2', ownerId: 'owner-2', nama: 'Kos Lain'),
        ]);

        await provider.loadAllKos();
        await provider.loadMyKos('owner-1');
        await provider.loadKosById('kos-1');

        final deleted = await provider.deleteKos(
          id: 'kos-1',
          ownerId: 'owner-1',
        );

        expect(deleted, isTrue);
        expect(repository.storedItems.map((k) => k.id), ['kos-2']);
        expect(provider.myKosList, isEmpty);
        expect(provider.myKosState, KosViewState.empty);
        expect(provider.kosList.map((k) => k.id), ['kos-2']);
        expect(provider.state, KosViewState.data);
        expect(provider.selectedKos, isNull);
        expect(provider.submitErrorMessage, isNull);
      },
    );

    test(
      'US08-AC3: RLS menolak DELETE atas kos milik owner_id berbeda dan data tetap utuh',
      () async {
        repository.storedItems.add(
          _sampleKos(id: 'kos-other', ownerId: 'owner-2', nama: 'Kos Orang Lain'),
        );
        await provider.loadAllKos();

        final deleted = await provider.deleteKos(
          id: 'kos-other',
          ownerId: 'owner-1',
        );

        expect(deleted, isFalse);
        expect(provider.submitErrorMessage, contains('tidak memiliki izin'));
        expect(repository.storedItems.single.nama, 'Kos Orang Lain');
        expect(provider.kosList.single.nama, 'Kos Orang Lain');
      },
    );

    test(
      'error koneksi saat deleteKos menjaga data kos tetap utuh dan mengisi pesan error',
      () async {
        repository.storedItems.add(
          _sampleKos(id: 'kos-1', ownerId: 'owner-1', nama: 'Kos Aman'),
        );
        await provider.loadAllKos();
        await provider.loadMyKos('owner-1');

        repository.deleteError = TimeoutException('timeout');
        final deleted = await provider.deleteKos(
          id: 'kos-1',
          ownerId: 'owner-1',
        );

        expect(deleted, isFalse);
        expect(provider.submitErrorMessage, contains('batas waktu'));
        expect(provider.myKosList.single.nama, 'Kos Aman');
        expect(provider.kosList.single.nama, 'Kos Aman');
      },
    );
  });

  group('MyKosScreen dialog konfirmasi & hapus kos', () {
    late _FakeAuthRepository authRepository;
    late AuthProvider authProvider;
    late _FakeDeleteKosRepository kosRepository;
    late KosProvider kosProvider;

    setUp(() {
      authRepository = _FakeAuthRepository(_sampleUser(id: 'owner-1'));
      authProvider = AuthProvider(authRepository);
      kosRepository = _FakeDeleteKosRepository();
      kosProvider = KosProvider(kosRepository);
    });

    tearDown(() async {
      authProvider.dispose();
      await authRepository.close();
    });

    testWidgets(
      'US08-AC2: memilih Batal pada dialog konfirmasi mempertahankan data kos',
      (WidgetTester tester) async {
        kosRepository.storedItems.add(
          _sampleKos(id: 'kos-1', ownerId: 'owner-1', nama: 'Kos Flamboyan'),
        );

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
            child: const MyKosScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(OutlinedButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.textContaining('Kos Flamboyan'), findsWidgets);

        await tester.tap(find.widgetWithText(TextButton, 'Batal'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
        expect(kosRepository.deleteCallCount, 0);
        expect(find.text('Kos Flamboyan'), findsOneWidget);
        expect(kosRepository.storedItems, hasLength(1));
      },
    );

    testWidgets(
      'US08-AC1: konfirmasi Hapus menghapus kos dari Kos Saya dan daftar publik Jelajah',
      (WidgetTester tester) async {
        kosRepository.storedItems.add(
          _sampleKos(id: 'kos-1', ownerId: 'owner-1', nama: 'Kos Kamboja'),
        );
        await kosProvider.loadAllKos();

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
            child: const MyKosScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kos Kamboja'), findsOneWidget);

        await tester.tap(find.widgetWithText(OutlinedButton, 'Hapus'));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(kosRepository.deleteCallCount, 1);
        expect(kosRepository.storedItems, isEmpty);
        expect(find.text('Kos Kamboja'), findsNothing);
        expect(find.textContaining('Belum ada kos milik Anda'), findsOneWidget);

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
            child: const HomeScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kos Kamboja'), findsNothing);
        expect(
          find.text('Belum ada data kos yang tersedia.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'menampilkan pesan error saat deleteKos gagal dan kos tetap tampil di Kos Saya',
      (WidgetTester tester) async {
        kosRepository.storedItems.add(
          _sampleKos(id: 'kos-1', ownerId: 'owner-1', nama: 'Kos Bertahan'),
        );
        kosRepository.deleteError = Exception('network error');

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
            child: const MyKosScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(OutlinedButton, 'Hapus'));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(find.text('Kos Bertahan'), findsOneWidget);
        expect(find.textContaining('Gagal menghapus data kos'), findsOneWidget);
      },
    );
  });
}
