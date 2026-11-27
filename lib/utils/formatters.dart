/// Daftar 6 fasilitas tetap yang didukung KosFinder v1.
const List<String> kFasilitasKos = [
  'WiFi',
  'AC',
  'Kamar Mandi Dalam',
  'Kasur',
  'Lemari',
  'Parkir',
];

/// Memformat angka nominal menjadi string Rupiah, contoh: `Rp 1.500.000`.
String formatRupiah(int nominal) {
  final isNegative = nominal < 0;
  final digits = nominal.abs().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    if (i > 0 && remaining % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }

  return isNegative ? '-Rp ${buffer.toString()}' : 'Rp ${buffer.toString()}';
}

/// Memformat status ketersediaan kamar (`Penuh` jika `<= 0`).
String formatStatusKamar(int kamarTersedia) {
  if (kamarTersedia <= 0) {
    return 'Penuh';
  }
  return '$kamarTersedia kamar tersedia';
}
