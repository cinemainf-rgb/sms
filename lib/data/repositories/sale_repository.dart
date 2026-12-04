import 'package:sqflite/sqflite.dart';

import '../../core/database/db_service.dart';
import '../models/debt.dart';
import '../models/operation.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';
import 'product_repository.dart';

class SaleDraftItem {
  final String itemId;
  final String productId;
  final String productName;
  final int quantity;
  final double unitCost;
  final double unitPrice;
  final List<String> serialNumbers;

  const SaleDraftItem({
    required this.itemId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitCost,
    required this.unitPrice,
    this.serialNumbers = const [],
  });
}

class SaleRepository {
  final DbService _dbService;
  final ProductRepository _productRepository;

  SaleRepository({
    DbService? dbService,
    ProductRepository? productRepository,
  })  : _dbService = dbService ?? DbService.instance,
        _productRepository = productRepository ??
            ProductRepository(dbService: dbService ?? DbService.instance);

  /// تنفيذ فاتورة بيع كاملة (نقدي أو آجل أو جزئي) مع خصم المخزون وتسجيل الدين والعملية
  Future<Sale> createSale({
    required String saleId,
    required String operationId,
    required String invoiceNumber,
    String? customerId,
    required SalePaymentType paymentType,
    required List<SaleDraftItem> items,
    double discount = 0.0,
    double? paidAmount,
    String? debtId,
    DateTime? dueDate,
    String? notes,
    DateTime? createdAt,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('لا يمكن إنشاء فاتورة بدون أصناف');
    }
    if (discount < 0) {
      throw ArgumentError('قيمة الخصم لا يمكن أن تكون سالبة');
    }

    final timestamp = createdAt ?? DateTime.now();

    return _dbService.runInTransaction((txn) async {
      double subtotal = 0.0;
      double rawProfit = 0.0;
      final saleItems = <SaleItem>[];

      for (final draft in items) {
        if (draft.quantity <= 0) {
          throw ArgumentError('كمية الصنف (${draft.productName}) غير صالحة');
        }

        await _productRepository.deductStock(
          txn: txn,
          productId: draft.productId,
          quantity: draft.quantity,
          saleId: saleId,
          serialNumbers: draft.serialNumbers,
        );

        final lineTotal = draft.quantity * draft.unitPrice;
        final lineProfit = draft.quantity * (draft.unitPrice - draft.unitCost);

        subtotal += lineTotal;
        rawProfit += lineProfit;

        saleItems.add(
          SaleItem(
            id: draft.itemId,
            saleId: saleId,
            productId: draft.productId,
            productName: draft.productName,
            quantity: draft.quantity,
            unitCost: draft.unitCost,
            unitPrice: draft.unitPrice,
            lineTotal: lineTotal,
            lineProfit: lineProfit,
            serialNumbers: draft.serialNumbers,
          ),
        );
      }

      if (discount > subtotal) {
        throw ArgumentError('قيمة الخصم أكبر من إجمالي الفاتورة');
      }

      final totalAmount = subtotal - discount;
      final totalProfit = (rawProfit - discount) > 0 ? (rawProfit - discount) : 0.0;

      double resolvedPaid = 0.0;
      switch (paymentType) {
        case SalePaymentType.cash:
          resolvedPaid = totalAmount;
          break;
        case SalePaymentType.credit:
          resolvedPaid = 0.0;
          break;
        case SalePaymentType.partial:
          resolvedPaid = (paidAmount ?? 0.0).clamp(0.0, totalAmount);
          break;
      }

      final remaining = (totalAmount - resolvedPaid).clamp(0.0, totalAmount);
      final isCreditSale = remaining > 0;

      if (isCreditSale && (customerId == null || customerId.trim().isEmpty)) {
        throw StateError('يجب اختيار عميل عند وجود مبلغ آجل أو متبقٍ في الفاتورة');
      }

      // حساب الربح المحصّل حسب نسبة المدفوع نقداً من الفاتورة
      final double collectedProfit = totalAmount > 0
          ? (totalProfit * (resolvedPaid / totalAmount)).clamp(0.0, totalProfit)
          : 0.0;

      final sale = Sale(
        id: saleId,
        invoiceNumber: invoiceNumber,
        customerId: customerId,
        paymentType: paymentType,
        subtotal: subtotal,
        discount: discount,
        totalAmount: totalAmount,
        paidAmount: resolvedPaid,
        totalProfit: totalProfit,
        collectedProfit: collectedProfit,
        notes: notes,
        createdAt: timestamp,
      );

      await txn.insert('sales', sale.toMap());

      for (final item in saleItems) {
        await txn.insert('sale_items', item.toMap());
      }

      if (isCreditSale) {
        final resolvedDebtId = debtId ?? 'debt_$saleId';
        final debt = Debt(
          id: resolvedDebtId,
          customerId: customerId!,
          saleId: saleId,
          totalAmount: remaining,
          paidAmount: 0.0,
          remainingAmount: remaining,
          dueDate: dueDate,
          isSettled: false,
          notes: notes ?? 'متبقي فاتورة رقم $invoiceNumber',
          createdAt: timestamp,
        );
        await txn.insert('debts', debt.toMap());
      }

      final opType = paymentType == SalePaymentType.cash && !isCreditSale
          ? OperationType.saleCash
          : OperationType.saleCredit;

      final operation = Operation(
        id: operationId,
        source: OperationSource.pos,
        type: opType,
        referenceId: saleId,
        title: 'فاتورة بيع رقم $invoiceNumber',
        notes: notes,
        amount: totalAmount,
        profitAmount: totalProfit,
        collectedProfit: collectedProfit,
        expenseAmount: 0.0,
        affectsCash: resolvedPaid > 0,
        isProfitable: totalProfit > 0,
        createdAt: timestamp,
      );

      await txn.insert('operations', operation.toMap());

      return sale;
    });
  }

  Future<List<Sale>> getSalesByRange({
    required DateTime start,
    required DateTime end,
  }) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'sales',
      where: 'created_at >= ? AND created_at <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'created_at DESC',
    );
    return rows.map(Sale.fromMap).toList();
  }
}
