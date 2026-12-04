enum OperationSource {
  pos,
  inventory,
  wallet,
  machine,
  mikrotik,
  maintenance,
  debt,
  expense,
}

enum OperationType {
  saleCash,
  saleCredit,
  debtCollection,
  walletCommission,
  machineCommission,
  machineTopUp,
  capitalTransfer,
  mikrotikCard,
  maintenanceProfit,
  expense,
}

class Operation {
  final String? id;
  final OperationSource source;
  final OperationType type;
  final String? referenceId;
  final String title;
  final String? notes;
  final double amount;
  final double profitAmount;
  final double collectedProfit;
  final double expenseAmount;
  final bool affectsCash;
  final bool isProfitable;
  final DateTime createdAt;

  const Operation({
    this.id,
    required this.source,
    required this.type,
    this.referenceId,
    required this.title,
    this.notes,
    required this.amount,
    this.profitAmount = 0.0,
    this.collectedProfit = 0.0,
    this.expenseAmount = 0.0,
    this.affectsCash = true,
    this.isProfitable = false,
    required this.createdAt,
  });

  double get pendingProfit {
    final diff = profitAmount - collectedProfit;
    return diff > 0 ? diff : 0.0;
  }

  double get netProfitImpact => collectedProfit - expenseAmount;

  Operation copyWith({
    String? id,
    OperationSource? source,
    OperationType? type,
    String? referenceId,
    String? title,
    String? notes,
    double? amount,
    double? profitAmount,
    double? collectedProfit,
    double? expenseAmount,
    bool? affectsCash,
    bool? isProfitable,
    DateTime? createdAt,
  }) {
    return Operation(
      id: id ?? this.id,
      source: source ?? this.source,
      type: type ?? this.type,
      referenceId: referenceId ?? this.referenceId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      amount: amount ?? this.amount,
      profitAmount: profitAmount ?? this.profitAmount,
      collectedProfit: collectedProfit ?? this.collectedProfit,
      expenseAmount: expenseAmount ?? this.expenseAmount,
      affectsCash: affectsCash ?? this.affectsCash,
      isProfitable: isProfitable ?? this.isProfitable,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'source': source.name,
      'type': type.name,
      'reference_id': referenceId,
      'title': title,
      'notes': notes,
      'amount': amount,
      'profit_amount': profitAmount,
      'collected_profit': collectedProfit,
      'pending_profit': pendingProfit,
      'expense_amount': expenseAmount,
      'affects_cash': affectsCash ? 1 : 0,
      'is_profitable': isProfitable ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Operation.fromMap(Map<String, dynamic> map) {
    final profit = ((map['profit_amount'] ?? 0) as num).toDouble();
    final rawCollected = ((map['collected_profit'] ?? 0) as num).toDouble();
    final clampedCollected = rawCollected > profit ? profit : rawCollected;

    return Operation(
      id: map['id']?.toString(),
      source: OperationSource.values.firstWhere(
        (e) => e.name == map['source'],
        orElse: () => OperationSource.pos,
      ),
      type: OperationType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => OperationType.saleCash,
      ),
      referenceId: map['reference_id'] as String?,
      title: (map['title'] ?? '') as String,
      notes: map['notes'] as String?,
      amount: ((map['amount'] ?? 0) as num).toDouble(),
      profitAmount: profit,
      collectedProfit: clampedCollected,
      expenseAmount: ((map['expense_amount'] ?? 0) as num).toDouble(),
      affectsCash: ((map['affects_cash'] ?? 1) as num).toInt() == 1,
      isProfitable: ((map['is_profitable'] ?? 0) as num).toInt() == 1,
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
