// lib/features/cart/cart_provider.dart
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../core/models/product.dart';
import '../../core/models/order.dart';
import '../../services/database_service.dart';
import '../../services/printer_service.dart';

class CartProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final PrinterService _printer = PrinterService();

  final List<CartItem> _items = [];
  bool _isProcessing = false;

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isProcessing => _isProcessing;
  bool get isEmpty => _items.isEmpty;

  int get totalItems => _items.fold(0, (sum, item) => sum + item.quantity);
  int get totalAmount => _items.fold(0, (sum, item) => sum + item.subtotal);

  // ─── CART OPERATIONS ────────────────────────────────────────

  void addItem(Product product) {
    final existingIndex = _items.indexWhere((i) => i.productId == product.id);
    if (existingIndex >= 0) {
      _items[existingIndex].quantity++;
    } else {
      _items.add(CartItem(
        productId: product.id!,
        productName: product.name,
        quantity: 1,
        unitPrice: product.price,
      ));
    }
    notifyListeners();
  }

  void removeOneItem(int productId) {
    final index = _items.indexWhere((i) => i.productId == productId);
    if (index < 0) return;
    if (_items[index].quantity > 1) {
      _items[index].quantity--;
    } else {
      _items.removeAt(index);
    }
    notifyListeners();
  }

  void removeItem(int productId) {
    _items.removeWhere((i) => i.productId == productId);
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }

  int calculateChange(int paymentAmount) => paymentAmount - totalAmount;

  // ─── PROCESS PAYMENT ────────────────────────────────────────

  Future<Order?> processPayment({
    required int paymentAmount,
    required String paymentMethod,
    bool printReceipt = true,
  }) async {
    if (_items.isEmpty) return null;
    if (paymentAmount < totalAmount) throw Exception('Uang bayar kurang!');

    _isProcessing = true;
    notifyListeners();

    try {
      final now = DateTime.now();
      final mm = now.month.toString().padLeft(2, '0');
      final dd = now.day.toString().padLeft(2, '0');
      final suffix = const Uuid().v4().substring(0, 4).toUpperCase();
      final orderNumber = 'ESC-${now.year}$mm$dd-$suffix';

      // Snapshot item sebelum clear keranjang
      final itemSnapshot = _items.map((item) => OrderItem(
        orderId: 0,
        productId: item.productId,
        productName: item.productName,
        quantity: item.quantity,
        unitPrice: item.unitPrice,
        subtotal: item.subtotal,
      )).toList();

      final order = Order(
        orderNumber: orderNumber,
        totalAmount: totalAmount,
        paymentAmount: paymentAmount,
        changeAmount: calculateChange(paymentAmount),
        paymentMethod: paymentMethod,
        createdAt: now.toIso8601String(),
        items: itemSnapshot,
      );

      final orderId = await _db.insertOrder(order, _items);
      final savedItems = await _db.getOrderItems(orderId);

      // Buat order final dengan id yang sudah ada dari DB
      final savedOrder = Order(
        id: orderId,
        orderNumber: order.orderNumber,
        totalAmount: order.totalAmount,
        paymentAmount: order.paymentAmount,
        changeAmount: order.changeAmount,
        paymentMethod: order.paymentMethod,
        createdAt: order.createdAt,
        items: savedItems,
      );

      if (printReceipt) {
        try {
          await _printer.printReceipt(savedOrder);
        } catch (e) {
          debugPrint('Printer error (transaksi tetap tersimpan): $e');
        }
      }

      clearCart();
      return savedOrder;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }
}