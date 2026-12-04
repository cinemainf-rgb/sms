import 'package:sqflite/sqflite.dart';

import '../../core/database/db_service.dart';
import '../models/expense.dart';
import '../models/operation.dart';

class ExpenseRepository {
  final DbService _dbService;

  ExpenseRepository({DbService? dbService})
      : _dbService = dbService ?? DbService.instance;

  Future<void> createExpense({
    required Expense expense,
    required String operationId,
  }) async {
    if (expense.amount <= 0) {
      throw ArgumentError('قيمة المصروف يجب أن تكون أكبر من صفر');
    }

    await _dbService.runInTransaction((txn) async {
      await txn.insert('expenses', expense.toMap());

      final operation = Operation(
        id: operationId,
        source: OperationSource.expense,
        type: OperationType.expense,
        referenceId: expense.id,
        title: '${expense.category}: ${expense.title}',
        notes: expense.notes,
        amount: expense.amount,
        profitAmount: 0.0,
        collectedProfit: 0.0,
        expenseAmount: expense.amount,
        affectsCash: true,
        isProfitable: false,
        createdAt: expense.createdAt,
      );

      await txn.insert('operations', operation.toMap());
    });
  }

  Future<List<Expense>> getExpensesByRange({
    required DateTime start,
    required DateTime end,
  }) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'expenses',
      where: 'created_at >= ? AND created_at <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'created_at DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }
}
