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
import 'package:kosfinder/utils/validators.dart';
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

class _FakeInsertKosRepository
    implements KosRepository, KosOwnerReadableRepository, KosInsertableRepository {
  final List<Kos> storedItems = [];
  Object? insertError;
  int insertCallCount = 0;

  @override
  SupabaseClient? get client => null;

  @override
  Duration get timeout => const Duration(seconds: 15);

  @override
  Future<List<Kos>> fetchAllKos() async {
    return List<Kos>.unmodifiable(storedItems);
  }

  @override
  Future<Kos?> fetchKosById(String id) async {
    for (final item in storedItems) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<List<Kos>> fetchKosByOwner(String ownerId) async {
    return storedItems.where((k) => k.ownerId == ownerId).toList();
  }

  @override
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
    insertCallCount++;
    if (insertError != null) {
      throw insertError!;
    }
    final created = Kos(
      id: 'kos-${storedItems.length + 1}',
      ownerId: ownerId,
      nama: nama,
      area: area,
      alamat: alamat,
      harga: harga,
      kamarTersedia: kamarTersedia,
      fasilitas: List<String>.unmodifiable(fasilitas),
      kontak: kontak,
      createdAt: DateTime.utc(2026, 11, 28, 15, storedItems.length),
    );
    storedItems.insert(0, created);
    return created;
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
  group('KosValidators (unit test)', () {
    test('memvalidasi field teks wajib (nama, area, alamat)', () {
      expect(KosValidators.validateNama(null), 'Nama kos wajib diisi.');
      expect(KosValidators.validateNama('   '), 'Nama kos wajib diisi.');
      expect(KosValidators.validateNama('Kos Melati'), isNull);

      expect(KosValidators.validateArea(''), 'Area wajib diisi.');
      expect(KosValidators.validateArea('Singaraja'), isNull);

      expect(KosValidators.validateAlamat(' '), 'Alamat lengkap wajib diisi.');
      expect(KosValidators.validateAlamat('Jl. Udayana No. 1'), isNull);
    });

    test('memvalidasi harga > 0 bilangan bulat', () {
      expect(KosValidators.validateHarga(''), 'Harga per bulan wajib diisi.');
      expect(
        KosValidators.validateHarga('abc'),
        'Harga harus berupa bilangan bulat.',
      );
      expect(KosValidators.validateHarga('0'), 'Harga harus lebih dari 0.');
      expect(
        KosValidators.validateHarga('-500000'),
        'Harga harus lebih dari 0.',
      );
      expect(KosValidators.validateHarga('750000'), isNull);
    });

    test('memvalidasi jumlah kamar >= 0 bilangan bulat', () {
      expect(
        KosValidators.validateKamarTersedia(''),
        'Jumlah kamar tersedia wajib diisi.',
      );
      expect(
        KosValidators.validateKamarTersedia('dua'),
        'Jumlah kamar harus berupa bilangan bulat.',
      );
      expect(
        KosValidators.validateKamarTersedia('-1'),
        'Jumlah kamar tidak boleh kurang dari 0.',
      );
      expect(KosValidators.validateKamarTersedia('0'), isNull);
      expect(KosValidators.validateKamarTersedia('5'), isNull);
    });

    test('memvalidasi kontak minimal 8 digit angka', () {
      expect(
        KosValidators.validateKontak(''),
        'Nomor WhatsApp / telepon wajib diisi.',
      );
      expect(
        KosValidators.validateKontak('0812-3456'),
        'Nomor kontak hanya boleh berisi angka.',
      );
      expect(
        KosValidators.validateKontak('08123ab'),
        'Nomor kontak hanya boleh berisi angka.',
      );
      expect(
        KosValidators.validateKontak('1234567'),
        'Nomor kontak minimal 8 digit angka.',
      );
      expect(KosValidators.validateKontak('12345678'), isNull);
      expect(KosValidators.validateKontak('081234567890'), isNull);
    });
  });

  group('KosProvider.insertKos (unit test)', () {
    late _FakeInsertKosRepository repository;
    late KosProvider provider;

    setUp(() {
      repository = _FakeInsertKosRepository();
      provider = KosProvider(repository);
    });

    test('insertKos sukses menyimpan kos dan menyinkronkan Kos Saya serta daftar publik', () async {
      await provider.loadAllKos();
      await provider.loadMyKos('owner-1');
      expect(provider.state, KosViewState.empty);
      expect(provider.myKosState, KosViewState.empty);

      final created = await provider.insertKos(
        ownerId: 'owner-1',
        nama: 'Kos Baru',
        area: 'Kampus Tengah',
        alamat: 'Jl. Merdeka No. 9',
        harga: 900000,
        kamarTersedia: 3,
        fasilitas: const ['WiFi', 'AC'],
        kontak: '081234567890',
      );

      expect(created, isNotNull);
      expect(created!.ownerId, 'owner-1');
      expect(provider.myKosState, KosViewState.data);
      expect(provider.myKosList.map((k) => k.nama), ['Kos Baru']);
      expect(provider.state, KosViewState.data);
      expect(provider.kosList.map((k) => k.nama), ['Kos Baru']);
      expect(provider.submitErrorMessage, isNull);
    });

    test('insertKos menangani error koneksi dan RLS tanpa crash', () async {
      repository.insertError = TimeoutException('timeout');
      final timedOut = await provider.insertKos(
        ownerId: 'owner-1',
        nama: 'Kos Gagal',
        area: 'Panji',
        alamat: 'Jl. Panji',
        harga: 500000,
        kamarTersedia: 1,
        fasilitas: const [],
        kontak: '081234567890',
      );

      expect(timedOut, isNull);
      expect(provider.submitErrorMessage, contains('batas waktu'));

      repository.insertError = const PostgrestException(
        message: 'new row violates row-level security policy',
        code: '42501',
      );
      final denied = await provider.insertKos(
        ownerId: 'owner-2',
        nama: 'Kos Ditolak',
        area: 'Panji',
        alamat: 'Jl. Panji',
        harga: 500000,
        kamarTersedia: 1,
        fasilitas: const [],
        kontak: '081234567890',
      );

      expect(denied, isNull);
      expect(provider.submitErrorMessage, contains('tidak memiliki izin'));
    });
  });

  group('KosFormScreen widget & integrasi', () {
    late _FakeAuthRepository authRepository;
    late AuthProvider authProvider;
    late _FakeInsertKosRepository kosRepository;
    late KosProvider kosProvider;

    setUp(() {
      authRepository = _FakeAuthRepository(_sampleUser(id: 'owner-1'));
      authProvider = AuthProvider(authRepository);
      kosRepository = _FakeInsertKosRepository();
      kosProvider = KosProvider(kosRepository);
    });

    tearDown(() async {
      authProvider.dispose();
      await authRepository.close();
    });

    testWidgets(
      'US06-AC3: menolak input kosong, harga <= 0, kamar < 0, dan kontak tidak valid',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
            child: const KosFormScreen(),
          ),
        );

        await tester.ensureVisible(find.widgetWithText(FilledButton, 'Simpan Kos'));
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan Kos'));
        await tester.pumpAndSettle();

        expect(find.text('Nama kos wajib diisi.'), findsOneWidget);
        expect(find.text('Area wajib diisi.'), findsOneWidget);
        expect(find.text('Alamat lengkap wajib diisi.'), findsOneWidget);
        expect(find.text('Harga per bulan wajib diisi.'), findsOneWidget);
        expect(find.text('Jumlah kamar tersedia wajib diisi.'), findsOneWidget);
        expect(
          find.text('Nomor WhatsApp / telepon wajib diisi.'),
          findsOneWidget,
        );
        expect(kosRepository.insertCallCount, 0);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Harga per Bulan (IDR)'),
          '0',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Jumlah Kamar Tersedia'),
          '-2',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nomor WhatsApp / Telepon'),
          '123abc',
        );

        await tester.ensureVisible(find.widgetWithText(FilledButton, 'Simpan Kos'));
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan Kos'));
        await tester.pumpAndSettle();

        expect(find.text('Harga harus lebih dari 0.'), findsOneWidget);
        expect(
          find.text('Jumlah kamar tidak boleh kurang dari 0.'),
          findsOneWidget,
        );
        expect(
          find.text('Nomor kontak hanya boleh berisi angka.'),
          findsOneWidget,
        );
        expect(kosRepository.insertCallCount, 0);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nomor WhatsApp / Telepon'),
          '1234567',
        );
        await tester.ensureVisible(find.widgetWithText(FilledButton, 'Simpan Kos'));
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan Kos'));
        await tester.pumpAndSettle();

        expect(find.text('Nomor kontak minimal 8 digit angka.'), findsOneWidget);
        expect(kosRepository.insertCallCount, 0);
      },
    );

    testWidgets(
      'US06-AC2: menyimpan kos baru dari MyKosScreen dan langsung muncul di Kos Saya & Jelajah',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
            child: const MyKosScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Belum ada kos milik Anda'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Tambah Kos'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Kos'),
          'Kos Cempaka Asri',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Area'),
          'Singaraja',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Alamat Lengkap'),
          'Jl. Ahmad Yani No. 25',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Harga per Bulan (IDR)'),
          '1100000',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Jumlah Kamar Tersedia'),
          '4',
        );

        await tester.ensureVisible(find.widgetWithText(FilterChip, 'WiFi'));
        await tester.tap(find.widgetWithText(FilterChip, 'WiFi'));
        await tester.tap(find.widgetWithText(FilterChip, 'AC'));

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nomor WhatsApp / Telepon'),
          '081234567890',
        );

        await tester.ensureVisible(find.widgetWithText(FilledButton, 'Simpan Kos'));
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan Kos'));
        await tester.pumpAndSettle();

        expect(kosRepository.insertCallCount, 1);
        expect(kosRepository.storedItems.single.ownerId, 'owner-1');
        expect(kosRepository.storedItems.single.fasilitas, ['WiFi', 'AC']);
        expect(find.text('Kos Cempaka Asri'), findsOneWidget);

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
            child: const HomeScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kos Cempaka Asri'), findsOneWidget);
        expect(find.text('Rp 1.100.000 / bulan'), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan pesan error saat insertKos gagal dan tetap di KosFormScreen',
      (WidgetTester tester) async {
        kosRepository.insertError = Exception('network error');

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            kosProvider: kosProvider,
            child: const KosFormScreen(),
          ),
        );

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Kos'),
          'Kos Anggrek',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Area'),
          'Buleleng',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Alamat Lengkap'),
          'Jl. Kartini No. 4',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Harga per Bulan (IDR)'),
          '800000',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Jumlah Kamar Tersedia'),
          '2',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nomor WhatsApp / Telepon'),
          '081234567890',
        );

        await tester.ensureVisible(find.widgetWithText(FilledButton, 'Simpan Kos'));
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan Kos'));
        await tester.pumpAndSettle();

        expect(find.text('Simpan Kos'), findsOneWidget);
        expect(find.textContaining('Gagal menyimpan data kos'), findsOneWidget);
      },
    );
  });
}
