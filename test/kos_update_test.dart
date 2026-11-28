import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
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

class _FakeUpdateKosRepository
    implements
        KosRepository,
        KosOwnerReadableRepository,
        KosFilterableRepository,
        KosUpdatableRepository {
  final List<Kos> storedItems = [];
  Object? updateError;
  int updateCallCount = 0;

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
  Future<List<Kos>> fetchFilteredKos({
    String searchQuery = '',
    int? maxHarga,
    List<String> fasilitas = const [],
  }) async {
    return KosRepository.filterKosLocally(
      storedItems,
      searchQuery: searchQuery,
      maxHarga: maxHarga,
      fasilitas: fasilitas,
    );
  }

  @override
  Future<List<Kos>> fetchKosByOwner(String ownerId) async {
    return storedItems.where((kos) => kos.ownerId == ownerId).toList();
  }

  @override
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
    updateCallCount++;
    if (updateError != null) {
      throw updateError!;
    }

    final index = storedItems.indexWhere((kos) => kos.id == id);
    if (index < 0 || storedItems[index].ownerId != ownerId) {
      // Meniru penolakan RLS Supabase UPDATE (auth.uid() = owner_id).
      throw const PostgrestException(
        message:
            'Perubahan ditolak karena bukan pemilik sah atau data kos tidak ditemukan.',
        code: '42501',
      );
    }

    final updated = storedItems[index].copyWith(
      nama: nama,
      area: area,
      alamat: alamat,
      harga: harga,
      kamarTersedia: kamarTersedia,
      fasilitas: List<String>.unmodifiable(fasilitas),
      kontak: kontak,
    );
    storedItems[index] = updated;
    return updated;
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
  String id = 'kos-1',
  String ownerId = 'owner-1',
  String nama = 'Kos Mawar',
  int harga = 850000,
  int kamarTersedia = 3,
  List<String> fasilitas = const ['WiFi', 'Kasur'],
}) {
  return Kos(
    id: id,
    ownerId: ownerId,
    nama: nama,
    area: 'Kampus Tengah',
    alamat: 'Jl. Dewi Sartika No. 5',
    harga: harga,
    kamarTersedia: kamarTersedia,
    fasilitas: fasilitas,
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
  group('KosProvider.updateKos (unit test)', () {
    late _FakeUpdateKosRepository repository;
    late KosProvider provider;

    setUp(() {
      repository = _FakeUpdateKosRepository();
      provider = KosProvider(repository);
    });

    test(
      'US07-AC1: updateKos memperbarui Kos Saya, daftar publik, dan selectedKos termasuk status Penuh',
      () async {
        final initial = _sampleKos(id: 'kos-1', ownerId: 'owner-1');
        repository.storedItems.add(initial);

        await provider.loadAllKos();
        await provider.loadMyKos('owner-1');
        await provider.loadKosById('kos-1');

        final updated = await provider.updateKos(
          id: 'kos-1',
          ownerId: 'owner-1',
          nama: 'Kos Mawar Baru',
          area: 'Kampus Tengah',
          alamat: 'Jl. Dewi Sartika No. 5',
          harga: 950000,
          kamarTersedia: 0,
          fasilitas: const ['WiFi', 'AC', 'Parkir'],
          kontak: '081234567890',
        );

        expect(updated, isNotNull);
        expect(updated!.isPenuh, isTrue);
        expect(provider.myKosList.single.nama, 'Kos Mawar Baru');
        expect(provider.myKosList.single.harga, 950000);
        expect(provider.myKosList.single.isPenuh, isTrue);
        expect(provider.kosList.single.isPenuh, isTrue);
        expect(provider.kosList.single.fasilitas, ['WiFi', 'AC', 'Parkir']);
        expect(provider.selectedKos?.isPenuh, isTrue);
        expect(provider.submitErrorMessage, isNull);
      },
    );

    test(
      'US07-AC2: RLS menolak UPDATE ke kos milik owner_id berbeda dan data lama tetap utuh',
      () async {
        final otherKos = _sampleKos(
          id: 'kos-other',
          ownerId: 'owner-2',
          nama: 'Kos Pemilik Lain',
          harga: 700000,
        );
        repository.storedItems.add(otherKos);
        await provider.loadAllKos();

        final result = await provider.updateKos(
          id: 'kos-other',
          ownerId: 'owner-1',
          nama: 'Diretas',
          area: 'Kampus Tengah',
          alamat: 'Jl. Dewi Sartika No. 5',
          harga: 100000,
          kamarTersedia: 0,
          fasilitas: const ['WiFi'],
          kontak: '081234567890',
        );

        expect(result, isNull);
        expect(provider.submitErrorMessage, contains('tidak memiliki izin'));
        expect(repository.storedItems.single.nama, 'Kos Pemilik Lain');
        expect(repository.storedItems.single.harga, 700000);
        expect(provider.kosList.single.nama, 'Kos Pemilik Lain');
      },
    );

    test(
      'US07-AC3: error koneksi saat updateKos menjaga data lama tetap aman dan mengisi pesan error',
      () async {
        final initial = _sampleKos(
          id: 'kos-1',
          ownerId: 'owner-1',
          nama: 'Kos Aman',
          harga: 800000,
          kamarTersedia: 2,
        );
        repository.storedItems.add(initial);
        await provider.loadAllKos();
        await provider.loadMyKos('owner-1');

        repository.updateError = TimeoutException('timeout');
        final result = await provider.updateKos(
          id: 'kos-1',
          ownerId: 'owner-1',
          nama: 'Kos Gagal Ubah',
          area: 'Kampus Tengah',
          alamat: 'Jl. Dewi Sartika No. 5',
          harga: 999000,
          kamarTersedia: 0,
          fasilitas: const ['AC'],
          kontak: '081234567890',
        );

        expect(result, isNull);
        expect(provider.submitErrorMessage, contains('batas waktu'));
        expect(provider.myKosList.single.nama, 'Kos Aman');
        expect(provider.myKosList.single.harga, 800000);
        expect(provider.myKosList.single.kamarTersedia, 2);
        expect(provider.kosList.single.nama, 'Kos Aman');
      },
    );
  });

  group('KosFormScreen mode ubah & integrasi MyKosScreen', () {
    late _FakeAuthRepository authRepository;
    late AuthProvider authProvider;
    late _FakeUpdateKosRepository kosRepository;
    late KosProvider kosProvider;

    setUp(() {
      authRepository = _FakeAuthRepository(_sampleUser(id: 'owner-1'));
      authProvider = AuthProvider(authRepository);
      kosRepository = _FakeUpdateKosRepository();
      kosProvider = KosProvider(kosRepository);
    });

    tearDown(() async {
      authProvider.dispose();
      await authRepository.close();
    });

    testWidgets(
      'US07-AC1: membuka mode ubah dari MyKosScreen, mengubah harga/fasilitas/kamar menjadi 0, lalu tampil Penuh di Kos Saya & Jelajah',
      (WidgetTester tester) async {
        kosRepository.storedItems.add(
          _sampleKos(
            id: 'kos-1',
            ownerId: 'owner-1',
            nama: 'Kos Teratai',
            harga: 800000,
            kamarTersedia: 3,
            fasilitas: const ['WiFi'],
          ),
        );

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
            child: const MyKosScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kos Teratai'), findsOneWidget);
        expect(find.text('3 kamar tersedia'), findsOneWidget);

        await tester.tap(find.widgetWithText(OutlinedButton, 'Ubah'));
        await tester.pumpAndSettle();

        expect(find.text('Ubah Kos'), findsOneWidget);
        expect(find.text('Kos Teratai'), findsOneWidget);
        expect(find.text('800000'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Harga per Bulan (IDR)'),
          '925000',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Jumlah Kamar Tersedia'),
          '0',
        );
        await tester.ensureVisible(find.widgetWithText(FilterChip, 'AC'));
        await tester.tap(find.widgetWithText(FilterChip, 'AC'));

        await tester.ensureVisible(
          find.widgetWithText(FilledButton, 'Simpan Perubahan'),
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan Perubahan'));
        await tester.pumpAndSettle();

        expect(kosRepository.updateCallCount, 1);
        expect(find.text('Rp 925.000 / bulan'), findsOneWidget);
        expect(find.text('Penuh'), findsOneWidget);
        expect(find.text('AC'), findsOneWidget);

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
            child: const HomeScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kos Teratai'), findsOneWidget);
        expect(find.text('Rp 925.000 / bulan'), findsOneWidget);
        expect(find.text('Penuh'), findsOneWidget);
      },
    );

    testWidgets(
      'US07-AC3: menampilkan pesan error koneksi saat ubah gagal dan mempertahankan data lama',
      (WidgetTester tester) async {
        final existing = _sampleKos(
          id: 'kos-1',
          ownerId: 'owner-1',
          nama: 'Kos Stabil',
          harga: 750000,
          kamarTersedia: 2,
        );
        kosRepository.storedItems.add(existing);
        await kosProvider.loadMyKos('owner-1');
        kosRepository.updateError = Exception('network error');

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
            child: KosFormScreen(initialKos: existing),
          ),
        );

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Harga per Bulan (IDR)'),
          '900000',
        );
        await tester.ensureVisible(
          find.widgetWithText(FilledButton, 'Simpan Perubahan'),
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan Perubahan'));
        await tester.pumpAndSettle();

        expect(find.text('Simpan Perubahan'), findsOneWidget);
        expect(find.textContaining('Gagal menyimpan data kos'), findsOneWidget);
        expect(kosProvider.myKosList.single.harga, 750000);
      },
    );
  });
}
