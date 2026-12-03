import 'package:flutter/material.dart';

class CategoryOption {
  final String name;
  final IconData icon;

  const CategoryOption(this.name, this.icon);
}

const List<CategoryOption> appCategories = [
  CategoryOption('Dompet & Tas', Icons.account_balance_wallet_outlined),
  CategoryOption('Dokumen & Kartu', Icons.badge_outlined),
  CategoryOption('Elektronik', Icons.devices_outlined),
  CategoryOption('Kunci', Icons.key_outlined),
  CategoryOption('Aksesori & Pakaian', Icons.checkroom_outlined),
  CategoryOption('Helm & Kendaraan', Icons.sports_motorsports_outlined),
  CategoryOption('Tumbler & Barang Harian', Icons.local_drink_outlined),
  CategoryOption('Hewan Peliharaan', Icons.pets_outlined),
  CategoryOption('Lainnya', Icons.category_outlined),
];

/// Normalisasi kategori lama agar tetap cocok dengan daftar kategori terbaru.
String normalizeCategory(String raw) {
  final trimmed = raw.trim();
  if (trimmed.toLowerCase() == 'dompet') {
    return 'Dompet & Tas';
  }
  return trimmed.isEmpty ? 'Lainnya' : trimmed;
}

IconData categoryIconFor(String category) {
  final normalized = normalizeCategory(category).toLowerCase();
  for (final opt in appCategories) {
    if (opt.name.toLowerCase() == normalized) {
      return opt.icon;
    }
  }
  return Icons.category_outlined;
}
