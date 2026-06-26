// lib/core/models/order.dart

class OrderItem {
  final int? id;
  final int orderId;
  final int productId;
  final String productName;
  final int quantity;
  final int unitPrice;
  final int subtotal;

  OrderItem({
    this.id,
    required this.orderId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      id: map['id'],
      orderId: map['order_id'],
      productId: map['product_id'],
      productName: map['product_name'],
      quantity: map['quantity'],
      unitPrice: map['unit_price'],
      subtotal: map['subtotal'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'order_id': orderId,
      'product_id': productId,
      'product_name': productName,
      'quantity': quantity,
      'unit_price': unitPrice,
      'subtotal': subtotal,
    };
  }
}

// ---

class Order {
  final int? id;
  final String orderNumber;
  final int totalAmount;
  final int paymentAmount;
  final int changeAmount;
  final String paymentMethod;
  final String createdAt;
  final List<OrderItem> items;

  Order({
    this.id,
    required this.orderNumber,
    required this.totalAmount,
    required this.paymentAmount,
    required this.changeAmount,
    required this.paymentMethod,
    required this.createdAt,
    this.items = const [],
  });

  factory Order.fromMap(Map<String, dynamic> map, {List<OrderItem> items = const []}) {
    return Order(
      id: map['id'],
      orderNumber: map['order_number'],
      totalAmount: map['total_amount'],
      paymentAmount: map['payment_amount'],
      changeAmount: map['change_amount'],
      paymentMethod: map['payment_method'],
      createdAt: map['created_at'],
      items: items,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'order_number': orderNumber,
      'total_amount': totalAmount,
      'payment_amount': paymentAmount,
      'change_amount': changeAmount,
      'payment_method': paymentMethod,
      'created_at': createdAt,
    };
  }
}

// Model sementara untuk keranjang belanja (CartItem)
// Tidak disimpan ke DB, hanya di memory
class CartItem {
  final int productId;
  final String productName;
  int quantity;
  final int unitPrice;

  CartItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
  });

  int get subtotal => quantity * unitPrice;
}
