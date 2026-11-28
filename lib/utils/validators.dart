/// Validator input formulir data kos.
class KosValidators {
  KosValidators._();

  /// Memvalidasi field teks wajib agar tidak kosong setelah trim.
  static String? validateRequiredText(
    String? value, {
    required String fieldLabel,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$fieldLabel wajib diisi.';
    }
    return null;
  }

  /// Memvalidasi nama kos (wajib diisi).
  static String? validateNama(String? value) {
    return validateRequiredText(value, fieldLabel: 'Nama kos');
  }

  /// Memvalidasi area/lokasi kos (wajib diisi).
  static String? validateArea(String? value) {
    return validateRequiredText(value, fieldLabel: 'Area');
  }

  /// Memvalidasi alamat lengkap kos (wajib diisi).
  static String? validateAlamat(String? value) {
    return validateRequiredText(value, fieldLabel: 'Alamat lengkap');
  }

  /// Memvalidasi harga per bulan (`integer > 0`).
  static String? validateHarga(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Harga per bulan wajib diisi.';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Harga harus berupa bilangan bulat.';
    }
    if (parsed <= 0) {
      return 'Harga harus lebih dari 0.';
    }
    return null;
  }

  /// Memvalidasi jumlah kamar tersedia (`integer >= 0`).
  static String? validateKamarTersedia(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Jumlah kamar tersedia wajib diisi.';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Jumlah kamar harus berupa bilangan bulat.';
    }
    if (parsed < 0) {
      return 'Jumlah kamar tidak boleh kurang dari 0.';
    }
    return null;
  }

  /// Memvalidasi nomor WhatsApp / telepon (hanya angka, minimal 8 digit).
  static String? validateKontak(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nomor WhatsApp / telepon wajib diisi.';
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(trimmed)) {
      return 'Nomor kontak hanya boleh berisi angka.';
    }
    if (trimmed.length < 8) {
      return 'Nomor kontak minimal 8 digit angka.';
    }
    return null;
  }
}
