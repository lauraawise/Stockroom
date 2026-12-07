import 'package:flutter/material.dart';

/// Memetakan kunci ikon kategori dari database ke Material Icon.
IconData categoryIconFromKey(String? key) {
  return switch (key) {
    'devices' => Icons.devices_outlined,
    'edit_note' => Icons.edit_note_rounded,
    'chair' => Icons.chair_outlined,
    'local_shipping' => Icons.local_shipping_outlined,
    'inventory_2' => Icons.inventory_2_outlined,
    'build' => Icons.build_outlined,
    _ => Icons.category_outlined,
  };
}

const Map<String, String> availableCategoryIcons = {
  'category': 'Umum',
  'devices': 'Elektronik',
  'edit_note': 'ATK',
  'chair': 'Perlengkapan',
  'local_shipping': 'Logistik',
  'inventory_2': 'Barang',
  'build': 'Perkakas',
};
