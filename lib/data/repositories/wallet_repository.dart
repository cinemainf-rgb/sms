import 'package:sqflite/sqflite.dart';

import '../../core/database/db_service.dart';
import '../models/operation.dart';
import '../models/wallet.dart';
import '../models/wallet_transaction.dart';

class WalletRepository {
  final DbService _dbService;

  WalletRepository({DbService? dbService})
      : _dbService = dbService ?? DbService.instance;

  String formatMonthKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
  }

  Future<Wallet> _ensureCurrentMonthReset(
    Transaction txn,
    Wallet wallet, {
    DateTime? referenceDate,
  }) async {
    final now = referenceDate ?? DateTime.now();
    final currentMonth = formatMonthKey(now);

    if (wallet.lastResetMonth == currentMonth) {
      return wallet;
    }

    final updatedWallet = wallet.copyWith(
      monthlyUsed: 0.0,
      lastResetMonth: currentMonth,
    );

    await txn.update(
      'wallets',
      {
        'monthly_used': updatedWallet.monthlyUsed,
        'last_reset_month': updatedWallet.lastResetMonth,
      },
      where: 'id = ?',
      whereArgs: [wallet.id],
    );

    return updatedWallet;
  }

  Future<List<Wallet>> getAllWallets({bool includeInactive = true}) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'wallets',
      where: includeInactive ? null : 'is_active = 1',
      orderBy: 'created_at ASC',
    );

    final wallets = <Wallet>[];
    for (final row in rows) {
      final rawWallet = Wallet.fromMap(row);
      final checkedWallet = await _dbService.runInTransaction(
        (txn) => _ensureCurrentMonthReset(txn, rawWallet),
      );
      wallets.add(checkedWallet);
    }
    return wallets;
  }

  Future<Wallet?> getWalletById(String id) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'wallets',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final rawWallet = Wallet.fromMap(rows.first);
    return _dbService.runInTransaction(
      (txn) => _ensureCurrentMonthReset(txn, rawWallet),
    );
  }

  Future<void> upsertWallet(Wallet wallet) async {
    final db = await _dbService.database;
    await db.insert(
      'wallets',
      wallet.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<WalletTransaction> executeTransaction({
    required String transactionId,
    required String operationId,
    required String walletId,
    required WalletTransactionType type,
    required double amount,
    double commission = 0.0,
    String? counterparty,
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
        'wallets',
        where: 'id = ?',
        whereArgs: [walletId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('المحفظة غير موجودة');
      }

      var wallet = await _ensureCurrentMonthReset(
        txn,
        Wallet.fromMap(rows.first),
        referenceDate: timestamp,
      );

      if (!wallet.isActive) {
        throw StateError('المحفظة غير نشطة');
      }

      final isOutgoing = type == WalletTransactionType.withdraw;
      final nextMonthlyUsed =
          isOutgoing ? wallet.monthlyUsed + amount : wallet.monthlyUsed;
      if (isOutgoing && nextMonthlyUsed > wallet.monthlyLimit) {
        final remaining = wallet.remainingMonthlyLimit;
        throw StateError(
          'تجاوز الحد الشهري للمحفظة. المتبقي هذا الشهر: ${remaining.toStringAsFixed(2)}',
        );
      }

      double nextBalance = wallet.balance;
      bool affectsCash = true;

      switch (type) {
        case WalletTransactionType.deposit:
          nextBalance = wallet.balance + amount;
          affectsCash = true;
          break;
        case WalletTransactionType.withdraw:
          if (wallet.balance < amount) {
            throw StateError('رصيد المحفظة غير كافٍ لإتمام العملية');
          }
          nextBalance = wallet.balance - amount;
          affectsCash = true;
          break;
        case WalletTransactionType.adjustment:
          nextBalance = amount;
          affectsCash = false;
          break;
      }

      final updatedWallet = wallet.copyWith(
        balance: nextBalance,
        monthlyUsed: nextMonthlyUsed,
      );

      await txn.update(
        'wallets',
        {
          'balance': updatedWallet.balance,
          'monthly_used': updatedWallet.monthlyUsed,
          'last_reset_month': updatedWallet.lastResetMonth,
        },
        where: 'id = ?',
        whereArgs: [wallet.id],
      );

      final txRecord = WalletTransaction(
        id: transactionId,
        walletId: wallet.id,
        type: type,
        amount: amount,
        commission: commission,
        balanceAfter: nextBalance,
        counterparty: counterparty,
        notes: notes,
        createdAt: timestamp,
      );

      await txn.insert('wallet_transactions', txRecord.toMap());

      final hasCommission = commission > 0;
      final opType = type == WalletTransactionType.adjustment
          ? OperationType.capitalTransfer
          : OperationType.walletCommission;

      final operation = Operation(
        id: operationId,
        source: OperationSource.wallet,
        type: opType,
        referenceId: txRecord.id,
        title: _buildOperationTitle(wallet, type),
        notes: notes ?? counterparty,
        amount: amount,
        profitAmount: hasCommission ? commission : 0.0,
        collectedProfit: hasCommission ? commission : 0.0,
        expenseAmount: 0.0,
        affectsCash: affectsCash,
        isProfitable: hasCommission,
        createdAt: timestamp,
      );

      await txn.insert('operations', operation.toMap());

      return txRecord;
    });
  }

  String _buildOperationTitle(
    Wallet wallet,
    WalletTransactionType type,
  ) {
    switch (type) {
      case WalletTransactionType.deposit:
        return 'إيداع محفظة (${wallet.name})';
      case WalletTransactionType.withdraw:
        return 'سحب/تحويل محفظة (${wallet.name})';
      case WalletTransactionType.adjustment:
        return 'تسوية رصيد محفظة (${wallet.name})';
    }
  }

  Future<List<WalletTransaction>> getTransactionsByWallet(
    String walletId, {
    int? limit,
  }) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'wallet_transactions',
      where: 'wallet_id = ?',
      whereArgs: [walletId],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(WalletTransaction.fromMap).toList();
  }
}
