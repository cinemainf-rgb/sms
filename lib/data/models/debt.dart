class Debt {
  final String id;
  final String customerId;
  final String? saleId;
  final double totalAmount;
  final double paidAmount;
  final double remainingAmount;
  final DateTime? dueDate;
  final bool isSettled;
  final String? notes;
  final DateTime createdAt;

  const Debt({
    required this.id,
    required this.customerId,
    this.saleId,
    required this.totalAmount,
    this.paidAmount = 0.0,
    required this.remainingAmount,
    this.dueDate,
    this.isSettled = false,
    this.notes,
    required this.createdAt,
  });

  Debt copyWith({
    String? id,
    String? customerId,
    String? saleId,
    double? totalAmount,
    double? paidAmount,
    double? remainingAmount,
    DateTime? dueDate,
    bool? isSettled,
    String? notes,
    DateTime? createdAt,
  }) {
    return Debt(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      saleId: saleId ?? this.saleId,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      dueDate: dueDate ?? this.dueDate,
      isSettled: isSettled ?? this.isSettled,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customer_id': customerId,
      'sale_id': saleId,
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      'remaining_amount': remainingAmount,
      'due_date': dueDate?.toIso8601String(),
      'is_settled': isSettled ? 1 : 0,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Debt.fromMap(Map<String, dynamic> map) {
    return Debt(
      id: (map['id'] ?? '').toString(),
      customerId: (map['customer_id'] ?? '').toString(),
      saleId: map['sale_id'] as String?,
      totalAmount: ((map['total_amount'] ?? 0) as num).toDouble(),
      paidAmount: ((map['paid_amount'] ?? 0) as num).toDouble(),
      remainingAmount: ((map['remaining_amount'] ?? 0) as num).toDouble(),
      dueDate: map['due_date'] != null
          ? DateTime.tryParse(map['due_date'].toString())
          : null,
      isSettled: ((map['is_settled'] ?? 0) as num).toInt() == 1,
      notes: map['notes'] as String?,
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
