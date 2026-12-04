enum MaintenanceStatus {
  pending,
  inProgress,
  completed,
  delivered,
  cancelled,
}

class MaintenanceOrder {
  final String id;
  final String? customerId;
  final String customerName;
  final String deviceModel;
  final String issueDescription;
  final double estimatedCost;
  final double finalCost;
  final double profitAmount;
  final MaintenanceStatus status;
  final DateTime createdAt;

  const MaintenanceOrder({
    required this.id,
    this.customerId,
    required this.customerName,
    required this.deviceModel,
    required this.issueDescription,
    this.estimatedCost = 0.0,
    this.finalCost = 0.0,
    this.profitAmount = 0.0,
    this.status = MaintenanceStatus.pending,
    required this.createdAt,
  });

  MaintenanceOrder copyWith({
    String? id,
    String? customerId,
    String? customerName,
    String? deviceModel,
    String? issueDescription,
    double? estimatedCost,
    double? finalCost,
    double? profitAmount,
    MaintenanceStatus? status,
    DateTime? createdAt,
  }) {
    return MaintenanceOrder(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      deviceModel: deviceModel ?? this.deviceModel,
      issueDescription: issueDescription ?? this.issueDescription,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      finalCost: finalCost ?? this.finalCost,
      profitAmount: profitAmount ?? this.profitAmount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customer_id': customerId,
      'customer_name': customerName,
      'device_model': deviceModel,
      'issue_description': issueDescription,
      'estimated_cost': estimatedCost,
      'final_cost': finalCost,
      'profit_amount': profitAmount,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory MaintenanceOrder.fromMap(Map<String, dynamic> map) {
    return MaintenanceOrder(
      id: (map['id'] ?? '').toString(),
      customerId: map['customer_id'] as String?,
      customerName: (map['customer_name'] ?? '') as String,
      deviceModel: (map['device_model'] ?? '') as String,
      issueDescription: (map['issue_description'] ?? '') as String,
      estimatedCost: ((map['estimated_cost'] ?? 0) as num).toDouble(),
      finalCost: ((map['final_cost'] ?? 0) as num).toDouble(),
      profitAmount: ((map['profit_amount'] ?? 0) as num).toDouble(),
      status: MaintenanceStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => MaintenanceStatus.pending,
      ),
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
