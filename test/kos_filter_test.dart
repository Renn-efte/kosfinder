import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/utils/formatters.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FilterCall {
  const _FilterCall({
    required this.searchQuery,
    required this.maxHarga,
    required this.fasilitas,
  });

  final String searchQuery;
  final int? maxHarga;
  final List<String> fasilitas;
}

class _FakeFilterKosRepository
    implements KosRepository, KosFilterableRepository {
  List<Kos> items = const [];
  Object? errorToThrow;
  int fetchAllCalls = 0;
  final List<_FilterCall> filterCalls = [];
  Completer<List<Kos>>? pendingFilterCompleter;

  @override
  SupabaseClient? get client => null;

  @override
  Duration get timeout => const Duration(seconds: 15);

  @override
  Future<List<Kos>> fetchAllKos() async {
    fetchAllCalls++;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return items;
  }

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
    filterCalls.add(
      _FilterCall(
        searchQuery: searchQuery,
        maxHarga: maxHarga,
        fasilitas: List<String>.from(fasilitas),
      ),
    );
    if (pendingFilterCompleter != null) {
      return pendingFilterCompleter!.future;
    }
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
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
  int kamarTersedia = 2,
  List<String> fasilitas = const ['WiFi'],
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
    createdAt: DateTime.utc(2026, 11, 27, 12),
  );
}

List<Kos> _sampleDataset() => [
  _buildKos(
    id: 'kos-1',
    nama: 'Kos Mawar Indah',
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
    nama: 'Kos Harmoni',
    area: 'Banyuning',
    alamat: 'Gg. Mawar Putih No. 8',
    harga: 1200000,
    fasilitas: const ['WiFi', 'AC', 'Kasur', 'Parkir'],
  ),
  _buildKos(
    id: 'kos-4',
    nama: 'Wisma Putra',
    area: 'Panji',
    alamat: 'Jl. Raya Kampus Jinengdalem No. 3',
    harga: 650000,
    fasilitas: const ['Kasur', 'Lemari', 'Parkir'],
  ),
];

void main() {
  group('KosRepository helper query & filter', () {
    test('buildSearchOrFilter membangun filter OR case-insensitive untuk nama, area, alamat', () {
      expect(KosRepository.buildSearchOrFilter('   '), isEmpty);
      expect(
        KosRepository.buildSearchOrFilter('  Mawar '),
        'nama.ilike."%Mawar%",area.ilike."%Mawar%",alamat.ilike."%Mawar%"',
      );
    });

    test('escapeIlikeValue mengamankan karakter khusus PostgREST dan LIKE', () {
      expect(
        KosRepository.escapeIlikeValue(r'Jl. "A", 100%_test\1'),
        r'Jl. \"A\", 100\%\_test\\1',
      );
    });

    test('normalizeFasilitas memangkas spasi dan menghapus duplikat/kosong', () {
      expect(
        KosRepository.normalizeFasilitas([
          ' WiFi ',
          '',
          'AC',
          'WiFi',
          'Kamar Mandi Dalam',
        ]),
        ['WiFi', 'AC', 'Kamar Mandi Dalam'],
      );
    });

    test('filterKosLocally mendukung semua 6 fasilitas tetap dengan logika AND', () {
      final data = _sampleDataset();
      final filtered = KosRepository.filterKosLocally(
        data,
        fasilitas: kFasilitasKos,
      );

      expect(filtered.map((k) => k.id).toList(), ['kos-2']);
    });
  });

  group('KosProvider pencarian & filter', () {
    late _FakeFilterKosRepository repository;
    late KosProvider provider;

    setUp(() {
      repository = _FakeFilterKosRepository()..items = _sampleDataset();
      provider = KosProvider(repository);
    });

    test('state filter awal kosong dan hasActiveFilter bernilai false', () {
      expect(provider.searchQuery, '');
      expect(provider.maxHarga, isNull);
      expect(provider.selectedFasilitas, isEmpty);
      expect(provider.hasActiveFilter, isFalse);
    });

    test('US02-AC1: pencarian huruf besar/kecil cocok pada nama, area, dan alamat', () async {
      await provider.searchKos('MAWAR');
      expect(provider.state, KosViewState.data);
      expect(provider.searchQuery, 'MAWAR');
      expect(provider.hasActiveFilter, isTrue);
      expect(provider.kosList.map((k) => k.id).toList(), ['kos-1', 'kos-3']);

      await provider.searchKos('singaraja kota');
      expect(provider.state, KosViewState.data);
      expect(provider.kosList.map((k) => k.id).toList(), ['kos-2']);

      await provider.searchKos('ahmad yani');
      expect(provider.state, KosViewState.data);
      expect(provider.kosList.map((k) => k.id).toList(), ['kos-2']);
    });

    test('US02-AC2: pencarian yang tidak cocok menghasilkan state empty dengan filter tetap aktif', () async {
      await provider.searchKos('tidak-ada-kos');

      expect(provider.state, KosViewState.empty);
      expect(provider.kosList, isEmpty);
      expect(provider.hasActiveFilter, isTrue);
      expect(provider.searchQuery, 'tidak-ada-kos');
    });

    test('US03-AC1: kombinasi AND (teks + harga maksimal inklusif + fasilitas) menyaring dengan tepat', () async {
      await provider.applyFilter(
        searchQuery: 'mawar',
        maxHarga: 1200000,
        fasilitas: const ['WiFi', 'AC'],
      );

      expect(provider.state, KosViewState.data);
      expect(provider.kosList.map((k) => k.id).toList(), ['kos-3']);
      expect(provider.maxHarga, 1200000);
      expect(provider.selectedFasilitas, ['WiFi', 'AC']);
      expect(repository.filterCalls.single.searchQuery, 'mawar');
      expect(repository.filterCalls.single.maxHarga, 1200000);
      expect(repository.filterCalls.single.fasilitas, ['WiFi', 'AC']);
    });

    test('US03-AC1: kos yang hanya memiliki sebagian fasilitas terpilih tidak lolos logika AND', () async {
      await provider.applyFilter(
        fasilitas: const ['WiFi', 'AC', 'Kamar Mandi Dalam'],
      );

      expect(provider.state, KosViewState.data);
      expect(provider.kosList.map((k) => k.id).toList(), ['kos-2']);
    });

    test('US03-AC2: kombinasi filter tanpa hasil menghasilkan empty state', () async {
      await provider.applyFilter(
        searchQuery: 'mawar',
        maxHarga: 800000,
        fasilitas: const ['AC'],
      );

      expect(provider.state, KosViewState.empty);
      expect(provider.kosList, isEmpty);
      expect(provider.hasActiveFilter, isTrue);
    });

    test('applyFilter dengan clearMaxHarga hanya menghapus batas harga sambil mempertahankan filter lain', () async {
      await provider.applyFilter(
        searchQuery: 'mawar',
        maxHarga: 900000,
        fasilitas: const ['WiFi'],
      );
      expect(provider.kosList.map((k) => k.id).toList(), ['kos-1']);

      await provider.applyFilter(clearMaxHarga: true);
      expect(provider.maxHarga, isNull);
      expect(provider.searchQuery, 'mawar');
      expect(provider.selectedFasilitas, ['WiFi']);
      expect(provider.kosList.map((k) => k.id).toList(), ['kos-1', 'kos-3']);
    });

    test('resetFilter menghapus seluruh kriteria dan memuat ulang semua kos via fetchAllKos', () async {
      await provider.applyFilter(
        searchQuery: 'tidak-ada',
        maxHarga: 500000,
        fasilitas: const ['WiFi', 'AC'],
      );
      expect(provider.state, KosViewState.empty);
      expect(provider.hasActiveFilter, isTrue);

      await provider.resetFilter();

      expect(provider.state, KosViewState.data);
      expect(provider.hasActiveFilter, isFalse);
      expect(provider.searchQuery, '');
      expect(provider.maxHarga, isNull);
      expect(provider.selectedFasilitas, isEmpty);
      expect(provider.kosList.length, 4);
      expect(repository.fetchAllCalls, 1);
    });

    test('pencarian kosong memanggil fetchAllKos tanpa filter aktif', () async {
      await provider.searchKos('   ');

      expect(provider.hasActiveFilter, isFalse);
      expect(provider.state, KosViewState.data);
      expect(repository.fetchAllCalls, 1);
      expect(repository.filterCalls, isEmpty);
    });

    test('error saat filter mempertahankan kriteria aktif dan loadAllKos mengulang query filter', () async {
      repository.errorToThrow = TimeoutException('timeout');
      await provider.applyFilter(
        searchQuery: 'harmoni',
        maxHarga: 1500000,
        fasilitas: const ['AC'],
      );

      expect(provider.state, KosViewState.error);
      expect(provider.errorMessage, contains('batas waktu'));
      expect(provider.hasActiveFilter, isTrue);

      repository.errorToThrow = null;
      await provider.loadAllKos();

      expect(provider.state, KosViewState.data);
      expect(provider.kosList.map((k) => k.id).toList(), ['kos-3']);
      expect(repository.filterCalls.length, 2);
      expect(repository.fetchAllCalls, 0);
    });

    test('respons filter lama yang selesai belakangan tidak menimpa hasil pencarian terbaru', () async {
      final firstCompleter = Completer<List<Kos>>();
      repository.pendingFilterCompleter = firstCompleter;

      final firstFuture = provider.searchKos('lama');

      repository.pendingFilterCompleter = null;
      await provider.searchKos('pondok melati');
      expect(provider.kosList.map((k) => k.id).toList(), ['kos-2']);

      firstCompleter.complete([_sampleDataset().first]);
      await firstFuture;

      expect(provider.searchQuery, 'pondok melati');
      expect(provider.kosList.map((k) => k.id).toList(), ['kos-2']);
    });
  });
}
