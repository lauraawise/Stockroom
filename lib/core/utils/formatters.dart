import 'package:intl/intl.dart';

/// Utilitas pemformatan mata uang IDR dan tanggal berbahasa Indonesia.
class AppFormatters {
  AppFormatters._();

  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _numberFormat = NumberFormat.decimalPattern('id_ID');

  static String rupiah(num value) => _idrFormat.format(value);

  static String compactRupiah(num value) {
    final abs = value.abs();
    if (abs >= 1000000000) {
      return 'Rp ${(value / 1000000000).toStringAsFixed(1).replaceAll('.', ',')} M';
    }
    if (abs >= 1000000) {
      return 'Rp ${(value / 1000000).toStringAsFixed(1).replaceAll('.', ',')} jt';
    }
    if (abs >= 1000) {
      return 'Rp ${(value / 1000).toStringAsFixed(0)} rb';
    }
    return rupiah(value);
  }

  static String number(num value) => _numberFormat.format(value);

  static String dateHeader(DateTime date) {
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    final local = date.toLocal();
    return '${days[local.weekday - 1]}, ${local.day} ${months[local.month - 1]} ${local.year}';
  }

  static String shortDate(DateTime date) {
    final local = date.toLocal();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}';
  }

  static String dateTime(DateTime date) {
    final local = date.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${shortDate(local)}, $hh:$mm';
  }
}
