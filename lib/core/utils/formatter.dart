// lib/core/utils/formatter.dart
//
// Helper terpusat untuk format Rupiah dan tanggal.
// Import ini di semua screen, jangan tulis ulang di masing-masing file.

import 'package:intl/intl.dart';

class Formatter {
  Formatter._(); // class tidak perlu di-instansiasi

  // ─── CURRENCY ───────────────────────────────────────────────

  static final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  /// Format angka ke Rupiah: 10000 → "Rp10.000"
  static String rupiah(int amount) => _currency.format(amount);

  /// Format angka ke Rupiah tanpa simbol: 10000 → "10.000"
  static String rupiahNoSymbol(int amount) =>
      NumberFormat('#,###', 'id_ID').format(amount);

  // ─── DATE & TIME ────────────────────────────────────────────

  /// Format ISO string ke tanggal pendek: "2024-11-01T10:30:00" → "01/11/2024"
  static String shortDate(String isoString) {
    final dt = DateTime.tryParse(isoString);
    if (dt == null) return '-';
    return DateFormat('dd/MM/yyyy').format(dt);
  }

  /// Format ISO string ke tanggal + waktu: → "01/11/2024 10:30"
  static String dateTime(String isoString) {
    final dt = DateTime.tryParse(isoString);
    if (dt == null) return '-';
    return DateFormat('dd/MM/yyyy HH:mm').format(dt);
  }

  /// Format DateTime ke string untuk query SQLite: → "2024-11-01"
  static String toSqlDate(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

  /// Format tanggal panjang (untuk laporan): → "01 November 2024"
  static String longDate(DateTime dt) =>
      DateFormat('dd MMMM yyyy', 'id_ID').format(dt);

  // ─── NUMBER ─────────────────────────────────────────────────

  /// Bulatkan ke kelipatan: roundUp(12500, 5000) → 15000
  static int roundUp(int amount, int multiple) {
    if (multiple == 0) return amount;
    return ((amount / multiple).ceil()) * multiple;
  }

  /// Buat pilihan nominal uang bayar dari total
  static List<int> quickAmounts(int total) {
    final options = {
      total,
      roundUp(total, 1000),
      roundUp(total, 5000),
      roundUp(total, 10000),
      roundUp(total, 50000),
      roundUp(total, 100000),
    };
    // Hapus duplikat, urutkan, ambil 4 terkecil
    final sorted = options.toList()..sort();
    return sorted.take(4).toList();
  }
}