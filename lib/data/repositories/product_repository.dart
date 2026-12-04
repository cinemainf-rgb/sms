import 'package:sqflite/sqflite.dart';

import '../../core/database/db_service.dart';
import '../models/product.dart';
import '../models/product_serial.dart';

class ProductRepository {
  final DbService _dbService;

  ProductRepository({DbService? dbService})
      : _dbService = dbService ?? DbService.instance;

  Future<List<Product>> getAllProducts() async {
    final db = await _dbService.database;
    final rows = await db.query(
      'products',
      orderBy: 'name ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> getProductById(String id) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  Future<Product?> getProductByBarcode(String barcode) async {
    final cleanBarcode = barcode.trim();
    if (cleanBarcode.isEmpty) return null;

    final db = await _dbService.database;
    final rows = await db.query(
      'products',
      where: 'barcode = ?',
      whereArgs: [cleanBarcode],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  Future<List<Product>> getLowStockProducts() async {
    final all = await getAllProducts();
    return all.where((p) => p.isLowStock).toList();
  }

  Future<void> upsertProduct(Product product) async {
    if (product.costPrice < 0 || product.sellPrice < 0) {
      throw ArgumentError('سعر التكلفة أو البيع لا يمكن أن يكون سالباً');
    }
    if (product.stockQty < 0) {
      throw ArgumentError('كمية المخزون لا يمكن أن تكون سالبة');
    }

    final db = await _dbService.database;
    await db.insert(
      'products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// إضافة سيريالات جديدة لمنتج وزيادة رصيده بالمخزون تلقائياً
  Future<void> addSerialsToProduct({
    required String productId,
    required List<ProductSerial> serials,
  }) async {
    if (serials.isEmpty) return;

    await _dbService.runInTransaction((txn) async {
      final prodRows = await txn.query(
        'products',
        where: 'id = ?',
        whereArgs: [productId],
        limit: 1,
      );
      if (prodRows.isEmpty) {
        throw StateError('المنتج غير موجود');
      }

      final product = Product.fromMap(prodRows.first);

      for (final s in serials) {
        final cleanSerial = s.serialNumber.trim();
        if (cleanSerial.isEmpty) {
          throw ArgumentError('رقم السيريال لا يمكن أن يكون فارغاً');
        }

        final existing = await txn.query(
          'product_serials',
          where: 'serial_number = ?',
          whereArgs: [cleanSerial],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          throw StateError('رقم السيريال ($cleanSerial) مسجل مسبقاً');
        }

        await txn.insert(
          'product_serials',
          s.copyWith(
            productId: productId,
            serialNumber: cleanSerial,
            isSold: false,
            saleId: null,
          ).toMap(),
        );
      }

      final nextQty = product.stockQty + serials.length;
      await txn.update(
        'products',
        {
          'stock_qty': nextQty,
          'has_serial': 1,
        },
        where: 'id = ?',
        whereArgs: [productId],
      );
    });
  }

  Future<List<ProductSerial>> getAvailableSerials(String productId) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'product_serials',
      where: 'product_id = ? AND is_sold = 0',
      whereArgs: [productId],
      orderBy: 'created_at ASC',
    );
    return rows.map(ProductSerial.fromMap).toList();
  }

  /// خصم كمية من المخزون وتعليم السيريالات المباعة داخل معاملة آمنة
  Future<void> deductStock({
    required Transaction txn,
    required String productId,
    required int quantity,
    String? saleId,
    List<String> serialNumbers = const [],
  }) async {
    if (quantity <= 0) {
      throw ArgumentError('الكمية المباعة يجب أن تكون أكبر من صفر');
    }

    final prodRows = await txn.query(
      'products',
      where: 'id = ?',
      whereArgs: [productId],
      limit: 1,
    );
    if (prodRows.isEmpty) {
      throw StateError('المنتج غير موجود');
    }

    final product = Product.fromMap(prodRows.first);
    if (product.stockQty < quantity) {
      throw StateError(
        'الكمية المتاحة من (${product.name}) هي ${product.stockQty} فقط',
      );
    }

    if (product.hasSerial) {
      if (serialNumbers.length != quantity) {
        throw StateError(
          'يجب تحديد $quantity أرقام سيريال للمنتج (${product.name})',
        );
      }

      for (final rawSerial in serialNumbers) {
        final cleanSerial = rawSerial.trim();
        final serialRows = await txn.query(
          'product_serials',
          where: 'product_id = ? AND serial_number = ?',
          whereArgs: [productId, cleanSerial],
          limit: 1,
        );
        if (serialRows.isEmpty) {
          throw StateError('السيريال ($cleanSerial) غير موجود لهذا المنتج');
        }

        final serialItem = ProductSerial.fromMap(serialRows.first);
        if (serialItem.isSold) {
          throw StateError('السيريال ($cleanSerial) تم بيعه مسبقاً');
        }

        await txn.update(
          'product_serials',
          {
            'is_sold': 1,
            'sale_id': saleId,
          },
          where: 'id = ?',
          whereArgs: [serialItem.id],
        );
      }
    }

    final nextQty = product.stockQty - quantity;
    await txn.update(
      'products',
      {'stock_qty': nextQty},
      where: 'id = ?',
      whereArgs: [productId],
    );
  }
}
