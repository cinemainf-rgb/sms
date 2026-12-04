import 'package:sqflite/sqflite.dart';

import '../../core/database/db_service.dart';
import '../models/mikrotik_card.dart';
import '../models/operation.dart';

class MikrotikCardRepository {
  final DbService _dbService;

  MikrotikCardRepository({DbService? dbService})
      : _dbService = dbService ?? DbService.instance;

  Future<List<MikrotikCard>> getCards({MikrotikCardStatus? status}) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'mikrotik_cards',
      where: status != null ? 'status = ?' : null,
      whereArgs: status != null ? [status.name] : null,
      orderBy: 'created_at DESC',
    );
    return rows.map(MikrotikCard.fromMap).toList();
  }

  Future<void> insertCardsBatch(List<MikrotikCard> cards) async {
    if (cards.isEmpty) return;

    await _dbService.runInTransaction((txn) async {
      for (final card in cards) {
        final cleanCode = card.code.trim();
        if (cleanCode.isEmpty) {
          throw ArgumentError('كود الكارت لا يمكن أن يكون فارغاً');
        }

        final existing = await txn.query(
          'mikrotik_cards',
          where: 'code = ?',
          whereArgs: [cleanCode],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          throw StateError('كود الكارت ($cleanCode) مسجل مسبقاً');
        }

        await txn.insert(
          'mikrotik_cards',
          card.copyWith(code: cleanCode).toMap(),
        );
      }
    });
  }

  /// بيع كارت ميكروتك وتسجيل العملية في operations
  Future<MikrotikCard> sellCard({
    required String cardId,
    required String operationId,
    double profitAmount = 0.0,
    String? notes,
    DateTime? soldAt,
  }) async {
    final timestamp = soldAt ?? DateTime.now();

    return _dbService.runInTransaction((txn) async {
      final rows = await txn.query(
        'mikrotik_cards',
        where: 'id = ?',
        whereArgs: [cardId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('الكارت غير موجود');
      }

      final card = MikrotikCard.fromMap(rows.first);
      if (card.status != MikrotikCardStatus.active) {
        throw StateError('الكارت غير متاح للبيع (الحالة: ${card.status.name})');
      }

      final updatedCard = card.copyWith(status: MikrotikCardStatus.sold);
      await txn.update(
        'mikrotik_cards',
        {'status': updatedCard.status.name},
        where: 'id = ?',
        whereArgs: [card.id],
      );

      final safeProfit = profitAmount.clamp(0.0, card.price);
      final operation = Operation(
        id: operationId,
        source: OperationSource.mikrotik,
        type: OperationType.mikrotikCard,
        referenceId: card.id,
        title: card.isRenewal
            ? 'تجديد باقة ميكروتك (${card.code})'
            : 'بيع كارت ميكروتك (${card.code})',
        notes: notes,
        amount: card.price,
        profitAmount: safeProfit,
        collectedProfit: safeProfit,
        expenseAmount: 0.0,
        affectsCash: true,
        isProfitable: safeProfit > 0,
        createdAt: timestamp,
      );[span_1](start_span)[span_1](end_span)

      await txn.insert('operations', operation.toMap());

      return updatedCard;
    });
  }
}
