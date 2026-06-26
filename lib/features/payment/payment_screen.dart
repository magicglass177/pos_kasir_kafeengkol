// lib/features/payment/payment_screen.dart
// Menggunakan print_bluetooth_thermal — BluetoothInfo (tidak konflik)

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import '../../core/models/order.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/permission_helper.dart';
import '../../services/printer_service.dart';
import '../cart/cart_provider.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final PrinterService _printerService = PrinterService();
  final TextEditingController _paymentController = TextEditingController();

  String _paymentMethod = 'cash';
  int _paymentAmount = 0;
  bool _printReceipt = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _paymentController.dispose();
    super.dispose();
  }

  Future<void> _pickPrinter() async {
    final hasPermission = await PermissionHelper.hasBluetoothPermissions();
    if (!hasPermission) {
      final granted = await PermissionHelper.requestBluetoothPermissions();
      if (!granted) {
        if (mounted) PermissionHelper.showPermissionDeniedDialog(context);
        return;
      }
    }

    setState(() => _isLoading = true);
    List<BluetoothInfo> devices = [];
    try {
      devices = await _printerService.getPairedDevices();
    } catch (e) {
      if (mounted) _snackbar('$e', isError: true);
      setState(() => _isLoading = false);
      return;
    }
    setState(() => _isLoading = false);
    if (!mounted) return;

    if (devices.isEmpty) {
      _snackbar(
        'Tidak ada printer dipasangkan.\n'
        'Buka Pengaturan Bluetooth → pasangkan printer dulu.',
        isError: true,
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Pilih Printer Bluetooth',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          const Divider(height: 1),
          ...devices.map((device) => ListTile(
                leading: const Icon(Icons.print, color: Color(0xFF2C1A0E)),
                title: Text(device.name),
                subtitle: Text(device.macAdress),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  Navigator.pop(context);
                  setState(() => _isLoading = true);
                  final ok =
                      await _printerService.selectAndConnect(device);
                  setState(() => _isLoading = false);
                  if (mounted) {
                    _snackbar(
                      ok
                          ? '✓ Terhubung ke ${device.name}'
                          : 'Gagal terhubung ke ${device.name}',
                      isError: !ok,
                    );
                  }
                },
              )),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _snackbar(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor:
          isError ? Colors.red.shade700 : Colors.green.shade700,
    ));
  }

  void _setAmount(int amount) {
    setState(() {
      _paymentAmount = amount;
      _paymentController.text = amount.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        final change = _paymentAmount - cart.totalAmount;
        final isValid = _paymentMethod == 'qris' ||
            _paymentAmount >= cart.totalAmount;
        final quickAmounts = Formatter.quickAmounts(cart.totalAmount);

        return Scaffold(
          appBar: AppBar(title: const Text('Proses Pembayaran')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── Ringkasan pesanan ──
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Ringkasan Pesanan',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14)),
                        const Divider(),
                        ...cart.items.map((item) => Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 3),
                              child: Row(children: [
                                Text('${item.quantity}x ',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13)),
                                Expanded(
                                    child: Text(item.productName,
                                        style: const TextStyle(
                                            fontSize: 13))),
                                Text(Formatter.rupiah(item.subtotal),
                                    style:
                                        const TextStyle(fontSize: 13)),
                              ]),
                            )),
                        const Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('TOTAL',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15)),
                            Text(Formatter.rupiah(cart.totalAmount),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: Color(0xFF2C1A0E))),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Metode pembayaran ──
                const Text('Metode Pembayaran',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(children: [
                  _PayBtn(
                      label: '💵  Tunai',
                      selected: _paymentMethod == 'cash',
                      onTap: () =>
                          setState(() => _paymentMethod = 'cash')),
                  const SizedBox(width: 10),
                  _PayBtn(
                      label: '📱  QRIS',
                      selected: _paymentMethod == 'qris',
                      onTap: () => setState(() {
                            _paymentMethod = 'qris';
                            _setAmount(cart.totalAmount);
                          })),
                ]),
                const SizedBox(height: 16),

                // ── Input uang (cash only) ──
                if (_paymentMethod == 'cash') ...[
                  const Text('Uang Diterima',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _paymentController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        prefixText: 'Rp ', hintText: '0'),
                    onChanged: (v) => setState(
                        () => _paymentAmount = int.tryParse(v) ?? 0),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: quickAmounts
                        .map((a) => OutlinedButton(
                              onPressed: () => _setAmount(a),
                              style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8)),
                              child: Text(Formatter.rupiah(a),
                                  style:
                                      const TextStyle(fontSize: 12)),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 14),

                  // Kembalian
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _paymentAmount == 0
                          ? Colors.grey.shade50
                          : isValid
                              ? Colors.green.shade50
                              : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: _paymentAmount == 0
                              ? Colors.grey.shade200
                              : isValid
                                  ? Colors.green.shade200
                                  : Colors.red.shade200),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _paymentAmount == 0
                              ? 'Masukkan uang bayar'
                              : isValid
                                  ? 'Kembalian'
                                  : 'Kurang',
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _paymentAmount == 0
                                  ? Colors.grey
                                  : isValid
                                      ? Colors.green.shade800
                                      : Colors.red.shade800),
                        ),
                        if (_paymentAmount > 0)
                          Text(
                            Formatter.rupiah(change.abs()),
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                                color: isValid
                                    ? Colors.green.shade800
                                    : Colors.red.shade800),
                          ),
                      ],
                    ),
                  ),
                ],

                // Info QRIS
                if (_paymentMethod == 'qris')
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: const Row(children: [
                      Icon(Icons.qr_code, color: Colors.blue),
                      SizedBox(width: 10),
                      Expanded(
                          child: Text(
                              'Arahkan kamera ke QR code.\n'
                              'Pembayaran dikonfirmasi otomatis.',
                              style: TextStyle(
                                  color: Colors.blue, fontSize: 13))),
                    ]),
                  ),

                const SizedBox(height: 16),

                // ── Opsi cetak struk ──
                Card(
                  child: Column(children: [
                    SwitchListTile(
                      title: const Text('Cetak Struk'),
                      subtitle: Text(
                        _printerService.hasPrinter
                            ? '✓ ${_printerService.printerName}'
                            : 'Printer belum dipilih',
                        style: TextStyle(
                            fontSize: 12,
                            color: _printerService.hasPrinter
                                ? Colors.green.shade700
                                : Colors.grey),
                      ),
                      value: _printReceipt,
                      activeColor: const Color(0xFF2C1A0E),
                      onChanged: (v) =>
                          setState(() => _printReceipt = v),
                    ),
                    if (_printReceipt) ...[
                      const Divider(height: 1),
                      Padding(
                        padding:
                            const EdgeInsets.fromLTRB(14, 8, 14, 12),
                        child: Row(children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: _isLoading
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2))
                                  : Icon(_printerService.hasPrinter
                                      ? Icons.bluetooth_connected
                                      : Icons.bluetooth_searching),
                              label: Text(_isLoading
                                  ? 'Menghubungkan...'
                                  : _printerService.hasPrinter
                                      ? 'Ganti Printer'
                                      : 'Pilih Printer'),
                              onPressed:
                                  _isLoading ? null : _pickPrinter,
                            ),
                          ),
                          if (_printerService.hasPrinter) ...[
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.print, size: 16),
                              label: const Text('Test'),
                              onPressed: () async {
                                try {
                                  await _printerService.printTestPage();
                                  _snackbar('Test print berhasil!');
                                } catch (e) {
                                  _snackbar('Gagal: $e', isError: true);
                                }
                              },
                            ),
                          ],
                        ]),
                      ),
                    ],
                  ]),
                ),
                const SizedBox(height: 24),

                // ── Tombol bayar ──
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (!isValid || cart.isProcessing)
                        ? null
                        : () => _processPayment(cart),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2C1A0E),
                      foregroundColor: Colors.white,
                      padding:
                          const EdgeInsets.symmetric(vertical: 16),
                      disabledBackgroundColor: Colors.grey.shade300,
                    ),
                    child: cart.isProcessing
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2.5))
                        : Text(
                            'Bayar ${Formatter.rupiah(cart.totalAmount)}',
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _processPayment(CartProvider cart) async {
    try {
      final order = await cart.processPayment(
        paymentAmount: _paymentMethod == 'qris'
            ? cart.totalAmount
            : _paymentAmount,
        paymentMethod: _paymentMethod,
        printReceipt: _printReceipt && _printerService.hasPrinter,
      );
      if (order != null && mounted) _showSuccessDialog(order);
    } catch (e) {
      if (mounted) _snackbar('Transaksi gagal: $e', isError: true);
    }
  }

  void _showSuccessDialog(Order order) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 52),
        title: const Text('Pembayaran Berhasil!',
            textAlign: TextAlign.center),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('No. Struk: ${order.orderNumber}',
              style:
                  const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 12),
          if (order.changeAmount > 0) ...[
            const Text('Kembalian',
                style: TextStyle(color: Colors.grey)),
            Text(
              Formatter.rupiah(order.changeAmount),
              style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.green),
            ),
          ] else
            const Text('Lunas',
                style: TextStyle(color: Colors.green, fontSize: 16)),
        ]),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2C1A0E),
              foregroundColor: Colors.white,
              minimumSize: const Size(160, 44),
            ),
            child: const Text('Transaksi Baru'),
          ),
        ],
      ),
    );
  }
}

class _PayBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _PayBtn(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF2C1A0E) : Colors.white,
            border: Border.all(
              color: selected
                  ? const Color(0xFF2C1A0E)
                  : Colors.grey.shade300,
              width: selected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(label,
                style: TextStyle(
                    color: selected
                        ? Colors.white
                        : Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                    fontSize: 14)),
          ),
        ),
      ),
    );
  }
}