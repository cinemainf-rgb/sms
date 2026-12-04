import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/database/db_service.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List> _products = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProducts();
    });
  }

  Future<void> _loadProducts() async {
    if (!mounted) return;
    final dbService = context.read<DbService>();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final db = await dbService.database;
      final rows = await db.query(
        'products',
        orderBy: 'id DESC',
      );
      if (!mounted) return;
      setState(() {
        _products = rows;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'تعذر تحميل الأصناف: $e';
      });
    }
  }

  Future<void> _showAddProductDialog() async {
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final costController = TextEditingController(text: '0');
    final qtyController = TextEditingController(text: '1');

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('إضافة صنف جديد'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'اسم الصنف'),
                  ),
                  TextField(
                    controller: priceController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'سعر البيع'),
                  ),
                  TextField(
                    controller: costController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'سعر التكلفة'),
                  ),
                  TextField(
                    controller: qtyController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'الكمية المتاحة'),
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
    final sellPrice = double.tryParse(priceController.text.trim()) ?? 0.0;
    final costPrice = double.tryParse(costController.text.trim()) ?? 0.0;
    final quantity = int.tryParse(qtyController.text.trim()) ?? 0;

    if (name.isEmpty || sellPrice <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أدخل اسم الصنف وسعر بيع صحيح'),
          textDirection: TextDirection.rtl,
        ),
      );
      return;
    }

    final dbService = context.read<DbService>();

    try {
      final db = await dbService.database;
      await db.insert('products', {
        'name': name,
        'sell_price': sellPrice,
        'cost_price': costPrice,
        'quantity': quantity,
        'created_at': DateTime.now().toIso8601String(),
      });
      await _loadProducts();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ أثناء حفظ الصنف: $e'),
          textDirection: TextDirection.rtl,
        ),
      );
    }
  }

  Future<void> _sellOneUnit(Map<String, dynamic> product) async {
    final id = product['id'];
    final name = (product['name'] ?? 'صنف').toString();
    final sellPrice = (product['sell_price'] as num?)?.toDouble() ?? 0.0;
    final costPrice = (product['cost_price'] as num?)?.toDouble() ?? 0.0;
    final currentQty = (product['quantity'] as num?)?.toInt() ?? 0;

    if (currentQty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('الكمية غير متوفرة للصنف "$name"'),
          textDirection: TextDirection.rtl,
        ),
      );
      return;
    }

    final dbService = context.read<DbService>();
    final nowIso = DateTime.now().toIso8601String();
    final profit = sellPrice - costPrice;

    try {
      final db = await dbService.database;
      await db.transaction((txn) async {
        await txn.update(
          'products',
          {'quantity': currentQty - 1},
          where: 'id = ?',
          whereArgs: [id],
        );

        await txn.insert('sales', {
          'product_id': id,
          'product_name': name,
          'quantity': 1,
          'total_amount': sellPrice,
          'collected_profit': profit,
          'created_at': nowIso,
        });

        await txn.insert('operations', {
          'title': 'بيع: $name',
          'type': 'sale',
          'amount': sellPrice,
          'notes': 'تم بيع وحدة واحدة من $name',
          'created_at': nowIso,
        });
      });

      await _loadProducts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تسجيل بيع "$name" بنجاح'),
          textDirection: TextDirection.rtl,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر إتمام البيع: $e'),
          textDirection: TextDirection.rtl,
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
          title: const Text('نقطة البيع والأصناف'),
          actions: [
            IconButton(
              onPressed: _isLoading ? null : _loadProducts,
              icon: const Icon(Icons.refresh),
              tooltip: 'تحديث الأصناف',
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showAddProductDialog,
          icon: const Icon(Icons.add),
          label: const Text('صنف جديد'),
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
                : _products.isEmpty
                    ? const Center(
                        child: Text('لا توجد أصناف بعد. اضغط على "صنف جديد".'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _products.length,
                        itemBuilder: (context, index) {
                          final item = _products[index];
                          final name = (item['name'] ?? '').toString();
                          final sellPrice =
                              (item['sell_price'] as num?)?.toDouble() ?? 0.0;
                          final qty = (item['quantity'] as num?)?.toInt() ?? 0;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              title: Text(
                                name,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                'السعر: ${sellPrice.toStringAsFixed(2)}  |  المتاح: $qty',
                              ),
                              trailing: ElevatedButton(
                                onPressed: () => _sellOneUnit(item),
                                child: const Text('بيع (1)'),
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
