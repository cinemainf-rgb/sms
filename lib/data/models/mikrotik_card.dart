enum MikrotikCardStatus {
  active,
  sold,
  cancelled,
}

class MikrotikCard {
  final String id;
  final String code;
  final int profileCode;
  final double price;
  final bool isRenewal;
  final MikrotikCardStatus status;
  final DateTime createdAt;

  const MikrotikCard({
    required this.id,
    required this.code,
    required this.profileCode,
    this.price = 0.0,
    this.isRenewal = false,
    this.status = MikrotikCardStatus.active,
    required this.createdAt,
  });

  MikrotikCard copyWith({
    String? id,
    String? code,
    int? profileCode,
    double? price,
    bool? isRenewal,
    MikrotikCardStatus? status,
    DateTime? createdAt,
  }) {
    return MikrotikCard(
      id: id ?? this.id,
      code: code ?? this.code,
      profileCode: profileCode ?? this.profileCode,
      price: price ?? this.price,
      isRenewal: isRenewal ?? this.isRenewal,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'code': code,
      'profile_code': profileCode,
      'price': price,
      'is_renewal': isRenewal ? 1 : 0,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory MikrotikCard.fromMap(Map<String, dynamic> map) {
    return MikrotikCard(
      id: (map['id'] ?? '').toString(),
      code: (map['code'] ?? '') as String,
      profileCode: ((map['profile_code'] ?? 0) as num).toInt(),
      price: ((map['price'] ?? 0) as num).toDouble(),
      isRenewal: ((map['is_renewal'] ?? 0) as num).toInt() == 1,
      status: MikrotikCardStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => MikrotikCardStatus.active,
      ),
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
