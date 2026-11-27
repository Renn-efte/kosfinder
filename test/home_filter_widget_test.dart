import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:kosfinder/utils/formatters.dart';
import 'package:kosfinder/widgets/filter_sheet.dart';
import 'package:kosfinder/widgets/kos_card.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeKosRepository implements KosRepository, KosFilterableRepository {
  List<Kos> items = const [];

  @override
  SupabaseClient? get client => null;

  @override
  Duration get timeout => const Duration(seconds: 15);

  @override
  Future<List<Kos>> fetchAllKos() async => items;

  @override
  Future<Kos?> fetchKosById(String id) async {
    for (final kos in items) {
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
      items,
      searchQuery: searchQuery,
      maxHarga: maxHarga,
      fasilitas: fasilitas,
    );
  }
}

Kos _buildKos({
  required String id,
  required String nama,
  required String area,
  required String alamat,
  required int harga,
  List<String> fasilitas = const ['WiFi'],
}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    nama: nama,
    area: area,
    alamat: alamat,
    harga: harga,
    kamarTersedia: 2,
    fasilitas: fasilitas,
    kontak: '081234567890',
    createdAt: DateTime.utc(2026, 11, 27, 12),
  );
}

List<Kos> _sampleDataset() => [
  _buildKos(
    id: 'kos-1',
    nama: 'Kos Mawar',
    area: 'Kampus Tengah',
    alamat: 'Jl. Dewi Sartika No. 5',
    harga: 850000,
    fasilitas: const ['WiFi', 'Kasur', 'Lemari'],
  ),
  _buildKos(
    id: 'kos-2',
    nama: 'Pondok Melati',
    area: 'Singaraja Kota',
    alamat: 'Jl. Ahmad Yani No. 12',
    harga: 1500000,
    fasilitas: const [
      'WiFi',
      'AC',
      'Kamar Mandi Dalam',
      'Kasur',
      'Lemari',
      'Parkir',
    ],
  ),
  _buildKos(
    id: 'kos-3',
    nama: 'Kos Harmoni Mawar',
    area: 'Banyuning',
    alamat: 'Jl. Pulau Komodo No. 8',
    harga: 1150000,
    fasilitas: const ['WiFi', 'AC', 'Parkir'],
  ),
];

Widget _wrapHome(KosProvider provider) {
  return ChangeNotifierProvider<KosProvider>.value(
    value: provider,
    child: const MaterialApp(home: HomeScreen()),
  );
}

void main() {
  late _FakeKosRepository repository;
  late KosProvider provider;

  setUp(() {
    repository = _FakeKosRepository()..items = _sampleDataset();
    provider = KosProvider(repository);
  });

  group('HomeScreen pencarian & FilterSheet', () {
    testWidgets(
      'US02-AC1: mengetik kata kunci menyaring daftar secara case-insensitive',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapHome(provider));
        await tester.pumpAndSettle();

        expect(find.byType(KosCard), findsNWidgets(3));

        await tester.enterText(find.byType(TextField), 'MAWAR');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(find.byType(KosCard), findsNWidgets(2));
        expect(find.text('Kos Mawar'), findsOneWidget);
        expect(find.text('Kos Harmoni Mawar'), findsOneWidget);
        expect(find.text('Pondok Melati'), findsNothing);
      },
    );

    testWidgets(
      'US02-AC2: kata kunci yang tidak cocok menampilkan empty state filter dan tombol Reset Filter',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapHome(provider));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'kos-tidak-ada');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();

        expect(
          find.text('Tidak ada kos yang sesuai dengan pencarian atau filter.'),
          findsOneWidget,
        );
        expect(find.text('Reset Filter'), findsOneWidget);

        await tester.tap(find.text('Reset Filter'));
        await tester.pumpAndSettle();

        expect(find.byType(KosCard), findsNWidgets(3));
        expect(provider.hasActiveFilter, isFalse);
      },
    );

    testWidgets(
      'US03-AC1: FilterSheet menampilkan 6 chip fasilitas tetap dan menerapkan kombinasi AND',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapHome(provider));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'mawar');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Filter'));
        await tester.pumpAndSettle();

        expect(find.byType(FilterSheet), findsOneWidget);
        for (final fasilitas in kFasilitasKos) {
          expect(find.widgetWithText(FilterChip, fasilitas), findsOneWidget);
        }

        await tester.enterText(
          find.widgetWithText(TextField, 'Harga Maksimal (Rp / bulan)'),
          '1200000',
        );
        await tester.tap(find.widgetWithText(FilterChip, 'WiFi'));
        await tester.tap(find.widgetWithText(FilterChip, 'AC'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();

        expect(find.byType(KosCard), findsOneWidget);
        expect(find.text('Kos Harmoni Mawar'), findsOneWidget);
        expect(find.text('Filter (3)'), findsOneWidget);
        expect(find.text('Maks Rp 1.200.000'), findsOneWidget);
      },
    );

    testWidgets(
      'US03-AC2: kombinasi filter tanpa hasil menampilkan pesan kosong dan tombol Reset Filter bekerja',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapHome(provider));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Filter'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'Harga Maksimal (Rp / bulan)'),
          '500000',
        );
        await tester.tap(find.widgetWithText(FilterChip, 'Kamar Mandi Dalam'));
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();

        expect(
          find.text('Tidak ada kos yang sesuai dengan pencarian atau filter.'),
          findsOneWidget,
        );
        expect(find.text('Reset Filter'), findsOneWidget);

        await tester.tap(find.text('Reset Filter'));
        await tester.pumpAndSettle();

        expect(find.byType(KosCard), findsNWidgets(3));
        expect(find.text('Filter'), findsOneWidget);
      },
    );

    testWidgets(
      'FilterSheet menolak harga maksimal <= 0 dan tombol Reset membersihkan input sheet',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapHome(provider));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Filter'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'Harga Maksimal (Rp / bulan)'),
          '0',
        );
        await tester.tap(find.widgetWithText(FilterChip, 'WiFi'));
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();

        expect(
          find.text('Masukkan harga maksimal lebih dari 0.'),
          findsOneWidget,
        );
        expect(find.byType(FilterSheet), findsOneWidget);

        await tester.tap(find.text('Reset'));
        await tester.pumpAndSettle();

        final chip = tester.widget<FilterChip>(
          find.widgetWithText(FilterChip, 'WiFi'),
        );
        expect(chip.selected, isFalse);
        expect(
          find.text('Masukkan harga maksimal lebih dari 0.'),
          findsNothing,
        );
      },
    );
  });
}
