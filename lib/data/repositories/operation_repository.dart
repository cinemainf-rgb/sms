import 'package:sqflite/sqflite.dart';

import '../../core/database/db_service.dart';
import '../models/operation.dart';

class FinancialSummary {
  final double totalOperationsAmount;
  final double totalProfit;
  final double collectedProfit;
  final double pendingProfit;
  final double totalExpenses;
  final double netCollectedProfit;
  final int operationsCount;

  const FinancialSummary({
    required this.totalOperationsAmount,
    required this.totalProfit,
    required this.collectedProfit,
    required this.pendingProfit,
    required this.totalExpenses,
    required this.netCollectedProfit,
    required this.operationsCount,
  });

  factory FinancialSummary.empty() {
    return const FinancialSummary(
      totalOperationsAmount: 0.0,
      totalProfit: 0.0,
      collectedProfit: 0.0,
      pendingProfit: 0.0,
      totalExpenses: 0.0,
      netCollectedProfit: 0.0,
      operationsCount: 0,
    );
  }
}

class OperationRepository {
  final DbService _dbService;

  OperationRepository({DbService? dbService})
      : _dbService = dbService ?? DbService.instance;

  Future<void> insertOperation(Operation operation) async {
    final db = await _dbService.database;
    await db.insert(
      'operations',
      operation.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Operation>> getOperationsByRange({
    required DateTime start,
    required DateTime end,
    OperationSource? source,
  }) async {
    final db = await _dbService.database;

    final whereParts = <String>['created_at >= ?', 'created_at <= ?'];
    final whereArgs = <Object?>[
      start.toIso8601String(),
      end.toIso8601String(),
    ];

    if (source != null) {
      whereParts.add('source = ?');
      whereArgs.add(source.name);
    }

    final rows = await db.query(
      'operations',
      where: whereParts.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'created_at DESC',
    );

    return rows.map(Operation.fromMap).toList();
  }

  /// ملخص مالي لفترة محددة (مثل تقفيل اليوم أو التقرير الشهري)
  Future<FinancialSummary> getSummaryByRange({
    required DateTime start,
    required DateTime end,
  }) async {
    final ops = await getOperationsByRange(start: start, end: end);
    if (ops.isEmpty) {
      return FinancialSummary.empty();
    }

    double totalAmount = 0.0;
    double totalProfit = 0.0;
    double collectedProfit = 0.0;
    double pendingProfit = 0.0;
    double totalExpenses = 0.0;

    for (final op in ops) {
      totalAmount += op.amount;

      final isExpense =
          op.source == OperationSource.expense || op.type == OperationType.expense;

      if (isExpense) {
        totalExpenses += op.expenseAmount > 0 ? op.expenseAmount : op.amount;
        continue;
      }

      if (op.isProfitable) {
        totalProfit += op.profitAmount;
        collectedProfit += op.collectedProfit;
        pendingProfit += op.pendingProfit;
      }

      if (op.expenseAmount > 0) {
        totalExpenses += op.expenseAmount;
      }
    }

    final netCollected = collectedProfit - totalExpenses;

    return FinancialSummary(
      totalOperationsAmount: totalAmount,
      totalProfit: totalProfit,
      collectedProfit: collectedProfit,
      pendingProfit: pendingProfit,
      totalExpenses: totalExpenses,
      netCollectedProfit: netCollected,
      operationsCount: ops.length,
    );
  }

  /// تقفيل اليوم الكامل من بداية اليوم (00:00:00) حتى نهايته (23:59:59.999)
  Future<FinancialSummary> getDailyClosingSummary(DateTime day) async {
    final startOfDay = DateTime(day.year, day.month, day.day, 0, 0, 0);
    final endOfDay = DateTime(day.year, day.month, day.day, 23, 59, 59, 999);
    return getSummaryByRange(start: startOfDay, end: endOfDay);
  }

  /// تحويل الربح الآجل إلى محصّل عند تحصيل دفعة أو سداد دين
  Future<void> recordCollectedProfit({
    required String operationId,
    required double collectedAmount,
  }) async {
    if (collectedAmount <= 0) return;

    await _dbService.runInTransaction((txn) async {
      final rows = await txn.query(
        'operations',
        where: 'id = ?',
        whereArgs: [operationId],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final op = Operation.fromMap(rows.first);
      final nextCollected = (op.collectedProfit + collectedAmount)
          .clamp(0.0, op.profitAmount);

      await txn.update(
        'operations',
        {'collected_profit': nextCollected},
        where: 'id = ?',
        whereArgs: [operationId],
      );
    });
  }
}
