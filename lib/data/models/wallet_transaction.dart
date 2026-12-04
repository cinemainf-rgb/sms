enum WalletTransactionType {
  deposit,
  withdraw,
  adjustment,
}

class WalletTransaction {
  final String id;
  final String walletId;
  final WalletTransactionType type;
  final double amount;
  final double commission;
  final double balanceAfter;
  final String? counterparty;
  final String? notes;
  final DateTime createdAt;

  const WalletTransaction({
    required this.id,
    required this.walletId,
    required this.type,
    required this.amount,
    this.commission = 0.0,
    required this.balanceAfter,
    this.counterparty,
    this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'wallet_id': walletId,
      'type': type.name,
      'amount': amount,
      'commission': commission,
      'balance_after': balanceAfter,
      'counterparty': counterparty,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory WalletTransaction.fromMap(Map<String, dynamic> map) {
    return WalletTransaction(
      id: (map['id'] ?? '').toString(),
      walletId: (map['wallet_id'] ?? '').toString(),
      type: WalletTransactionType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => WalletTransactionType.deposit,
      ),
      amount: ((map['amount'] ?? 0) as num).toDouble(),
      commission: ((map['commission'] ?? 0) as num).toDouble(),
      balanceAfter: ((map['balance_after'] ?? 0) as num).toDouble(),
      counterparty: map['counterparty'] as String?,
      notes: map['notes'] as String?,
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
