/// Kumpulan validator formulir dengan pesan berbahasa Indonesia.
class AppValidators {
  AppValidators._();

  static String? requiredField(String? value, [String label = 'Kolom ini']) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email wajib diisi';
    }
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(value.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi wajib diisi';
    }
    if (value.length < 6) {
      return 'Kata sandi minimal 6 karakter';
    }
    return null;
  }

  static String? sku(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'SKU wajib diisi';
    }
    if (value.trim().length < 3) {
      return 'SKU minimal 3 karakter';
    }
    return null;
  }

  static String? nonNegativeInt(String? value, [String label = 'Nilai']) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null) {
      return '$label harus berupa angka bulat';
    }
    if (parsed < 0) {
      return '$label tidak boleh negatif';
    }
    return null;
  }

  static String? positiveInt(String? value, [String label = 'Jumlah']) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed < 1) {
      return '$label minimal 1';
    }
    return null;
  }

  static String? price(String? value, {bool required = true}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? 'Harga wajib diisi' : null;
    }
    final parsed = double.tryParse(trimmed.replaceAll('.', '').replaceAll(',', '.'));
    if (parsed == null || parsed < 0) {
      return 'Masukkan nominal harga yang valid';
    }
    return null;
  }
}
