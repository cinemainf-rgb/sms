enum SalePaymentType {
  cash,
  credit,
  partial,
}

class Sale {
  final String id;
  final String invoiceNumber;
  final String? customerId;
  final SalePaymentType paymentType;
  final double subtotal;
  final double discount;
  final double totalAmount;
  final double paidAmount;
  final double totalProfit;
  final double collectedProfit;
  final String? notes;
  final DateTime createdAt;

  const Sale({
    required this.id,
    required this.invoiceNumber,
    this.customerId,
    required this.paymentType,
    required this.subtotal,
    this.discount = 0.0,
    required this.totalAmount,
    required this.paidAmount,
    this.totalProfit = 0.0,
    this.collectedProfit = 0.0,
    this.notes,
    required this.createdAt,
  });

  double get remainingAmount {
    final diff = totalAmount - paidAmount;
    return diff > 0 ? diff : 0.0;
  }

  double get pendingProfit {
    final diff = totalProfit - collectedProfit;
    return diff > 0 ? diff : 0.0;
  }

  Sale copyWith({
    String? id,
    String? invoiceNumber,
    String? customerId,
    SalePaymentType? paymentType,
    double? subtotal,
    double? discount,
    double? totalAmount,
    double? paidAmount,
    double? totalProfit,
    double? collectedProfit,
    String? notes,
    DateTime? createdAt,
  }) {
    return Sale(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      customerId: customerId ?? this.customerId,
      paymentType: paymentType ?? this.paymentType,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      totalProfit: totalProfit ?? this.totalProfit,
      collectedProfit: collectedProfit ?? this.collectedProfit,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_number': invoiceNumber,
      'customer_id': customerId,
      'payment_type': paymentType.name,
      'subtotal': subtotal,
      'discount': discount,
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      'total_profit': totalProfit,
      'collected_profit': collectedProfit,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Sale.fromMap(Map<String, dynamic> map) {
    final profit = ((map['total_profit'] ?? 0) as num).toDouble();
    final rawCollected = ((map['collected_profit'] ?? 0) as num).toDouble();
    final clampedCollected = rawCollected > profit ? profit : rawCollected;

    return Sale(
      id: (map['id'] ?? '').toString(),
      invoiceNumber: (map['invoice_number'] ?? '') as String,
      customerId: map['customer_id'] as String?,
      paymentType: SalePaymentType.values.firstWhere(
        (e) => e.name == map['payment_type'],
        orElse: () => SalePaymentType.cash,
      ),
      subtotal: ((map['subtotal'] ?? 0) as num).toDouble(),
      discount: ((map['discount'] ?? 0) as num).toDouble(),
      totalAmount: ((map['total_amount'] ?? 0) as num).toDouble(),
      paidAmount: ((map['paid_amount'] ?? 0) as num).toDouble(),
      totalProfit: profit,
      collectedProfit: clampedCollected,
      notes: map['notes'] as String?,
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
