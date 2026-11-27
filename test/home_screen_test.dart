import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:kosfinder/widgets/kos_card.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeKosRepository implements KosRepository {
  List<Kos> items = const [];
  Object? errorToThrow;
  Completer<List<Kos>>? pendingCompleter;

  @override
  SupabaseClient? get client => null;

  @override
  Duration get timeout => const Duration(seconds: 15);

  @override
  Future<List<Kos>> fetchAllKos() {
    if (pendingCompleter != null) {
      return pendingCompleter!.future;
    }
    if (errorToThrow != null) {
      return Future.error(errorToThrow!);
    }
    return Future.value(items);
  }

  @override
  Future<Kos?> fetchKosById(String id) async => null;
}

Kos _buildKos({
  required String id,
  required String nama,
  required String area,
  required String alamat,
  required int harga,
  required int kamarTersedia,
  List<String> fasilitas = const ['WiFi', 'AC'],
  DateTime? createdAt,
}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    nama: nama,
    area: area,
    alamat: alamat,
    harga: harga,
    kamarTersedia: kamarTersedia,
    fasilitas: fasilitas,
    kontak: '081234567890',
    createdAt: createdAt ?? DateTime.utc(2026, 11, 27, 12),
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

  group('HomeScreen & KosCard', () {
    testWidgets('menampilkan loading indicator saat memuat daftar kos', (
      WidgetTester tester,
    ) async {
      repository.pendingCompleter = Completer<List<Kos>>();

      await tester.pumpWidget(_wrapWithProvider(provider, const HomeScreen()));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      repository.pendingCompleter!.complete(const []);
      await tester.pumpAndSettle();
    });

    testWidgets(
      'US01-AC1: menampilkan daftar kos berurutan, status Penuh jika 0, tanpa alamat lengkap',
      (WidgetTester tester) async {
        repository.items = [
          _buildKos(
            id: 'kos-baru',
            nama: 'Kos Baru',
            area: 'Buleleng',
            alamat: 'Jl. Rahasia Lengkap No. 99',
            harga: 1200000,
            kamarTersedia: 2,
            fasilitas: const ['WiFi', 'AC', 'Kasur', 'Parkir'],
            createdAt: DateTime.utc(2026, 11, 27, 15),
          ),
          _buildKos(
            id: 'kos-lama',
            nama: 'Kos Lama',
            area: 'Singaraja',
            alamat: 'Jl. Lainnya No. 1',
            harga: 750000,
            kamarTersedia: 0,
            fasilitas: const ['WiFi'],
            createdAt: DateTime.utc(2026, 11, 26, 10),
          ),
        ];

        await tester.pumpWidget(
          _wrapWithProvider(provider, const HomeScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.byType(KosCard), findsNWidgets(2));
        expect(find.text('Kos Baru'), findsOneWidget);
        expect(find.text('Buleleng'), findsOneWidget);
        expect(find.text('Rp 1.200.000 / bulan'), findsOneWidget);
        expect(find.text('2 kamar tersedia'), findsOneWidget);
        expect(find.text('+1 lainnya'), findsOneWidget);

        expect(find.text('Kos Lama'), findsOneWidget);
        expect(find.text('Penuh'), findsOneWidget);

        expect(find.text('Jl. Rahasia Lengkap No. 99'), findsNothing);
        expect(find.text('Jl. Lainnya No. 1'), findsNothing);

        final baruY = tester.getTopLeft(find.text('Kos Baru')).dy;
        final lamaY = tester.getTopLeft(find.text('Kos Lama')).dy;
        expect(baruY, lessThan(lamaY));
      },
    );

    testWidgets('US01-AC2: menampilkan empty state saat belum ada data kos', (
      WidgetTester tester,
    ) async {
      repository.items = const [];

      await tester.pumpWidget(_wrapWithProvider(provider, const HomeScreen()));
      await tester.pumpAndSettle();

      expect(
        find.text('Belum ada data kos yang tersedia.'),
        findsOneWidget,
      );
      expect(find.byType(KosCard), findsNothing);
    });

    testWidgets(
      'US01-AC3: menampilkan pesan error dan tombol Coba Lagi yang dapat memuat ulang data',
      (WidgetTester tester) async {
        repository.errorToThrow = Exception('network error');

        await tester.pumpWidget(
          _wrapWithProvider(provider, const HomeScreen()),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Gagal memuat data kos'),
          findsOneWidget,
        );
        expect(find.text('Coba Lagi'), findsOneWidget);

        repository.errorToThrow = null;
        repository.items = [
          _buildKos(
            id: 'kos-1',
            nama: 'Kos Pulih',
            area: 'Kampus Tengah',
            alamat: 'Jl. Merdeka No. 10',
            harga: 900000,
            kamarTersedia: 4,
          ),
        ];

        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();

        expect(find.text('Kos Pulih'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsNothing);
      },
    );

    testWidgets('KosCard meneruskan callback onTap saat diketuk', (
      WidgetTester tester,
    ) async {
      var tapped = false;
      final kos = _buildKos(
        id: 'kos-tap',
        nama: 'Kos Ketuk',
        area: 'Panji',
        alamat: 'Jl. Panji No. 3',
        harga: 650000,
        kamarTersedia: 1,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KosCard(
              kos: kos,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(KosCard));
      expect(tapped, isTrue);
    });
  });
}
