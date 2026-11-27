import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/detail_kos_screen.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:kosfinder/widgets/kos_card.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeKosRepository implements KosRepository {
  List<Kos> items = const [];
  Kos? detailItem;
  Object? errorToThrow;
  Completer<Kos?>? pendingDetailCompleter;

  @override
  SupabaseClient? get client => null;

  @override
  Duration get timeout => const Duration(seconds: 15);

  @override
  Future<List<Kos>> fetchAllKos() async => items;

  @override
  Future<Kos?> fetchKosById(String id) {
    if (pendingDetailCompleter != null) {
      return pendingDetailCompleter!.future;
    }
    if (errorToThrow != null) {
      return Future.error(errorToThrow!);
    }
    return Future.value(detailItem);
  }
}

Kos _sampleKos({
  String id = 'kos-1',
  int kamarTersedia = 3,
  List<String> fasilitas = const ['WiFi', 'AC', 'Kamar Mandi Dalam'],
}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    nama: 'Kos Harmoni',
    area: 'Singaraja Kota',
    alamat: 'Jl. Diponegoro No. 45, Singaraja',
    harga: 1350000,
    kamarTersedia: kamarTersedia,
    fasilitas: fasilitas,
    kontak: '081234567890',
    createdAt: DateTime.utc(2026, 11, 27, 14),
  );
}

Widget _wrapWithProvider(KosProvider provider, Widget child) {
  return ChangeNotifierProvider<KosProvider>.value(
    value: provider,
    child: MaterialApp(home: child),
  );
}

void main() {
  late _FakeKosRepository repository;
  late KosProvider provider;

  setUp(() {
    repository = _FakeKosRepository();
    provider = KosProvider(repository);
  });

  group('DetailKosScreen', () {
    testWidgets('menampilkan loading indicator saat memuat detail kos', (
      WidgetTester tester,
    ) async {
      repository.pendingDetailCompleter = Completer<Kos?>();

      await tester.pumpWidget(
        _wrapWithProvider(provider, const DetailKosScreen(kosId: 'kos-1')),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      repository.pendingDetailCompleter!.complete(_sampleKos());
      await tester.pumpAndSettle();
    });

    testWidgets(
      'US04-AC1: menampilkan field lengkap dan kontak sebagai teks biasa tanpa tombol aksi',
      (WidgetTester tester) async {
        repository.detailItem = _sampleKos();

        await tester.pumpWidget(
          _wrapWithProvider(provider, const DetailKosScreen(kosId: 'kos-1')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kos Harmoni'), findsOneWidget);
        expect(find.text('Singaraja Kota'), findsOneWidget);
        expect(find.text('Jl. Diponegoro No. 45, Singaraja'), findsOneWidget);
        expect(find.text('Rp 1.350.000 / bulan'), findsOneWidget);
        expect(find.text('3 kamar tersedia'), findsOneWidget);
        expect(find.text('WiFi'), findsOneWidget);
        expect(find.text('AC'), findsOneWidget);
        expect(find.text('Kamar Mandi Dalam'), findsOneWidget);
        expect(find.text('081234567890'), findsOneWidget);
        expect(find.byType(FilledButton), findsNothing);
        expect(find.byType(ElevatedButton), findsNothing);
        expect(find.byType(TextButton), findsNothing);
      },
    );

    testWidgets('US04-AC1: menampilkan label Penuh jika kamarTersedia 0', (
      WidgetTester tester,
    ) async {
      repository.detailItem = _sampleKos(kamarTersedia: 0, fasilitas: const []);

      await tester.pumpWidget(
        _wrapWithProvider(provider, const DetailKosScreen(kosId: 'kos-1')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Penuh'), findsOneWidget);
      expect(find.text('Tidak ada fasilitas tercantum.'), findsOneWidget);
    });

    testWidgets(
      'US04-AC2: menampilkan error koneksi dan tombol Coba Lagi yang memuat ulang detail',
      (WidgetTester tester) async {
        repository.errorToThrow = TimeoutException('timeout');

        await tester.pumpWidget(
          _wrapWithProvider(provider, const DetailKosScreen(kosId: 'kos-1')),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('batas waktu'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);

        repository.errorToThrow = null;
        repository.detailItem = _sampleKos();

        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();

        expect(find.text('Kos Harmoni'), findsOneWidget);
        expect(find.text('081234567890'), findsOneWidget);
      },
    );

    testWidgets('menampilkan pesan tidak ditemukan saat data kos null', (
      WidgetTester tester,
    ) async {
      repository.detailItem = null;

      await tester.pumpWidget(
        _wrapWithProvider(provider, const DetailKosScreen(kosId: 'kos-404')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Data kos tidak ditemukan.'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });

    testWidgets('navigasi dari KosCard di HomeScreen membuka DetailKosScreen', (
      WidgetTester tester,
    ) async {
      final kos = _sampleKos(id: 'kos-nav');
      repository.items = [kos];
      repository.detailItem = kos;

      await tester.pumpWidget(
        _wrapWithProvider(provider, const HomeScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Jl. Diponegoro No. 45, Singaraja'), findsNothing);

      await tester.tap(find.byType(KosCard));
      await tester.pumpAndSettle();

      expect(find.byType(DetailKosScreen), findsOneWidget);
      expect(find.text('Jl. Diponegoro No. 45, Singaraja'), findsOneWidget);
      expect(find.text('081234567890'), findsOneWidget);
    });
  });
}
