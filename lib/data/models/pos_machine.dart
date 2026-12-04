class PosMachine {
  final String id;
  final String name;
  final String providerName;
  final String? serialNumber;
  final double balance;
  final bool isActive;
  final DateTime createdAt;

  const PosMachine({
    required this.id,
    required this.name,
    required this.providerName,
    this.serialNumber,
    this.balance = 0.0,
    this.isActive = true,
    required this.createdAt,
  });

  PosMachine copyWith({
    String? id,
    String? name,
    String? providerName,
    String? serialNumber,
    double? balance,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return PosMachine(
      id: id ?? this.id,
      name: name ?? this.name,
      providerName: providerName ?? this.providerName,
      serialNumber: serialNumber ?? this.serialNumber,
      balance: balance ?? this.balance,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'provider_name': providerName,
      'serial_number': serialNumber,
      'balance': balance,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory PosMachine.fromMap(Map<String, dynamic> map) {
    return PosMachine(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '') as String,
      providerName: (map['provider_name'] ?? '') as String,
      serialNumber: map['serial_number'] as String?,
      balance: ((map['balance'] ?? 0) as num).toDouble(),
      isActive: ((map['is_active'] ?? 1) as num).toInt() == 1,
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
