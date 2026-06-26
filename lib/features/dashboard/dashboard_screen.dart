// lib/features/dashboard/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/models/product.dart';
import '../../services/database_service.dart';
import '../cart/cart_provider.dart';
import '../payment/payment_screen.dart';
import '../menu/menu_management_screen.dart';
import '../history/history_screen.dart';
import '../reports/report_screen.dart';

// Lebar layar minimum untuk dianggap "lebar" (tablet/desktop).
// Di atas nilai ini, panel menu & keranjang ditampilkan berdampingan.
// Di bawahnya (HP), panel keranjang disembunyikan jadi bottom sheet
// supaya tidak overflow.
const double kWideLayoutBreakpoint = 700;

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DatabaseService _db = DatabaseService();
  List<Product> _products = [];
  String _selectedCategory = 'Semua';
  final List<String> _categories = ['Semua', 'Kopi', 'Non-Kopi'];

  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final products = await _db.getAvailableProducts();
    setState(() => _products = products);
  }

  List<Product> get _filteredProducts {
    if (_selectedCategory == 'Semua') return _products;
    return _products.where((p) => p.category == _selectedCategory).toList();
  }

  void _openCartSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollController) {
            return ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: Container(
                color: Colors.white,
                child: Consumer<CartProvider>(
                  builder: (context, cart, _) => _CartPanel(
                    cart: cart,
                    products: _products,
                    currencyFormat: _currencyFormat,
                    scrollController: scrollController,
                    onClearCart: () => _confirmClearCart(context, cart),
                    onCheckout: cart.isEmpty
                        ? null
                        : () {
                            Navigator.pop(sheetContext); // tutup bottom sheet dulu
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const PaymentScreen()),
                            );
                          },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C1A0E),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Engkol Street Coffee',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            Text('Point of Sale', style: TextStyle(color: Color(0xFFC8A97A), fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.coffee_maker_outlined, color: Colors.white),
            tooltip: 'Kelola Menu',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const MenuManagementScreen()))
                .then((_) => _loadProducts()),
          ),
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
            tooltip: 'Riwayat',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const HistoryScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart, color: Colors.white),
            tooltip: 'Laporan',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ReportScreen())),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= kWideLayoutBreakpoint;

          final menuPanel = Column(
            children: [
              _CategoryFilter(
                categories: _categories,
                selected: _selectedCategory,
                onSelected: (cat) => setState(() => _selectedCategory = cat),
              ),
              Expanded(
                child: _ProductGrid(
                  products: _filteredProducts,
                  currencyFormat: _currencyFormat,
                  onTap: (product) => context.read<CartProvider>().addItem(product),
                ),
              ),
            ],
          );

          if (isWide) {
            // ── Layout tablet/desktop: menu & keranjang berdampingan ──
            return Row(
              children: [
                Expanded(flex: 6, child: menuPanel),
                Container(
                  width: 280,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(-2, 0))],
                  ),
                  child: Consumer<CartProvider>(
                    builder: (context, cart, _) => _CartPanel(
                      cart: cart,
                      products: _products,
                      currencyFormat: _currencyFormat,
                      onClearCart: () => _confirmClearCart(context, cart),
                      onCheckout: cart.isEmpty
                          ? null
                          : () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const PaymentScreen()),
                              ),
                    ),
                  ),
                ),
              ],
            );
          }

          // ── Layout HP: hanya grid menu penuh, keranjang jadi bottom sheet ──
          return Stack(
            children: [
              Positioned.fill(
                bottom: 64, // beri ruang untuk mini cart bar di bawah
                child: menuPanel,
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Consumer<CartProvider>(
                  builder: (context, cart, _) => _MiniCartBar(
                    cart: cart,
                    currencyFormat: _currencyFormat,
                    onTap: () => _openCartSheet(context),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmClearCart(BuildContext context, CartProvider cart) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Kosongkan keranjang?'),
        content: const Text('Semua item akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          TextButton(
            onPressed: () {
              cart.clearCart();
              Navigator.pop(context);
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

// ── Filter kategori ──
class _CategoryFilter extends StatelessWidget {
  final List<String> categories;
  final String selected;
  final ValueChanged<String> onSelected;

  const _CategoryFilter({
    required this.categories,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEDE4D3),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: categories.map((cat) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(cat),
              selected: selected == cat,
              onSelected: (_) => onSelected(cat),
              selectedColor: const Color(0xFF2C1A0E),
              labelStyle: TextStyle(
                color: selected == cat ? Colors.white : Colors.brown[800],
                fontWeight: FontWeight.w500,
              ),
            ),
          )).toList(),
        ),
      ),
    );
  }
}

// ── Grid produk (adaptif, tidak pakai jumlah kolom tetap) ──
class _ProductGrid extends StatelessWidget {
  final List<Product> products;
  final NumberFormat currencyFormat;
  final ValueChanged<Product> onTap;

  const _ProductGrid({
    required this.products,
    required this.currencyFormat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      // maxCrossAxisExtent membuat jumlah kolom menyesuaikan otomatis
      // ke lebar layar yang tersedia -> tidak overflow lagi baik di HP
      // kecil maupun tablet besar.
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 150,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        // mainAxisExtent = tinggi kartu TETAP dalam pixel (bukan rasio).
        // Ini lebih aman daripada childAspectRatio karena tinggi tidak
        // ikut menyusut saat kartu jadi lebih sempit -> tidak overflow
        // lagi meski nama menu panjang dan kebagian 2 baris.
        mainAxisExtent: 172,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return _ProductCard(
          product: product,
          currencyFormat: currencyFormat,
          onTap: () => onTap(product),
        );
      },
    );
  }
}

// ── Panel keranjang (dipakai di sidebar tablet maupun bottom sheet HP) ──
class _CartPanel extends StatelessWidget {
  final CartProvider cart;
  final List<Product> products;
  final NumberFormat currencyFormat;
  final VoidCallback onClearCart;
  final VoidCallback? onCheckout;
  final ScrollController? scrollController;

  const _CartPanel({
    required this.cart,
    required this.products,
    required this.currencyFormat,
    required this.onClearCart,
    required this.onCheckout,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header keranjang
        Container(
          padding: const EdgeInsets.all(14),
          color: const Color(0xFF2C1A0E),
          child: Row(
            children: [
              const Icon(Icons.shopping_cart, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              const Text('Pesanan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              const Spacer(),
              if (!cart.isEmpty)
                TextButton(
                  onPressed: onClearCart,
                  child: const Text('Hapus', style: TextStyle(color: Color(0xFFFF7575), fontSize: 12)),
                ),
            ],
          ),
        ),

        // List item keranjang
        Expanded(
          child: cart.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.coffee_outlined, size: 48, color: Colors.brown),
                      SizedBox(height: 8),
                      Text('Pilih menu di sebelah kiri',
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: cart.items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = cart.items[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Row(
                        children: [
                          _QtyControl(
                            qty: item.quantity,
                            onDecrement: () => cart.removeOneItem(item.productId),
                            onIncrement: () {
                              final product = products.firstWhere(
                                (p) => p.id == item.productId,
                                orElse: () => Product(
                                  id: item.productId,
                                  name: item.productName,
                                  category: '',
                                  price: item.unitPrice,
                                ),
                              );
                              cart.addItem(product);
                            },
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.productName,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                    maxLines: 1, overflow: TextOverflow.ellipsis),
                                Text(currencyFormat.format(item.subtotal),
                                    style: const TextStyle(fontSize: 12, color: Colors.brown)),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 16, color: Colors.red),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => cart.removeItem(item.productId),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),

        // Total & tombol bayar
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: Colors.grey.shade200)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${cart.totalItems} item', style: TextStyle(color: Colors.grey[600])),
                    Text(currencyFormat.format(cart.totalAmount),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
                            color: Color(0xFF2C1A0E))),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onCheckout,
                    icon: const Icon(Icons.payment),
                    label: const Text('Proses Bayar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2C1A0E),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Bar ringkasan keranjang di layar HP (tap untuk buka detail) ──
class _MiniCartBar extends StatelessWidget {
  final CartProvider cart;
  final NumberFormat currencyFormat;
  final VoidCallback onTap;

  const _MiniCartBar({
    required this.cart,
    required this.currencyFormat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF2C1A0E),
      child: InkWell(
        onTap: onTap,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.shopping_cart, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  '${cart.totalItems} item',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                ),
                const Spacer(),
                Text(
                  currencyFormat.format(cart.totalAmount),
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.keyboard_arrow_up, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Widget kartu produk ──
class _ProductCard extends StatelessWidget {
  final Product product;
  final NumberFormat currencyFormat;
  final VoidCallback onTap;

  const _ProductCard({required this.product, required this.currencyFormat, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F0E8),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.coffee, color: Color(0xFF2C1A0E), size: 24),
            ),
            const SizedBox(height: 8),
            Text(product.name,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
                maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(currencyFormat.format(product.price),
                style: const TextStyle(fontSize: 11, color: Colors.brown, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

// ── Widget kontrol qty ──
class _QtyControl extends StatelessWidget {
  final int qty;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _QtyControl({required this.qty, required this.onDecrement, required this.onIncrement});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onDecrement,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Colors.brown.shade100,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Icon(Icons.remove, size: 14, color: Colors.brown),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ),
        InkWell(
          onTap: onIncrement,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: const Color(0xFF2C1A0E),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Icon(Icons.add, size: 14, color: Colors.white),
          ),
        ),
      ],
    );
  }
}