// lib/features/reports/report_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/database_service.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final DatabaseService _db = DatabaseService();
  Map<String, dynamic>? _report;
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = true;

  final _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
  final _dateFormat = DateFormat('dd MMMM yyyy', 'id_ID');

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final report = await _db.getDailyReport(dateStr);
    setState(() {
      _report = report;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Harian')),
      body: Column(
        children: [
          // Pilih tanggal
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2024),
                lastDate: DateTime.now(),
              );
              if (picked != null) {
                setState(() => _selectedDate = picked);
                _loadReport();
              }
            },
            child: Container(
              padding: const EdgeInsets.all(14),
              color: const Color(0xFF2C1A0E),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.calendar_today, color: Colors.white, size: 16),
                  const SizedBox(width: 8),
                  Text(_dateFormat.format(_selectedDate),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_drop_down, color: Colors.white),
                ],
              ),
            ),
          ),

          if (_isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Summary cards
                    Row(
                      children: [
                        _SummaryCard(
                          icon: Icons.attach_money,
                          label: 'Total Penjualan',
                          value: _currencyFormat.format(_report!['total_sales']),
                          color: Colors.green,
                        ),
                        const SizedBox(width: 12),
                        _SummaryCard(
                          icon: Icons.receipt,
                          label: 'Transaksi',
                          value: '${_report!['total_transactions']} order',
                          color: Colors.blue,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Produk terlaris
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Produk Terlaris',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                    const SizedBox(height: 8),
                    if ((_report!['top_products'] as List).isEmpty)
                      const Center(child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Tidak ada transaksi hari ini', style: TextStyle(color: Colors.grey)),
                      ))
                    else
                      ...(_report!['top_products'] as List).asMap().entries.map((entry) {
                        final i = entry.key;
                        final product = entry.value as Map<String, dynamic>;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFF2C1A0E),
                              child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                            title: Text(product['product_name'], style: const TextStyle(fontWeight: FontWeight.w500)),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('${product['total_qty']} pcs',
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(_currencyFormat.format(product['total_sales']),
                                    style: const TextStyle(fontSize: 12, color: Colors.green)),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _SummaryCard({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: color.withOpacity(0.8), fontSize: 12)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
