import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/database/db_service.dart';
import '../../data/models/operation.dart';
import '../../data/repositories/expense_repository.dart';
import '../../data/repositories/mikrotik_card_repository.dart';
import '../../data/repositories/sale_repository.dart';
import 'debts_expenses_screen.dart';
import 'pos_screen.dart';
import 'wallets_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = true;
  String? _errorMessage;

  double _todaySalesTotal = 0.0;
  double _todayCollectedProfit = 0.0;
  double _todayExpensesTotal = 0.0;
  double _openDebtsTotal = 0.0;
  int _activeMikrotikCards = 0;
  int _openMaintenanceCount = 0;
  List<Operation> _recentOperations = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDashboardData();
    });
  }

  Future<void> _loadDashboardData() async {
    if (!mounted) return;

    final dbService = context.read<DbService>();
    final saleRepo = context.read<SaleRepository>();
    final expenseRepo = context.read<ExpenseRepository>();
    final cardRepo = context.read<MikrotikCardRepository>();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

      final db = await dbService.database;
      final todaySales = await saleRepo.getSalesByRange(
        start: startOfDay,
        end: endOfDay,
      );
      final todayExpenses = await expenseRepo.getExpensesByRange(
        start: startOfDay,
        end: endOfDay,
      );
      final cards = await cardRepo.getCards();

      final debtRows = await db.query(
        'debts',
        where: 'is_settled = ? AND remaining_amount > ?',
        whereArgs: [0, 0.0],
      );

      final maintenanceRows = await db.query(
        'maintenance_orders',
        where: 'status NOT IN (?, ?)',
        whereArgs: ['delivered', 'cancelled'],
      );

      final operationRows = await db.query(
        'operations',
        orderBy: 'created_at DESC',
        limit: 10,
      );

      double salesSum = 0.0;
      double profitSum = 0.0;
      for (final sale in todaySales) {
        salesSum += sale.totalAmount;
        profitSum += sale.collectedProfit;
      }

      double expensesSum = 0.0;
      for (final exp in todayExpenses) {
        expensesSum += exp.amount;
      }

      double openDebtsSum = 0.0;
      for (final row in debtRows) {
        final rawRemaining = row['remaining_amount'];
        if (rawRemaining is num) {
          openDebtsSum += rawRemaining.toDouble();
        }
      }

      final activeCardsCount = cards
          .where((c) => c.status.name == 'active')
          .length;

      final operations = operationRows.map(Operation.fromMap).toList();

      if (!mounted) return;
      setState(() {
        _todaySalesTotal = salesSum;
        _todayCollectedProfit = profitSum;
        _todayExpensesTotal = expensesSum;
        _openDebtsTotal = openDebtsSum;
        _activeMikrotikCards = activeCardsCount;
        _openMaintenanceCount = maintenanceRows.length;
        _recentOperations = operations;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'تعذر تحميل بيانات لوحة التحكم: $e';
      });
    }
  }

  Future<void> _openPosScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PosScreen()),
    );
    if (!mounted) return;
    await _loadDashboardData();
  }

  Future<void> _openWalletsScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const WalletsScreen()),
    );
    if (!mounted) return;
    await _loadDashboardData();
  }

  Future<void> _openDebtsExpensesScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DebtsExpensesScreen()),
    );
    if (!mounted) return;
    await _loadDashboardData();
  }

  void _showComingSoon(String sectionName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'شاشة "$sectionName" جاهزة للربط في الخطوة القادمة',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('FAZLAKA PRO — الرئيسية'),
          actions: [
            IconButton(
              onPressed: _isLoading ? null : _loadDashboardData,
              icon: const Icon(Icons.refresh),
              tooltip: 'تحديث البيانات',
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _loadDashboardData,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_errorMessage != null) ...[
                      Card(
                        color: colorScheme.errorContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(color: colorScheme.onErrorContainer),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.45,
                      children: [
                        _StatCard(
                          title: 'مبيعات اليوم',
                          value: _todaySalesTotal.toStringAsFixed(2),
                          icon: Icons.point_of_sale,
                          color: colorScheme.primary,
                        ),
                        _StatCard(
                          title: 'أرباح محصّلة اليوم',
                          value: _todayCollectedProfit.toStringAsFixed(2),
                          icon: Icons.trending_up,
                          color: Colors.green.shade700,
                        ),
                        _StatCard(
                          title: 'مصروفات اليوم',
                          value: _todayExpensesTotal.toStringAsFixed(2),
                          icon: Icons.payments_outlined,
                          color: colorScheme.error,
                        ),
                        _StatCard(
                          title: 'ديون مستحقة',
                          value: _openDebtsTotal.toStringAsFixed(2),
                          icon: Icons.account_balance_wallet_outlined,
                          color: Colors.orange.shade800,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _MiniInfoTile(
                            label: 'كروت ميكروتك نشطة',
                            value: '$_activeMikrotikCards',
                            icon: Icons.wifi,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MiniInfoTile(
                            label: 'صيانة قيد التنفيذ',
                            value: '$_openMaintenanceCount',
                            icon: Icons.build_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'أقسام النظام',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _SectionChip(
                          label: 'نقطة البيع والأصناف',
                          icon: Icons.shopping_cart,
                          onTap: _openPosScreen,
                        ),
                        _SectionChip(
                          label: 'المحافظ والعمليات',
                          icon: Icons.swap_horiz,
                          onTap: _openWalletsScreen,
                        ),
                        _SectionChip(
                          label: 'الديون والمصروفات',
                          icon: Icons.receipt_long,
                          onTap: _openDebtsExpensesScreen,
                        ),
                        _SectionChip(
                          label: 'كروت الميكروتك',
                          icon: Icons.router,
                          onTap: () => _showComingSoon('كروت الميكروتك'),
                        ),
                        _SectionChip(
                          label: 'الصيانة والطباعة',
                          icon: Icons.print,
                          onTap: () => _showComingSoon('الصيانة والطباعة'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'آخر العمليات',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    if (_recentOperations.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('لا توجد عمليات مسجلة بعد.'),
                        ),
                      )
                    else
                      ..._recentOperations.map(
                        (op) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const Icon(Icons.history),
                            title: Text(op.title),
                            subtitle: Text(
                              op.notes?.isNotEmpty == true ? op.notes! : op.type.name,
                            ),
                            trailing: Text(
                              op.amount.toStringAsFixed(2),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.bodyMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(icon, color: color, size: 22),
              ],
            ),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniInfoTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MiniInfoTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _SectionChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onTap,
    );
  }
}
