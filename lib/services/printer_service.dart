// lib/services/printer_service.dart
//
// print_bluetooth_thermal  → koneksi & kirim bytes ke printer
// esc_pos_utils_plus       → format ESC/POS (Generator, PosStyles, dll)
//
// API yang benar:
//   PrintBluetoothThermal.writeBytes(List<int> bytes)  ← positional, bukan named
//   Tidak ada LineText, tidak ada contentToBytes

import 'package:flutter/foundation.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import '../core/models/order.dart';
import '../core/utils/permission_helper.dart';
import 'database_service.dart';

class PrinterService {
  static final PrinterService _instance = PrinterService._internal();
  factory PrinterService() => _instance;
  PrinterService._internal();

  BluetoothInfo? _selectedPrinter;

  bool get hasPrinter => _selectedPrinter != null;
  String get printerName => _selectedPrinter?.name ?? 'Printer';

  // ─── SCAN & CONNECT ──────────────────────────────────────────

  Future<List<BluetoothInfo>> getPairedDevices() async {
    final hasPermission = await PermissionHelper.requestBluetoothPermissions();
    if (!hasPermission) throw Exception('Permission Bluetooth ditolak.');

    final bool btEnabled = await PrintBluetoothThermal.bluetoothEnabled;
    if (!btEnabled) {
      throw Exception('Bluetooth tidak aktif. Nyalakan Bluetooth terlebih dahulu.');
    }

    return await PrintBluetoothThermal.pairedBluetooths;
  }

  Future<bool> selectAndConnect(BluetoothInfo device) async {
    try {
      final connected = await PrintBluetoothThermal.connect(
        macPrinterAddress: device.macAdress,
      );
      if (connected) _selectedPrinter = device;
      return connected;
    } catch (e) {
      debugPrint('Connect error: $e');
      return false;
    }
  }

  Future<bool> get isConnected async =>
      await PrintBluetoothThermal.connectionStatus;

  void clearPrinter() => _selectedPrinter = null;

  // ─── CETAK STRUK ─────────────────────────────────────────────

  Future<void> printReceipt(Order order) async {
    if (_selectedPrinter == null) throw Exception('Printer belum dipilih');
    await _ensureConnected();

    final db = DatabaseService();
    final storeName = await db.getSetting('store_name') ?? 'Engkol Street Coffee';
    final storeAddress = await db.getSetting('store_address') ?? '';
    final footer = await db.getSetting('receipt_footer') ?? 'Terima kasih!';

    final now = DateTime.parse(order.createdAt);
    final dateStr = '${_pad(now.day)}/${_pad(now.month)}/${now.year}';
    final timeStr = '${_pad(now.hour)}:${_pad(now.minute)}';

    // Generate ESC/POS bytes dengan esc_pos_utils_plus
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    List<int> bytes = [];

    bytes += generator.reset();

    // Header
    bytes += generator.text(
      storeName,
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );
    if (storeAddress.isNotEmpty) {
      bytes += generator.text(
        storeAddress,
        styles: const PosStyles(align: PosAlign.center),
      );
    }
    bytes += generator.emptyLines(1);
    bytes += generator.hr(ch: '=');

    // Info transaksi
    bytes += generator.text('No: ${order.orderNumber}');
    bytes += generator.text('Tgl: $dateStr  Pkl: $timeStr');
    bytes += generator.text('Bayar: ${order.paymentMethod.toUpperCase()}');
    bytes += generator.hr();

    // Item pesanan
    for (final item in order.items) {
      bytes += generator.row([
        PosColumn(
          text: item.productName,
          width: 8,
          styles: const PosStyles(align: PosAlign.left),
        ),
        PosColumn(
          text: _rupiah(item.subtotal),
          width: 4,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
      if (item.quantity > 1) {
        bytes += generator.text(
          '  ${item.quantity}x ${_rupiah(item.unitPrice)}',
        );
      }
    }

    // Total
    bytes += generator.hr(ch: '=');
    bytes += generator.row([
      PosColumn(
        text: 'TOTAL',
        width: 6,
        styles: const PosStyles(bold: true),
      ),
      PosColumn(
        text: _rupiah(order.totalAmount),
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);
    bytes += generator.row([
      PosColumn(text: 'DIBAYAR', width: 6),
      PosColumn(
        text: _rupiah(order.paymentAmount),
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);
    bytes += generator.row([
      PosColumn(text: 'KEMBALI', width: 6),
      PosColumn(
        text: _rupiah(order.changeAmount),
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);
    bytes += generator.hr(ch: '=');

    // Footer
    bytes += generator.emptyLines(1);
    bytes += generator.text(
      footer,
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.emptyLines(2);
    bytes += generator.cut();

    // Kirim ke printer — writeBytes pakai positional argument
    final result = await PrintBluetoothThermal.writeBytes(bytes);
    if (!result) throw Exception('Gagal mengirim data ke printer');
  }

  Future<void> printTestPage() async {
    if (_selectedPrinter == null) throw Exception('Printer belum dipilih');
    await _ensureConnected();

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    List<int> bytes = [];

    bytes += generator.reset();
    bytes += generator.text(
      '=== TEST PRINT ===',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    bytes += generator.text(
      'Engkol Street Coffee',
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.text(
      'Printer terhubung!',
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.emptyLines(2);
    bytes += generator.cut();

    final result = await PrintBluetoothThermal.writeBytes(bytes);
    if (!result) throw Exception('Gagal mengirim data ke printer');
  }

  // ─── PRIVATE ─────────────────────────────────────────────────

  Future<void> _ensureConnected() async {
    final connected = await isConnected;
    if (!connected) {
      final ok = await PrintBluetoothThermal.connect(
        macPrinterAddress: _selectedPrinter!.macAdress,
      );
      if (!ok) throw Exception('Gagal terhubung ke printer. Pastikan printer menyala.');
    }
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  String _rupiah(int amount) {
    final s = amount.toString();
    final buf = StringBuffer('Rp');
    final start = s.length % 3;
    if (start > 0) buf.write(s.substring(0, start));
    for (int i = start; i < s.length; i += 3) {
      if (i != 0) buf.write('.');
      buf.write(s.substring(i, i + 3));
    }
    return buf.toString();
  }
}