import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/database/db_service.dart';
import 'data/repositories/debt_repository.dart';
import 'data/repositories/expense_repository.dart';
import 'data/repositories/maintenance_repository.dart';
import 'data/repositories/mikrotik_card_repository.dart';
import 'data/repositories/operation_repository.dart';
import 'data/repositories/product_repository.dart';
import 'data/repositories/sale_repository.dart';
import 'data/repositories/wallet_repository.dart';
import 'presentation/screens/lock_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DbService.instance.database;

  runApp(const FazlakaProApp());
}

class FazlakaProApp extends StatelessWidget {
  const FazlakaProApp({super.key});

  @override
  Widget build(BuildContext context) {
    final dbService = DbService.instance;
    final productRepository = ProductRepository(dbService: dbService);

    return MultiProvider(
      providers: [
        Provider<DbService>.value(value: dbService),
        Provider<ProductRepository>.value(value: productRepository),
        Provider<SaleRepository>(
          create: (_) => SaleRepository(
            dbService: dbService,
            productRepository: productRepository,
          ),
        ),
        Provider<DebtRepository>(
          create: (_) => DebtRepository(dbService: dbService),
        ),
        Provider<WalletRepository>(
          create: (_) => WalletRepository(dbService: dbService),
        ),
        Provider<ExpenseRepository>(
          create: (_) => ExpenseRepository(dbService: dbService),
        ),
        Provider<MikrotikCardRepository>(
          create: (_) => MikrotikCardRepository(dbService: dbService),
        ),
        Provider<MaintenanceRepository>(
          create: (_) => MaintenanceRepository(dbService: dbService),
        ),
        Provider<OperationRepository>(
          create: (_) => OperationRepository(dbService: dbService),
        ),
      ],
      child: MaterialApp(
        title: 'FAZLAKA PRO',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const LockScreen(
          child: FazlakaHomePlaceholder(),
        ),
      ),
    );
  }
}

class FazlakaHomePlaceholder extends StatelessWidget {
  const FazlakaHomePlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text(
          'FAZLAKA PRO - جاهز لربط الشاشات',
          textDirection: TextDirection.rtl,
        ),
      ),
    );
  }
}
