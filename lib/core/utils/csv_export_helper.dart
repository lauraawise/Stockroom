import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Menyimpan konten CSV menjadi berkas `.csv` dan membuka menu Simpan/Bagikan sistem.
Future<bool> exportCsvAsFile(String csvContent, {String? fileName}) async {
  if (kIsWeb) return false;
  try {
    final now = DateTime.now();
    final name = fileName ??
        'stockroom-laporan-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.csv';
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$name');
    await file.writeAsString(csvContent, flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv', name: name)],
      subject: 'Laporan Inventaris Stockroom',
    );
    return true;
  } catch (_) {
    return false;
  }
}
