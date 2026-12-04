import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DbService {
  DbService._();

  static final DbService instance = DbService._();
  static Database? _database;

  static const String _dbName = 'fazlaka_pro.db';
  static const int _dbVersion = 1;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE operations (
        id TEXT PRIMARY KEY,
        source TEXT NOT NULL,
        type TEXT NOT NULL,
        reference_id TEXT,
        title TEXT NOT NULL,
        notes TEXT,
        amount REAL NOT NULL DEFAULT 0.0,
        profit_amount REAL NOT NULL DEFAULT 0.0,
        collected_profit REAL NOT NULL DEFAULT 0.0,
        pending_profit REAL NOT NULL DEFAULT 0.0,
        expense_amount REAL NOT NULL DEFAULT 0.0,
        affects_cash INTEGER NOT NULL DEFAULT 1,
        is_profitable INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE wallets (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        provider_name TEXT NOT NULL,
        phone_number TEXT,
        balance REAL NOT NULL DEFAULT 0.0,
        monthly_limit REAL NOT NULL DEFAULT 200000.0,
        monthly_used REAL NOT NULL DEFAULT 0.0,
        last_reset_month TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE wallet_transactions (
        id TEXT PRIMARY KEY,
        wallet_id TEXT NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        commission REAL NOT NULL DEFAULT 0.0,
        balance_after REAL NOT NULL,
        counterparty TEXT,
        notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (wallet_id) REFERENCES wallets (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_operations_created_at ON operations (created_at)
    ''');
    await db.execute('''
      CREATE INDEX idx_wallet_tx_wallet_id ON wallet_transactions (wallet_id)
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // تُضاف ترقيات الجداول مستقبلًا هنا حسب رقم النسخة
  }

  Future<T> runInTransaction<T>(Future<T> Function(Transaction txn) action) async {
    final db = await database;
    return db.transaction<T>(action);
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
