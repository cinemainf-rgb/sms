import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/database/db_service.dart';

class DebtsExpensesScreen extends StatefulWidget {
  const DebtsExpensesScreen({super.key});

  @override
  State<DebtsExpensesScreen> createState() => _DebtsExpensesScreenState();
}

class _DebtsExpensesScreenState extends State<DebtsExpensesScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _expenses = [];
  List<dynamic> _debts = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    final dbService = context.read<DbService>();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final db = await dbService.database;
      final expRows = await db.query(
        'expenses',
        orderBy: 'id DESC',
      );
      final debtRows = await db.query(
        'debts',
        orderBy: 'id DESC',
      );

      if (!mounted) return;
      setState(() {
        _expenses = expRows;
        _debts = debtRows;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'تعذر تحميل الديون والمصروفات: $e';
      });
    }
  }

  Future<void> _showAddExpenseDialog() async {
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    final notesController = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('تسجيل مصروف جديد'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'بيان المصروف'),
                  ),
                  TextField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'المبلغ'),
                  ),
                  TextField(
                    controller: notesController,
                    decoration: const InputDecoration(
                        labelText: 'ملاحظات (اختياري)'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('حفظ'),
              ),
            ],
          ),
        );
      },
    );

    if (saved != true || !mounted) return;

    final title = titleController.text.trim();
    final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
    final notes = notesController.text.trim();

    if (title.isEmpty || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أدخل بيان المصروف ومبلغاً صحيحاً'),
        ),
      );
      return;
    }

    final dbService = context.read<DbService>();
    final nowIso = DateTime.now().toIso8601String();

    try {
      final db = await dbService.database;
      await db.transaction((txn) async {
        await txn.insert('expenses', {
          'title': title,
          'amount': amount,
          'notes': notes.isNotEmpty ? notes : null,
          'created_at': nowIso,
        });

        await txn.insert('operations', {
          'title': 'مصروف: $title',
          'type': 'expense',
          'amount': amount,
          'notes': notes.isNotEmpty ? notes : 'تسجيل مصروف: $title',
          'created_at': nowIso,
        });
      });

      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم تسجيل المصروف بنجاح'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ أثناء حفظ المصروف: $e'),
        ),
      );
    }
  }

  Future<void> _showAddDebtDialog() async {
    final customerController = TextEditingController();
    final amountController = TextEditingController();
    final notesController = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('إضافة دين جديد'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: customerController,
                    decoration: const InputDecoration(labelText: 'اسم العميل'),
                  ),
                  TextField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'قيمة الدين'),
                  ),
                  TextField(
                    controller: notesController,
                    decoration: const InputDecoration(
                        labelText: 'تفاصيل / ملاحظات (اختياري)'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('حفظ'),
              ),
            ],
          ),
        );
      },
    );

    if (saved != true || !mounted) return;

    final customerName = customerController.text.trim();
    final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
    final notes = notesController.text.trim();

    if (customerName.isEmpty || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أدخل اسم العميل وقيمة دين صحيحة'),
        ),
      );
      return;
    }

    final dbService = context.read<DbService>();
    final nowIso = DateTime.now().toIso8601String();

    try {
      final db = await dbService.database;
      await db.transaction((txn) async {
        await txn.insert('debts', {
          'customer_name': customerName,
          'total_amount': amount,
          'remaining_amount': amount,
          'is_settled': 0,
          'notes': notes.isNotEmpty ? notes : null,
          'created_at': nowIso,
        });

        await txn.insert('operations', {
          'title': 'دين على: $customerName',
          'type': 'debt',
          'amount': amount,
          'notes': notes.isNotEmpty ? notes : 'تسجيل دين مستحق على $customerName',
          'created_at': nowIso,
        });
      });

      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم تسجيل الدين بنجاح'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ أثناء حفظ الدين: $e'),
        ),
      );
    }
  }

  Future<void> _settleDebt(Map<String, dynamic> debt) async {
    final debtId = debt['id'];
    final customerName = (debt['customer_name'] ?? 'عميل').toString();
    final remaining = (debt['remaining_amount'] as num?)?.toDouble() ?? 0.0;

    if (remaining <= 0) return;

    final dbService = context.read<DbService>();
    final nowIso = DateTime.now().toIso8601String();

    try {
      final db = await dbService.database;
      await db.transaction((txn) async {
        await txn.update(
          'debts',
          {
            'remaining_amount': 0.0,
            'is_settled': 1,
          },
          where: 'id = ?',
          whereArgs: [debtId],
        );

        await txn.insert('operations', {
          'title': 'تحصيل دين: $customerName',
          'type': 'debt_payment',
          'amount': remaining,
          'notes': 'تسوية وتحصيل دين $customerName',
          'created_at': nowIso,
        });
      });

      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تحصيل دين "$customerName"'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر تسوية الدين: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('الديون والمصروفات'),
            actions: [
              IconButton(
                onPressed: _isLoading ? null : _loadData,
                icon: const Icon(Icons.refresh),
                tooltip: 'تحديث',
              ),
            ],
            bottom: const TabBar(
              tabs: [
                Tab(text: 'الديون المستحقة'),
                Tab(text: 'المصروفات'),
              ],
            ),
          ),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(_errorMessage!),
                      ),
                    )
                  : TabBarView(
                      children: [
                        _buildDebtsTab(),
                        _buildExpensesTab(),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildDebtsTab() {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDebtDialog,
        icon: const Icon(Icons.person_add),
        label: const Text('دين جديد'),
      ),
      body: _debts.isEmpty
          ? const Center(child: Text('لا توجد ديون مسجلة حالياً.'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _debts.length,
              itemBuilder: (context, index) {
                final item = _debts[index] as Map<String, dynamic>;
                final customer = (item['customer_name'] ?? 'عميل').toString();
                final remaining =
                    (item['remaining_amount'] as num?)?.toDouble() ?? 0.0;
                final isSettled =
                    ((item['is_settled'] as num?)?.toInt() ?? 0) == 1 ||
                        remaining <= 0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Icon(
                      isSettled ? Icons.check_circle : Icons.hourglass_bottom,
                      color: isSettled ? Colors.green : Colors.orange.shade800,
                    ),
                    title: Text(
                      customer,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      isSettled
                          ? 'مسدد بالكامل'
                          : 'المتبقي: ${remaining.toStringAsFixed(2)}',
                    ),
                    trailing: isSettled
                        ? const Text('خالص')
                        : ElevatedButton(
                            onPressed: () => _settleDebt(item),
                            child: const Text('تحصيل'),
                          ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildExpensesTab() {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddExpenseDialog,
        icon: const Icon(Icons.add),
        label: const Text('مصروف جديد'),
      ),
      body: _expenses.isEmpty
          ? const Center(child: Text('لا توجد مصروفات مسجلة حالياً.'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _expenses.length,
              itemBuilder: (context, index) {
                final item = _expenses[index] as Map<String, dynamic>;
                final title = (item['title'] ?? 'مصروف').toString();
                final amount = (item['amount'] as num?)?.toDouble() ?? 0.0;
                final notes = (item['notes'] ?? '').toString();

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const Icon(Icons.payments_outlined),
                    title: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: notes.isNotEmpty ? Text(notes) : null,
                    trailing: Text(
                      amount.toStringAsFixed(2),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
