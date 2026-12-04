enum MachineTransactionType {
  topUp, // شحن رصيد الماكينة
  serviceSale, // عملية خدمة / شحن / فواتير عبر الماكينة
  adjustment, // تسوية رصيد الماكينة
}

class MachineTransaction {
  final String id;
  final String machineId;
  final MachineTransactionType type;
  final double amount;
  final double commission;
  final double balanceAfter;
  final String? notes;
  final DateTime createdAt;

  const MachineTransaction({
    required this.id,
    required this.machineId,
    required this.type,
    required this.amount,
    this.commission = 0.0,
    required this.balanceAfter,
    this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'machine_id': machineId,
      'type': type.name,
      'amount': amount,
      'commission': commission,
      'balance_after': balanceAfter,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory MachineTransaction.fromMap(Map<String, dynamic> map) {
    return MachineTransaction(
      id: (map['id'] ?? '').toString(),
      machineId: (map['machine_id'] ?? '').toString(),
      type: MachineTransactionType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => MachineTransactionType.topUp,
      ),
      amount: ((map['amount'] ?? 0) as num).toDouble(),
      commission: ((map['commission'] ?? 0) as num).toDouble(),
      balanceAfter: ((map['balance_after'] ?? 0) as num).toDouble(),
      notes: map['notes'] as String?,
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
