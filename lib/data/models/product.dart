class Product {
  final String id;
  final String name;
  final String? barcode;
  final String? category;
  final double costPrice;
  final double sellPrice;
  final int stockQty;
  final int minStockAlert;
  final bool hasSerial;
  final DateTime createdAt;

  const Product({
    required this.id,
    required this.name,
    this.barcode,
    this.category,
    this.costPrice = 0.0,
    this.sellPrice = 0.0,
    this.stockQty = 0,
    this.minStockAlert = 5,
    this.hasSerial = false,
    required this.createdAt,
  });

  bool get isLowStock => stockQty <= minStockAlert;
  double get unitProfit => sellPrice - costPrice;

  Product copyWith({
    String? id,
    String? name,
    String? barcode,
    String? category,
    double? costPrice,
    double? sellPrice,
    int? stockQty,
    int? minStockAlert,
    bool? hasSerial,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      category: category ?? this.category,
      costPrice: costPrice ?? this.costPrice,
      sellPrice: sellPrice ?? this.sellPrice,
      stockQty: stockQty ?? this.stockQty,
      minStockAlert: minStockAlert ?? this.minStockAlert,
      hasSerial: hasSerial ?? this.hasSerial,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'category': category,
      'cost_price': costPrice,
      'sell_price': sellPrice,
      'stock_qty': stockQty,
      'min_stock_alert': minStockAlert,
      'has_serial': hasSerial ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '') as String,
      barcode: map['barcode'] as String?,
      category: map['category'] as String?,
      costPrice: ((map['cost_price'] ?? 0) as num).toDouble(),
      sellPrice: ((map['sell_price'] ?? 0) as num).toDouble(),
      stockQty: ((map['stock_qty'] ?? 0) as num).toInt(),
      minStockAlert: ((map['min_stock_alert'] ?? 5) as num).toInt(),
      hasSerial: ((map['has_serial'] ?? 0) as num).toInt() == 1,
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
