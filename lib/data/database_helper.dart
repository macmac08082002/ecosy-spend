/// Offline-first SQLite database helper for Ecosy Spend (`pro.ecosy.spend`).
///
/// Tables:
/// 1. `wallets`
/// 2. `categories` (14 seeded categories using pure vector icon keys — 0 emojis!)
/// 3. `transactions`
/// 4. `recurring_bills`
/// 5. `fx_rates_cache`
/// 6. `app_settings`
library;

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

class SeedData {
  SeedData._();

  static const List<CategoryModel> defaultCategories = <CategoryModel>[
    // 10 Expense Categories (pure vector icon keys — ZERO emojis)
    CategoryModel(
      id: 'cat_food',
      nameVi: 'Ăn uống',
      nameEn: 'Food & Dining',
      iconKey: 'utensils',
      type: TxType.expense,
      colorIndex: 0,
    ),
    CategoryModel(
      id: 'cat_coffee',
      nameVi: 'Cà phê',
      nameEn: 'Coffee & Tea',
      iconKey: 'coffee',
      type: TxType.expense,
      colorIndex: 1,
    ),
    CategoryModel(
      id: 'cat_transport',
      nameVi: 'Di chuyển',
      nameEn: 'Transport',
      iconKey: 'car',
      type: TxType.expense,
      colorIndex: 2,
    ),
    CategoryModel(
      id: 'cat_shopping',
      nameVi: 'Mua sắm',
      nameEn: 'Shopping',
      iconKey: 'shopping_bag',
      type: TxType.expense,
      colorIndex: 3,
    ),
    CategoryModel(
      id: 'cat_housing',
      nameVi: 'Nhà ở',
      nameEn: 'Housing',
      iconKey: 'home',
      type: TxType.expense,
      colorIndex: 4,
    ),
    CategoryModel(
      id: 'cat_bills',
      nameVi: 'Điện nước & Mạng',
      nameEn: 'Utilities & Bills',
      iconKey: 'zap',
      type: TxType.expense,
      colorIndex: 5,
    ),
    CategoryModel(
      id: 'cat_subs',
      nameVi: 'Thuê bao & App',
      nameEn: 'Subscriptions',
      iconKey: 'repeat',
      type: TxType.expense,
      colorIndex: 0,
    ),
    CategoryModel(
      id: 'cat_health',
      nameVi: 'Sức khỏe',
      nameEn: 'Health',
      iconKey: 'heart_pulse',
      type: TxType.expense,
      colorIndex: 1,
    ),
    CategoryModel(
      id: 'cat_entertainment',
      nameVi: 'Giải trí',
      nameEn: 'Entertainment',
      iconKey: 'film',
      type: TxType.expense,
      colorIndex: 2,
    ),
    CategoryModel(
      id: 'cat_education',
      nameVi: 'Học tập',
      nameEn: 'Learning',
      iconKey: 'book_open',
      type: TxType.expense,
      colorIndex: 3,
    ),
    // 4 Income Categories
    CategoryModel(
      id: 'cat_salary',
      nameVi: 'Lương',
      nameEn: 'Salary',
      iconKey: 'briefcase',
      type: TxType.income,
      colorIndex: 5,
    ),
    CategoryModel(
      id: 'cat_freelance',
      nameVi: 'Thu nhập thêm',
      nameEn: 'Freelance',
      iconKey: 'laptop',
      type: TxType.income,
      colorIndex: 0,
    ),
    CategoryModel(
      id: 'cat_invest',
      nameVi: 'Đầu tư',
      nameEn: 'Investments',
      iconKey: 'trending_up',
      type: TxType.income,
      colorIndex: 2,
    ),
    CategoryModel(
      id: 'cat_gift',
      nameVi: 'Thưởng & Quà',
      nameEn: 'Bonus & Gift',
      iconKey: 'gift',
      type: TxType.income,
      colorIndex: 4,
    ),
  ];

  static List<WalletModel> defaultWallets(String currencyCode, {bool isVi = true}) =>
      <WalletModel>[
        WalletModel(
          id: 'wallet_main',
          name: isVi ? 'Ví Chính' : 'Main Wallet',
          currencyCode: currencyCode,
          initialBalanceMinor: 0,
          iconKey: 'wallet',
          isDefault: true,
        ),
        WalletModel(
          id: 'wallet_bank',
          name: isVi ? 'Ngân hàng' : 'Bank Account',
          currencyCode: currencyCode,
          initialBalanceMinor: 0,
          iconKey: 'landmark',
          isDefault: false,
        ),
      ];

  static List<FxRateModel> defaultFxRates(DateTime now) => <FxRateModel>[
        FxRateModel(pair: 'USD_VND', rateMicro: 25450000000, updatedAt: now),
        FxRateModel(pair: 'EUR_USD', rateMicro: 1085000, updatedAt: now),
        FxRateModel(pair: 'GBP_USD', rateMicro: 1270000, updatedAt: now),
        FxRateModel(pair: 'USD_JPY', rateMicro: 152500000, updatedAt: now),
        FxRateModel(pair: 'USD_SGD', rateMicro: 1340000, updatedAt: now),
      ];
}

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();
  static const String _dbName = 'ecosy_spend_v1.db';
  static const int _dbVersion = 1;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final fullPath = p.join(dbDir, _dbName);
    return openDatabase(
      fullPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE wallets (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        currency_code TEXT NOT NULL,
        initial_balance_minor INTEGER NOT NULL DEFAULT 0,
        icon_key TEXT NOT NULL DEFAULT 'wallet',
        is_default INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name_vi TEXT NOT NULL,
        name_en TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        tx_type TEXT NOT NULL,
        color_index INTEGER NOT NULL DEFAULT 0,
        monthly_limit_minor INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        tx_type TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        currency_code TEXT NOT NULL,
        wallet_id TEXT NOT NULL,
        target_wallet_id TEXT,
        category_id TEXT NOT NULL,
        occurred_at_ms INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE CASCADE,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE recurring_bills (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        currency_code TEXT NOT NULL,
        cycle TEXT NOT NULL,
        next_due_ms INTEGER NOT NULL,
        anchor_day INTEGER NOT NULL,
        category_id TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        is_free_trial INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        remind_t3 INTEGER NOT NULL DEFAULT 1,
        remind_t1 INTEGER NOT NULL DEFAULT 1,
        note TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE fx_rates_cache (
        pair TEXT PRIMARY KEY,
        rate_micro INTEGER NOT NULL,
        updated_at_ms INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_tx_occurred_at ON transactions(occurred_at_ms DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_category ON transactions(category_id)',
    );
    await db.execute(
      'CREATE INDEX idx_bills_due ON recurring_bills(next_due_ms ASC)',
    );

    await seedInitialData(db, currencyCode: 'VND', localeCode: 'vi');
  }

  Future<void> seedInitialData(
    Database db, {
    required String currencyCode,
    required String localeCode,
  }) async {
    final batch = db.batch();
    for (final w in SeedData.defaultWallets(currencyCode, isVi: localeCode == 'vi')) {
      batch.insert('wallets', w.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    for (final c in SeedData.defaultCategories) {
      batch.insert('categories', c.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    for (final fx in SeedData.defaultFxRates(DateTime.now())) {
      batch.insert('fx_rates_cache', fx.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }
}
