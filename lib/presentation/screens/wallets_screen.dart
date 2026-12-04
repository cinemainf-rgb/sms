import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/database/db_service.dart';

class WalletsScreen extends StatefulWidget {
  const WalletsScreen({super.key});

  @override
  State<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends State<WalletsScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _wallets = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadWallets();
    });
  }

  String _walletDisplayName(Map<String, dynamic> item) {
    final providerName = (item['provider_name'] ?? '').toString().trim();
    if (providerName.isNotEmpty) return providerName;
    final name = (item['name'] ?? '').toString().trim();
    if (name.isNotEmpty) return name;
    return 'محفظة';
  }

  Future<void> _loadWallets() async {
    if (!mounted) return;
    final dbService = context.read<DbService>();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final db = await dbService.database;
      final rows = await db.query(
        'wallets',
        orderBy: 'id DESC',
      );
      if (!mounted) return;
      setState(() {
        _wallets = rows;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'تعذر تحميل المحافظ: $e';
      });
    }
  }

  Future<void> _showAddWalletDialog() async {
    final nameController = TextEditingController();
    final balanceController = TextEditingController(text: '0');

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('إضافة محفظة جديدة'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'اسم المحفظة / المزود',
                    ),
                  ),
                  TextField(
                    controller: balanceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'الرصيد الابتدائي'),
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

    final name = nameController.text.trim();
    final balance = double.tryParse(balanceController.text.trim()) ?? 0.0;

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أدخل اسم المحفظة'),
        ),
      );
      return;
    }

    final dbService = context.read<DbService>();

    try {
      final db = await dbService.database;
      await db.insert('wallets', {
        'provider_name': name,
        'name': name,
        'balance': balance,
        'created_at': DateTime.now().toIso8601String(),
      });
      await _loadWallets();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ أثناء إضافة المحفظة: $e'),
        ),
      );
    }
  }

  Future<void> _showWalletOperationDialog(Map<String, dynamic> wallet) async {
    final walletId = wallet['id'];
    final walletName = _walletDisplayName(wallet);
    final currentBalance = (wallet['balance'] as num?)?.toDouble() ?? 0.0;

    final amountController = TextEditingController();
    final notesController = TextEditingController();
    var selectedType = 'deposit';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                title: Text('عملية على: $walletName'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: selectedType,
                        decoration:
                            const InputDecoration(labelText: 'نوع العملية'),
                        items: const [
                          DropdownMenuItem(
                            value: 'deposit',
                            child: Text('إيداع / استلام'),
                          ),
                          DropdownMenuItem(
                            value: 'withdraw',
                            child: Text('سحب / تحويل'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() {
                              selectedType = val;
                            });
                          }
                        },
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
                    child: const Text('تأكيد'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
    final notes = notesController.text.trim();

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أدخل مبلغاً صحيحاً أكبر من صفر'),
        ),
      );
      return;
    }

    final isDeposit = selectedType == 'deposit';
    final newBalance =
        isDeposit ? currentBalance + amount : currentBalance - amount;
    final opLabel = isDeposit ? 'إيداع محفظة' : 'سحب محفظة';
    final nowIso = DateTime.now().toIso8601String();

    final dbService = context.read<DbService>();

    try {
      final db = await dbService.database;
      await db.transaction((txn) async {
        await txn.update(
          'wallets',
          {'balance': newBalance},
          where: 'id = ?',
          whereArgs: [walletId],
        );

        await txn.insert('operations', {
          'title': '$opLabel: $walletName',
          'type': selectedType,
          'amount': amount,
          'notes': notes.isNotEmpty ? notes : '$opLabel على $walletName',
          'created_at': nowIso,
        });
      });

      await _loadWallets();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('تم تسجيل $opLabel بمبلغ ${amount.toStringAsFixed(2)}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر تنفيذ العملية: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('المحافظ والعمليات'),
          actions: [
            IconButton(
              onPressed: _isLoading ? null : _loadWallets,
              icon: const Icon(Icons.refresh),
              tooltip: 'تحديث المحافظ',
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showAddWalletDialog,
          icon: const Icon(Icons.account_balance_wallet),
          label: const Text('محفظة جديدة'),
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
                : _wallets.isEmpty
                    ? const Center(
                        child:
                            Text('لا توجد محافظ بعد. اضغط على "محفظة جديدة".'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _wallets.length,
                        itemBuilder: (context, index) {
                          final item = _wallets[index] as Map<String, dynamic>;
                          final name = _walletDisplayName(item);
                          final balance =
                              (item['balance'] as num?)?.toDouble() ?? 0.0;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: const Icon(Icons.wallet),
                              title: Text(
                                name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                'الرصيد الحالي: ${balance.toStringAsFixed(2)}',
                              ),
                              trailing: ElevatedButton(
                                onPressed: () =>
                                    _showWalletOperationDialog(item),
                                child: const Text('عملية'),
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
