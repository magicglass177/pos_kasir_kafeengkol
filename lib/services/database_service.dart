// lib/services/database_service.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../core/models/product.dart';
import '../core/models/order.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'engkol_pos.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Tabel produk / menu
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT,
        price INTEGER NOT NULL,
        is_available INTEGER DEFAULT 1
      )
    ''');

    // Tabel transaksi
    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_number TEXT UNIQUE NOT NULL,
        total_amount INTEGER NOT NULL,
        payment_amount INTEGER NOT NULL,
        change_amount INTEGER NOT NULL,
        payment_method TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // Tabel item per transaksi
    await db.execute('''
      CREATE TABLE order_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price INTEGER NOT NULL,
        subtotal INTEGER NOT NULL,
        FOREIGN KEY (order_id) REFERENCES orders(id)
      )
    ''');

    // Tabel pengaturan aplikasi
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    // Seed data awal - contoh menu Engkol Street Coffee
    await _seedData(db);
  }

  Future<void> _seedData(Database db) async {
    final products = [
      {'name': 'Kopi Engkol Original', 'category': 'Kopi', 'price': 8000, 'is_available': 1},
      {'name': 'Kopi Susu Engkol',     'category': 'Kopi', 'price': 10000, 'is_available': 1},
      {'name': 'Es Americano',          'category': 'Kopi', 'price': 9000, 'is_available': 1},
      {'name': 'Kopi Aren',             'category': 'Kopi', 'price': 12000, 'is_available': 1},
      {'name': 'Es Teh Manis',          'category': 'Non-Kopi', 'price': 5000, 'is_available': 1},
      {'name': 'Es Jeruk',              'category': 'Non-Kopi', 'price': 6000, 'is_available': 1},
      {'name': 'Susu Coklat',           'category': 'Non-Kopi', 'price': 8000, 'is_available': 1},
      {'name': 'Air Mineral',           'category': 'Non-Kopi', 'price': 4000, 'is_available': 1},
    ];

    for (final p in products) {
      await db.insert('products', p);
    }

    // Setting default
    await db.insert('settings', {'key': 'store_name', 'value': 'Engkol Street Coffee'});
    await db.insert('settings', {'key': 'store_address', 'value': 'Jl. Raya Sampit No. 1'});
    await db.insert('settings', {'key': 'receipt_footer', 'value': 'Terima kasih, selamat menikmati!'});
  }

  // ─── PRODUCTS ───────────────────────────────────────────────

  Future<List<Product>> getProducts() async {
    final db = await database;
    final maps = await db.query('products', orderBy: 'category, name');
    return maps.map((m) => Product.fromMap(m)).toList();
  }

  Future<List<Product>> getAvailableProducts() async {
    final db = await database;
    final maps = await db.query(
      'products',
      where: 'is_available = ?',
      whereArgs: [1],
      orderBy: 'category, name',
    );
    return maps.map((m) => Product.fromMap(m)).toList();
  }

  Future<int> insertProduct(Product product) async {
    final db = await database;
    return db.insert('products', product.toMap());
  }

  Future<int> updateProduct(Product product) async {
    final db = await database;
    return db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;
    return db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> toggleProductAvailability(int id, bool isAvailable) async {
    final db = await database;
    return db.update(
      'products',
      {'is_available': isAvailable ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ─── ORDERS ─────────────────────────────────────────────────

  Future<int> insertOrder(Order order, List<CartItem> cartItems) async {
    final db = await database;

    return db.transaction((txn) async {
      // Simpan order
      final orderId = await txn.insert('orders', order.toMap());

      // Simpan semua item
      for (final item in cartItems) {
        await txn.insert('order_items', {
          'order_id': orderId,
          'product_id': item.productId,
          'product_name': item.productName,
          'quantity': item.quantity,
          'unit_price': item.unitPrice,
          'subtotal': item.subtotal,
        });
      }

      return orderId;
    });
  }

  Future<List<Order>> getOrdersByDate(String date) async {
    final db = await database;
    // date format: 'YYYY-MM-DD'
    final maps = await db.query(
      'orders',
      where: "created_at LIKE ?",
      whereArgs: ['$date%'],
      orderBy: 'created_at DESC',
    );

    final orders = <Order>[];
    for (final map in maps) {
      final items = await getOrderItems(map['id'] as int);
      orders.add(Order.fromMap(map, items: items));
    }
    return orders;
  }

  Future<List<OrderItem>> getOrderItems(int orderId) async {
    final db = await database;
    final maps = await db.query(
      'order_items',
      where: 'order_id = ?',
      whereArgs: [orderId],
    );
    return maps.map((m) => OrderItem.fromMap(m)).toList();
  }

  Future<List<Order>> getAllOrders({int limit = 50}) async {
    final db = await database;
    final maps = await db.query('orders', orderBy: 'created_at DESC', limit: limit);
    final orders = <Order>[];
    for (final map in maps) {
      final items = await getOrderItems(map['id'] as int);
      orders.add(Order.fromMap(map, items: items));
    }
    return orders;
  }

  // ─── REPORTS ────────────────────────────────────────────────

  Future<Map<String, dynamic>> getDailyReport(String date) async {
    final db = await database;

    // Total penjualan hari ini
    final totalResult = await db.rawQuery(
      "SELECT SUM(total_amount) as total, COUNT(*) as count FROM orders WHERE created_at LIKE ?",
      ['$date%'],
    );

    // Produk terlaris hari ini
    final topProducts = await db.rawQuery('''
      SELECT oi.product_name, SUM(oi.quantity) as total_qty, SUM(oi.subtotal) as total_sales
      FROM order_items oi
      INNER JOIN orders o ON oi.order_id = o.id
      WHERE o.created_at LIKE ?
      GROUP BY oi.product_name
      ORDER BY total_qty DESC
      LIMIT 5
    ''', ['$date%']);

    return {
      'total_sales': totalResult.first['total'] ?? 0,
      'total_transactions': totalResult.first['count'] ?? 0,
      'top_products': topProducts,
    };
  }

  // ─── SETTINGS ───────────────────────────────────────────────

  Future<String?> getSetting(String key) async {
    final db = await database;
    final result = await db.query('settings', where: 'key = ?', whereArgs: [key]);
    if (result.isEmpty) return null;
    return result.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
