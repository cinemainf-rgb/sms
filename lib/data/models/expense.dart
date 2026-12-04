class Expense {
  final String id;
  final String category;
  final String title;
  final double amount;
  final String? notes;
  final DateTime createdAt;

  const Expense({
    required this.id,
    required this.category,
    required this.title,
    required this.amount,
    this.notes,
    required this.createdAt,
  });

  Expense copyWith({
    String? id,
    String? category,
    String? title,
    double? amount,
    String? notes,
    DateTime? createdAt,
  }) {
    return Expense(
      id: id ?? this.id,
      category: category ?? this.category,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category': category,
      'title': title,
      'amount': amount,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: (map['id'] ?? '').toString(),
      category: (map['category'] ?? '') as String,
      title: (map['title'] ?? '') as String,
      amount: ((map['amount'] ?? 0) as num).toDouble(),
      notes: map['notes'] as String?,
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
