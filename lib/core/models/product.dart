// lib/core/models/product.dart

class Product {
  final int? id;
  final String name;
  final String category;
  final int price;
  final bool isAvailable;

  Product({
    this.id,
    required this.name,
    required this.category,
    required this.price,
    this.isAvailable = true,
  });

  // Convert dari Map (hasil query SQLite)
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'],
      name: map['name'],
      category: map['category'] ?? '',
      price: map['price'],
      isAvailable: map['is_available'] == 1,
    );
  }

  // Convert ke Map (untuk simpan ke SQLite)
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'category': category,
      'price': price,
      'is_available': isAvailable ? 1 : 0,
    };
  }

  Product copyWith({
    int? id,
    String? name,
    String? category,
    int? price,
    bool? isAvailable,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }
}
