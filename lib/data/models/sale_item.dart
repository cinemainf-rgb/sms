class SaleItem {
  final String id;
  final String saleId;
  final String productId;
  final String productName;
  final int quantity;
  final double unitCost;
  final double unitPrice;
  final double lineTotal;
  final double lineProfit;
  final List<String> serialNumbers;

  const SaleItem({
    required this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitCost,
    required this.unitPrice,
    required this.lineTotal,
    required this.lineProfit,
    this.serialNumbers = const [],
  });

  SaleItem copyWith({
    String? id,
    String? saleId,
    String? productId,
    String? productName,
    int? quantity,
    double? unitCost,
    double? unitPrice,
    double? lineTotal,
    double? lineProfit,
    List<String>? serialNumbers,
  }) {
    return SaleItem(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      unitCost: unitCost ?? this.unitCost,
      unitPrice: unitPrice ?? this.unitPrice,
      lineTotal: lineTotal ?? this.lineTotal,
      lineProfit: lineProfit ?? this.lineProfit,
      serialNumbers: serialNumbers ?? this.serialNumbers,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sale_id': saleId,
      'product_id': productId,
      'product_name': productName,
      'quantity': quantity,
      'unit_cost': unitCost,
      'unit_price': unitPrice,
      'line_total': lineTotal,
      'line_profit': lineProfit,
    };
  }

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      id: (map['id'] ?? '').toString(),
      saleId: (map['sale_id'] ?? '').toString(),
      productId: (map['product_id'] ?? '').toString(),
      productName: (map['product_name'] ?? '') as String,
      quantity: ((map['quantity'] ?? 1) as num).toInt(),
      unitCost: ((map['unit_cost'] ?? 0) as num).toDouble(),
      unitPrice: ((map['unit_price'] ?? 0) as num).toDouble(),
      lineTotal: ((map['line_total'] ?? 0) as num).toDouble(),
      lineProfit: ((map['line_profit'] ?? 0) as num).toDouble(),
    );
  }
}
