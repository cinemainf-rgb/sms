import 'package:sqflite/sqflite.dart';

import '../../core/database/db_service.dart';
import '../models/customer.dart';
import '../models/debt.dart';
import '../models/operation.dart';

class DebtRepository {
  final DbService _dbService;

  DebtRepository({DbService? dbService})
      : _dbService = dbService ?? DbService.instance;

  Future<List<Customer>> getAllCustomers() async {
    final db = await _dbService.database;
    final rows = await db.query('customers', orderBy: 'name ASC');
    return rows.map(Customer.fromMap).toList();
  }

  Future<Customer?> getCustomerById(String id) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Customer.fromMap(rows.first);
  }

  Future<void> upsertCustomer(Customer customer) async {
    final db = await _dbService.database;
    await db.insert(
      'customers',
      customer.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Debt>> getDebts({
    String? customerId,
    bool onlyUnsettled = false,
  }) async {
    final db = await _dbService.database;
    final whereParts = <String>[];
    final whereArgs = <Object?>[];

    if (customerId != null && customerId.isNotEmpty) {
      whereParts.add('customer_id = ?');
      whereArgs.add(customerId);
    }
    if (onlyUnsettled) {
      whereParts.add('is_settled = 0');
    }

    final rows = await db.query(
      'debts',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'created_at DESC',
    );

    return rows.map(Debt.fromMap).toList();
  }

  /// إنشاء دين جديد مرتبط بعميل (وفاتورة اختيارية) مع إمكانية تسجيل ربح آجل ابتدائي
  Future<void> createDebt({
    required Debt debt,
    required String operationId,
    double deferredProfit = 0.0,
  }) async {
    if (debt.totalAmount <= 0) {
      throw ArgumentError('قيمة الدين يجب أن تكون أكبر من صفر');
    }

    await _dbService.runInTransaction((txn) async {
      final custRows = await txn.query(
        'customers',
        where: 'id = ?',
        whereArgs: [debt.customerId],
        limit: 1,
      );
      if (custRows.isEmpty) {
        throw StateError('العميل غير موجود');
      }

      final paid = debt.paidAmount.clamp(0.0, debt.totalAmount);
      final remaining = (debt.totalAmount - paid).clamp(0.0, debt.totalAmount);
      final settled = remaining <= 0;

      final normalizedDebt = debt.copyWith(
        paidAmount: paid,
        remainingAmount: remaining,
        isSettled: settled,
      );

      await txn.insert('debts', normalizedDebt.toMap());

      final hasProfit = deferredProfit > 0;
      final collectedInitial = settled && hasProfit ? deferredProfit : 0.0;

      final operation = Operation(
        id: operationId,
        source: OperationSource.debt,
        type: OperationType.saleCredit,
        referenceId: normalizedDebt.id,
        title: 'دين آجل (${Customer.fromMap(custRows.first).name})',
        notes: normalizedDebt.notes,
        amount: normalizedDebt.totalAmount,
        profitAmount: hasProfit ? deferredProfit : 0.0,
        collectedProfit: collectedInitial,
        expenseAmount: 0.0,
        affectsCash: paid > 0,
        isProfitable: hasProfit,
        createdAt: normalizedDebt.createdAt,
      );

      await txn.insert('operations', operation.toMap());
    });
  }

  /// تحصيل دفعة من دين وتسجيل التحصيل في operations وتحويل الربح الآجل إلى محصّل
  Future<Debt> collectPayment({
    required String debtId,
    required String operationId,
    required double paymentAmount,
    String? notes,
    DateTime? createdAt,
  }) async {
    if (paymentAmount <= 0) {
      throw ArgumentError('قيمة الدفعة يجب أن تكون أكبر من صفر');
    }

    final timestamp = createdAt ?? DateTime.now();

    return _dbService.runInTransaction((txn) async {
      final debtRows = await txn.query(
        'debts',
        where: 'id = ?',
        whereArgs: [debtId],
        limit: 1,
      );
      if (debtRows.isEmpty) {
        throw StateError('سجل الدين غير موجود');
      }

      final currentDebt = Debt.fromMap(debtRows.first);
      if (currentDebt.isSettled || currentDebt.remainingAmount <= 0) {
        throw StateError('هذا الدين مسدد بالكامل بالفعل');
      }

      final actualPayment = paymentAmount > currentDebt.remainingAmount
          ? currentDebt.remainingAmount
          : paymentAmount;

      final nextPaid = currentDebt.paidAmount + actualPayment;
      final nextRemaining =
          (currentDebt.totalAmount - nextPaid).clamp(0.0, currentDebt.totalAmount);
      final nextSettled = nextRemaining <= 0;

      final updatedDebt = currentDebt.copyWith(
        paidAmount: nextPaid,
        remainingAmount: nextRemaining,
        isSettled: nextSettled,
      );

      await txn.update(
        'debts',
        {
          'paid_amount': updatedDebt.paidAmount,
          'remaining_amount': updatedDebt.remainingAmount,
          'is_settled': updatedDebt.isSettled ? 1 : 0,
        },
        where: 'id = ?',
        whereArgs: [currentDebt.id],
      );

      // تحويل جزء من الربح الآجل المرتبط بالدين إلى ربح محصّل بنسبة السداد
      double convertedProfit = 0.0;
      final relatedOps = await txn.query(
        'operations',
        where: 'reference_id = ? AND source = ?',
        whereArgs: [currentDebt.id, OperationSource.debt.name],
        limit: 1,
      );

      if (relatedOps.isNotEmpty) {
        final parentOp = Operation.fromMap(relatedOps.first);
        if (parentOp.pendingProfit > 0 && currentDebt.totalAmount > 0) {
          final ratio = (actualPayment / currentDebt.totalAmount).clamp(0.0, 1.0);
          convertedProfit = (parentOp.profitAmount * ratio)
              .clamp(0.0, parentOp.pendingProfit);

          final nextParentCollected = (parentOp.collectedProfit + convertedProfit)
              .clamp(0.0, parentOp.profitAmount);

          await txn.update(
            'operations',
            {'collected_profit': nextParentCollected},
            where: 'id = ?',
            whereArgs: [parentOp.id],
          );
        }
      }

      final custRows = await txn.query(
        'customers',
        where: 'id = ?',
        whereArgs: [currentDebt.customerId],
        limit: 1,
      );
      final customerName = custRows.isNotEmpty
          ? Customer.fromMap(custRows.first).name
          : 'عميل';

      final collectionOp = Operation(
        id: operationId,
        source: OperationSource.debt,
        type: OperationType.debtCollection,
        referenceId: currentDebt.id,
        title: 'تحصيل قسط/دين ($customerName)',
        notes: notes,
        amount: actualPayment,
        profitAmount: 0.0,
        collectedProfit: 0.0,
        expenseAmount: 0.0,
        affectsCash: true,
        isProfitable: false,
        createdAt: timestamp,
      );

      await txn.insert('operations', collectionOp.toMap());

      return updatedDebt;
    });
  }
}
