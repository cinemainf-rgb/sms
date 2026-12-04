class Wallet {
  final String id;
  final String name;
  final String providerName;
  final String? phoneNumber;
  final double balance;
  final double monthlyLimit;
  final double monthlyUsed;
  final String lastResetMonth; // مثال: "2026-12"
  final bool isActive;
  final DateTime createdAt;

  const Wallet({
    required this.id,
    required this.name,
    required this.providerName,
    this.phoneNumber,
    this.balance = 0.0,
    this.monthlyLimit = 200000.0,
    this.monthlyUsed = 0.0,
    required this.lastResetMonth,
    this.isActive = true,
    required this.createdAt,
  });

  double get remainingMonthlyLimit {
    final remaining = monthlyLimit - monthlyUsed;
    return remaining > 0 ? remaining : 0.0;
  }

  Wallet copyWith({
    String? id,
    String? name,
    String? providerName,
    String? phoneNumber,
    double? balance,
    double? monthlyLimit,
    double? monthlyUsed,
    String? lastResetMonth,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return Wallet(
      id: id ?? this.id,
      name: name ?? this.name,
      providerName: providerName ?? this.providerName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      balance: balance ?? this.balance,
      monthlyLimit: monthlyLimit ?? this.monthlyLimit,
      monthlyUsed: monthlyUsed ?? this.monthlyUsed,
      lastResetMonth: lastResetMonth ?? this.lastResetMonth,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'provider_name': providerName,
      'phone_number': phoneNumber,
      'balance': balance,
      'monthly_limit': monthlyLimit,
      'monthly_used': monthlyUsed,
      'last_reset_month': lastResetMonth,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Wallet.fromMap(Map<String, dynamic> map) {
    return Wallet(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '') as String,
      providerName: (map['provider_name'] ?? '') as String,
      phoneNumber: map['phone_number'] as String?,
      balance: ((map['balance'] ?? 0) as num).toDouble(),
      monthlyLimit: ((map['monthly_limit'] ?? 200000) as num).toDouble(),
      monthlyUsed: ((map['monthly_used'] ?? 0) as num).toDouble(),
      lastResetMonth: (map['last_reset_month'] ?? '') as String,
      isActive: ((map['is_active'] ?? 1) as num).toInt() == 1,
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
