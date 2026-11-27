import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/utils/formatters.dart';

void main() {
  group('Kos model', () {
    final sampleJson = <String, dynamic>{
      'id': 'kos-1',
      'owner_id': 'owner-1',
      'nama': 'Kos Melati',
      'area': 'Singaraja',
      'alamat': 'Jl. Ahmad Yani No. 12',
      'harga': 850000,
      'kamar_tersedia': 3,
      'fasilitas': ['WiFi', 'AC', 'Parkir'],
      'kontak': '081234567890',
      'created_at': '2026-11-27T10:00:00.000Z',
    };

    test('fromJson mem-parsing seluruh field dengan benar', () {
      final kos = Kos.fromJson(sampleJson);

      expect(kos.id, 'kos-1');
      expect(kos.ownerId, 'owner-1');
      expect(kos.nama, 'Kos Melati');
      expect(kos.area, 'Singaraja');
      expect(kos.alamat, 'Jl. Ahmad Yani No. 12');
      expect(kos.harga, 850000);
      expect(kos.kamarTersedia, 3);
      expect(kos.fasilitas, ['WiFi', 'AC', 'Parkir']);
      expect(kos.kontak, '081234567890');
      expect(kos.createdAt, DateTime.utc(2026, 11, 27, 10));
      expect(kos.isPenuh, isFalse);
    });

    test('fromJson menangani fasilitas null atau kosong', () {
      final jsonWithoutFasilitas = Map<String, dynamic>.from(sampleJson)
        ..['fasilitas'] = null;

      final kos = Kos.fromJson(jsonWithoutFasilitas);
      expect(kos.fasilitas, isEmpty);
    });

    test('toJson menghasilkan key snake_case dan round-trip konsisten', () {
      final original = Kos.fromJson(sampleJson);
      final encoded = original.toJson();
      final decoded = Kos.fromJson(encoded);

      expect(encoded['owner_id'], 'owner-1');
      expect(encoded['kamar_tersedia'], 3);
      expect(encoded['created_at'], '2026-11-27T10:00:00.000Z');
      expect(decoded.id, original.id);
      expect(decoded.nama, original.nama);
      expect(decoded.harga, original.harga);
      expect(decoded.fasilitas, original.fasilitas);
      expect(decoded.createdAt, original.createdAt);
    });

    test('isPenuh bernilai true saat kamarTersedia 0 dan copyWith berfungsi', () {
      final kos = Kos.fromJson(sampleJson);
      final penuh = kos.copyWith(kamarTersedia: 0);

      expect(kos.isPenuh, isFalse);
      expect(penuh.isPenuh, isTrue);
      expect(penuh.nama, kos.nama);
    });
  });

  group('Formatters & konstanta fasilitas', () {
    test('kFasilitasKos berisi tepat 6 fasilitas tetap sesuai spesifikasi', () {
      expect(kFasilitasKos, const [
        'WiFi',
        'AC',
        'Kamar Mandi Dalam',
        'Kasur',
        'Lemari',
        'Parkir',
      ]);
      expect(kFasilitasKos.length, 6);
    });

    test('formatRupiah memformat nominal dengan pemisah ribuan titik', () {
      expect(formatRupiah(0), 'Rp 0');
      expect(formatRupiah(500), 'Rp 500');
      expect(formatRupiah(850000), 'Rp 850.000');
      expect(formatRupiah(1500000), 'Rp 1.500.000');
      expect(formatRupiah(12500000), 'Rp 12.500.000');
      expect(formatRupiah(-250000), '-Rp 250.000');
    });

    test('formatStatusKamar menampilkan Penuh saat 0 dan jumlah saat > 0', () {
      expect(formatStatusKamar(0), 'Penuh');
      expect(formatStatusKamar(-1), 'Penuh');
      expect(formatStatusKamar(1), '1 kamar tersedia');
      expect(formatStatusKamar(5), '5 kamar tersedia');
    });
  });
}
