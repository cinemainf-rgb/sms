import 'package:sqflite/sqflite.dart';

import '../../core/database/db_service.dart';
import '../models/maintenance_order.dart';
import '../models/operation.dart';

class MaintenanceRepository {
  final DbService _dbService;

  MaintenanceRepository({DbService? dbService})
      : _dbService = dbService ?? DbService.instance;

  Future<List<MaintenanceOrder>> getOrders({
    MaintenanceStatus? status,
  }) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'maintenance_orders',
      where: status != null ? 'status = ?' : null,
      whereArgs: status != null ? [status.name] : null,
      orderBy: 'created_at DESC',
    );
    return rows.map(MaintenanceOrder.fromMap).toList();
  }

  Future<void> createOrder(MaintenanceOrder order) async {
    final db = await _dbService.database;
    await db.insert(
      'maintenance_orders',
      order.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// تسليم أمر صيانة وتحصيل القيمة وتسجيل الربح في operations
  Future<MaintenanceOrder> deliverOrder({
    required String orderId,
    required String operationId,
    required double finalCost,
    required double profitAmount,
    String? notes,
    DateTime? deliveredAt,
  }) async {
    if (finalCost < 0 || profitAmount < 0) {
      throw ArgumentError('التكلفة النهائية أو الربح لا يمكن أن يكون سالباً');
    }

    final timestamp = deliveredAt ?? DateTime.now();

    return _dbService.runInTransaction((txn) async {
      final rows = await txn.query(
        'maintenance_orders',
        where: 'id = ?',
        whereArgs: [orderId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('أمر الصيانة غير موجود');
      }

      final order = MaintenanceOrder.fromMap(rows.first);
      final updatedOrder = order.copyWith(
        finalCost: finalCost,
        profitAmount: profitAmount,
        status: MaintenanceStatus.delivered,
      );

      await txn.update(
        'maintenance_orders',
        {
          'final_cost': updatedOrder.finalCost,
          'profit_amount': updatedOrder.profitAmount,
          'status': updatedOrder.status.name,
        },
        where: 'id = ?',
        whereArgs: [order.id],
      );

      final operation = Operation(
        id: operationId,
        source: OperationSource.maintenance,
        type: OperationType.maintenanceProfit,
        referenceId: order.id,
        title: 'صيانة (${order.deviceModel}) - ${order.customerName}',
        notes: notes ?? order.issueDescription,
        amount: finalCost,
        profitAmount: profitAmount,
        collectedProfit: profitAmount,
        expenseAmount: 0.0,
        affectsCash: finalCost > 0,
        isProfitable: profitAmount > 0,
        createdAt: timestamp,
      );

      await txn.insert('operations', operation.toMap());

      return updatedOrder;
    });
  }
}
