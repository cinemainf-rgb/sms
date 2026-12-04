import 'package:sqflite/sqflite.dart';

import '../../core/database/db_service.dart';
import '../models/machine_transaction.dart';
import '../models/operation.dart';
import '../models/pos_machine.dart';

class MachineRepository {
  final DbService _dbService;

  MachineRepository({DbService? dbService})
      : _dbService = dbService ?? DbService.instance;

  Future<List<PosMachine>> getAllMachines({bool includeInactive = true}) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'pos_machines',
      where: includeInactive ? null : 'is_active = 1',
      orderBy: 'created_at ASC',
    );
    return rows.map(PosMachine.fromMap).toList();
  }

  Future<PosMachine?> getMachineById(String id) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'pos_machines',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PosMachine.fromMap(rows.first);
  }

  Future<void> upsertMachine(PosMachine machine) async {
    final db = await _dbService.database;
    await db.insert(
      'pos_machines',
      machine.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<MachineTransaction> executeTransaction({
    required String transactionId,
    required String operationId,
    required String machineId,
    required MachineTransactionType type,
    required double amount,
    double commission = 0.0,
    String? notes,
    DateTime? createdAt,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('قيمة العملية يجب أن تكون أكبر من صفر');
    }
    if (commission < 0) {
      throw ArgumentError('قيمة العمولة لا يمكن أن تكون سالبة');
    }

    final timestamp = createdAt ?? DateTime.now();

    return _dbService.runInTransaction((txn) async {
      final rows = await txn.query(
        'pos_machines',
        where: 'id = ?',
        whereArgs: [machineId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('الماكينة غير موجودة');
      }

      final machine = PosMachine.fromMap(rows.first);
      if (!machine.isActive) {
        throw StateError('الماكينة غير نشطة');
      }

      double nextBalance = machine.balance;
      bool affectsCash = true;
      OperationType opType = OperationType.machineTopUp;
      double profit = 0.0;
      bool isProfitable = false;

      switch (type) {
        case MachineTransactionType.topUp:
          nextBalance = machine.balance + amount;
          affectsCash = true;
          opType = OperationType.machineTopUp;
          profit = 0.0;
          isProfitable = false;
          break;
        case MachineTransactionType.serviceSale:
          if (machine.balance < amount) {
            throw StateError('رصيد الماكينة غير كافٍ لإتمام العملية');
          }
          nextBalance = machine.balance - amount;
          affectsCash = true;
          opType = OperationType.machineCommission;
          profit = commission;
          isProfitable = commission > 0;
          break;
        case MachineTransactionType.adjustment:
          nextBalance = amount;
          affectsCash = false;
          opType = OperationType.capitalTransfer;
          profit = 0.0;
          isProfitable = false;
          break;
      }

      await txn.update(
        'pos_machines',
        {'balance': nextBalance},
        where: 'id = ?',
        whereArgs: [machine.id],
      );

      final txRecord = MachineTransaction(
        id: transactionId,
        machineId: machine.id,
        type: type,
        amount: amount,
        commission: commission,
        balanceAfter: nextBalance,
        notes: notes,
        createdAt: timestamp,
      );

      await txn.insert('machine_transactions', txRecord.toMap());

      final operation = Operation(
        id: operationId,
        source: OperationSource.machine,
        type: opType,
        referenceId: txRecord.id,
        title: _buildOperationTitle(machine, type),
        notes: notes,
        amount: amount,
        profitAmount: profit,
        collectedProfit: profit,
        expenseAmount: 0.0,
        affectsCash: affectsCash,
        isProfitable: isProfitable,
        createdAt: timestamp,
      );

      await txn.insert('operations', operation.toMap());

      return txRecord;
    });
  }

  String _buildOperationTitle(
    PosMachine machine,
    MachineTransactionType type,
  ) {
    switch (type) {
      case MachineTransactionType.topUp:
        return 'شحن رصيد ماكينة (${machine.name})';
      case MachineTransactionType.serviceSale:
        return 'عملية عبر ماكينة (${machine.name})';
      case MachineTransactionType.adjustment:
        return 'تسوية رصيد ماكينة (${machine.name})';
    }
  }

  Future<List<MachineTransaction>> getTransactionsByMachine(
    String machineId, {
    int? limit,
  }) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'machine_transactions',
      where: 'machine_id = ?',
      whereArgs: [machineId],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(MachineTransaction.fromMap).toList();
  }
}
