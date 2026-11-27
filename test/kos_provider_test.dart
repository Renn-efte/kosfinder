import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeKosRepository implements KosRepository {
  List<Kos> items = const [];
  Kos? detailItem;
  Object? errorToThrow;

  @override
  SupabaseClient? get client => null;

  @override
  Duration get timeout => const Duration(seconds: 15);

  @override
  Future<List<Kos>> fetchAllKos() async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return items;
  }

  @override
  Future<Kos?> fetchKosById(String id) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return detailItem;
  }
}

Kos _sampleKos({String id = 'kos-1', int kamarTersedia = 2}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    nama: 'Kos Mawar',
    area: 'Kampus Tengah',
    alamat: 'Jl. Dewi Sartika No. 5',
    harga: 750000,
    kamarTersedia: kamarTersedia,
    fasilitas: const ['WiFi', 'Kasur'],
    kontak: '081234567890',
    createdAt: DateTime.utc(2026, 11, 27, 12),
  );
}

void main() {
  late FakeKosRepository repository;
  late KosProvider provider;

  setUp(() {
    repository = FakeKosRepository();
    provider = KosProvider(repository);
  });

  group('KosProvider daftar kos', () {
    test('state awal adalah initial dengan list kosong', () {
      expect(provider.state, KosViewState.initial);
      expect(provider.kosList, isEmpty);
      expect(provider.errorMessage, isNull);
    });

    test('loadAllKos bertransisi loading -> data saat ada kos', () async {
      final states = <KosViewState>[];
      provider.addListener(() => states.add(provider.state));

      repository.items = [_sampleKos()];
      await provider.loadAllKos();

      expect(states, [KosViewState.loading, KosViewState.data]);
      expect(provider.kosList.length, 1);
      expect(provider.kosList.first.nama, 'Kos Mawar');
      expect(provider.errorMessage, isNull);
    });

    test('loadAllKos bertransisi loading -> empty saat database kosong', () async {
      final states = <KosViewState>[];
      provider.addListener(() => states.add(provider.state));

      repository.items = const [];
      await provider.loadAllKos();

      expect(states, [KosViewState.loading, KosViewState.empty]);
      expect(provider.kosList, isEmpty);
      expect(provider.errorMessage, isNull);
    });

    test('loadAllKos bertransisi loading -> error saat gagal dan bisa Coba Lagi', () async {
      final states = <KosViewState>[];
      provider.addListener(() => states.add(provider.state));

      repository.errorToThrow = TimeoutException('timeout');
      await provider.loadAllKos();

      expect(states, [KosViewState.loading, KosViewState.error]);
      expect(provider.errorMessage, isNotNull);
      expect(provider.errorMessage, contains('batas waktu'));

      repository.errorToThrow = null;
      repository.items = [_sampleKos(kamarTersedia: 0)];
      await provider.loadAllKos();

      expect(provider.state, KosViewState.data);
      expect(provider.errorMessage, isNull);
      expect(provider.kosList.single.isPenuh, isTrue);
    });
  });

  group('KosProvider detail kos', () {
    test('loadKosById bertransisi loading -> data saat kos ditemukan', () async {
      final states = <KosViewState>[];
      provider.addListener(() => states.add(provider.detailState));

      repository.detailItem = _sampleKos(id: 'kos-99');
      await provider.loadKosById('kos-99');

      expect(states, [KosViewState.loading, KosViewState.data]);
      expect(provider.selectedKos?.id, 'kos-99');
      expect(provider.detailErrorMessage, isNull);
    });

    test('loadKosById bertransisi loading -> empty saat kos null', () async {
      repository.detailItem = null;
      await provider.loadKosById('missing');

      expect(provider.detailState, KosViewState.empty);
      expect(provider.selectedKos, isNull);
      expect(provider.detailErrorMessage, 'Data kos tidak ditemukan.');
    });

    test('loadKosById bertransisi loading -> error saat gagal dan bisa Coba Lagi', () async {
      repository.errorToThrow = Exception('network failure');
      await provider.loadKosById('kos-1');

      expect(provider.detailState, KosViewState.error);
      expect(provider.detailErrorMessage, isNotNull);

      repository.errorToThrow = null;
      repository.detailItem = _sampleKos(id: 'kos-1');
      await provider.loadKosById('kos-1');

      expect(provider.detailState, KosViewState.data);
      expect(provider.selectedKos?.id, 'kos-1');
      expect(provider.detailErrorMessage, isNull);
    });
  });
}
