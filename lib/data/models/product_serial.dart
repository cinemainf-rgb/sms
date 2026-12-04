class ProductSerial {
  final String id;
  final String productId;
  final String serialNumber;
  final bool isSold;
  final String? saleId;
  final DateTime createdAt;

  const ProductSerial({
    required this.id,
    required this.productId,
    required this.serialNumber,
    this.isSold = false,
    this.saleId,
    required this.createdAt,
  });

  ProductSerial copyWith({
    String? id,
    String? productId,
    String? serialNumber,
    bool? isSold,
    String? saleId,
    DateTime? createdAt,
  }) {
    return ProductSerial(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      serialNumber: serialNumber ?? this.serialNumber,
      isSold: isSold ?? this.isSold,
      saleId: saleId ?? this.saleId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'serial_number': serialNumber,
      'is_sold': isSold ? 1 : 0,
      'sale_id': saleId,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ProductSerial.fromMap(Map<String, dynamic> map) {
    return ProductSerial(
      id: (map['id'] ?? '').toString(),
      productId: (map['product_id'] ?? '').toString(),
      serialNumber: (map['serial_number'] ?? '') as String,
      isSold: ((map['is_sold'] ?? 0) as num).toInt() == 1,
      saleId: map['sale_id'] as String?,
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
