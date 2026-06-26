// lib/features/menu/menu_management_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/models/product.dart';
import '../../services/database_service.dart';

class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  State<MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<MenuManagementScreen> {
  final DatabaseService _db = DatabaseService();
  List<Product> _products = [];
  final _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final products = await _db.getProducts();
    setState(() => _products = products);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Menu')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showProductForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Menu'),
        backgroundColor: const Color(0xFF2C1A0E),
        foregroundColor: Colors.white,
      ),
      body: _products.isEmpty
          ? const Center(child: Text('Belum ada menu'))
          : ListView.separated(
              itemCount: _products.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final product = _products[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: product.isAvailable
                        ? const Color(0xFF2C1A0E)
                        : Colors.grey.shade300,
                    child: const Icon(Icons.coffee, color: Colors.white, size: 18),
                  ),
                  title: Text(product.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: product.isAvailable ? null : Colors.grey,
                      )),
                  subtitle: Text('${product.category} • ${_currencyFormat.format(product.price)}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: product.isAvailable,
                        activeColor: const Color(0xFF2C1A0E),
                        onChanged: (v) async {
                          await _db.toggleProductAvailability(product.id!, v);
                          _loadProducts();
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit, size: 18),
                        onPressed: () => _showProductForm(context, product: product),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                        onPressed: () => _confirmDelete(context, product),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  void _showProductForm(BuildContext context, {Product? product}) {
    final nameController = TextEditingController(text: product?.name ?? '');
    final priceController = TextEditingController(text: product?.price.toString() ?? '');
    String selectedCategory = product?.category ?? 'Kopi';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          left: 16, right: 16, top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (context, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product == null ? 'Tambah Menu Baru' : 'Edit Menu',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nama Menu', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedCategory,
                decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
                items: ['Kopi', 'Non-Kopi', 'Snack']
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setModalState(() => selectedCategory = v!),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga', prefixText: 'Rp ', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final name = nameController.text.trim();
                    final price = int.tryParse(priceController.text) ?? 0;
                    if (name.isEmpty || price <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Isi nama dan harga dengan benar')));
                      return;
                    }

                    if (product == null) {
                      await _db.insertProduct(Product(
                          name: name, category: selectedCategory, price: price));
                    } else {
                      await _db.updateProduct(product.copyWith(
                          name: name, category: selectedCategory, price: price));
                    }

                    if (context.mounted) Navigator.pop(context);
                    _loadProducts();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2C1A0E),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(product == null ? 'Simpan Menu' : 'Update Menu'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus menu?'),
        content: Text('Menu "${product.name}" akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          TextButton(
            onPressed: () async {
              await _db.deleteProduct(product.id!);
              Navigator.pop(context);
              _loadProducts();
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
