/// Offline-first Repository & reactive `SpendController` for Ecosy Spend.
///
/// Supports both production `SqliteSpendStore` (sqflite + SharedPreferences)
/// and deterministic `InMemorySpendStore` for fast unit/widget testing.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../core/bills.dart';
import '../core/i18n.dart';
import '../core/money.dart';
import '../services/billing_service.dart';
import '../services/export_service.dart';
import '../services/fx_sync_service.dart';
import '../services/monetization_service.dart';
import 'database_helper.dart';
import 'models.dart';

abstract class SpendDataStore {
  Future<AppSettingsModel> loadSettings();
  Future<void> saveSettings(AppSettingsModel settings);

  Future<List<WalletModel>> loadWallets();
  Future<void> upsertWallet(WalletModel wallet);

  Future<List<CategoryModel>> loadCategories();
  Future<void> updateCategoryLimit(String categoryId, int monthlyLimitMinor);

  Future<List<TransactionModel>> loadTransactions();
  Future<void> insertTransaction(TransactionModel tx);
  Future<void> deleteTransaction(String id);

  Future<List<RecurringBillModel>> loadBills();
  Future<void> upsertBill(RecurringBillModel bill);
  Future<void> deleteBill(String id);

  Future<List<FxRateModel>> loadFxRates();
  Future<void> saveFxRates(List<FxRateModel> rates);

  Future<void> wipeUserData({required String currencyCode, required String localeCode});
}

class SqliteSpendStore implements SpendDataStore {
  SqliteSpendStore({DatabaseHelper? helper}) : _helper = helper ?? DatabaseHelper.instance;

  final DatabaseHelper _helper;

  static const _kOnboarding = 'ecosy_onboarding_completed';
  static const _kLocale = 'ecosy_locale_code';
  static const _kCurrency = 'ecosy_currency_code';
  static const _kBudget = 'ecosy_monthly_budget_minor';
  static const _kTheme = 'ecosy_theme_mode';
  static const _kHaptics = 'ecosy_haptics_enabled';
  static const _kEvening = 'ecosy_evening_reminder';
  static const _kQuiet = 'ecosy_quiet_hours';
  static const _kPro = 'ecosy_is_pro';
  static const _kUmp = 'ecosy_ump_consent';
  static const _kRewardedUntil = 'ecosy_rewarded_export_until';
  static const _kFxLastSynced = 'ecosy_fx_last_synced_at_ms';

  @override
  Future<AppSettingsModel> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettingsModel(
      onboardingCompleted: prefs.getBool(_kOnboarding) ?? false,
      localeCode: prefs.getString(_kLocale) ?? 'vi',
      currencyCode: prefs.getString(_kCurrency) ?? 'VND',
      monthlyBudgetMinor: prefs.getInt(_kBudget) ?? 10000000,
      themeModeName: prefs.getString(_kTheme) ?? 'system',
      hapticsEnabled: prefs.getBool(_kHaptics) ?? true,
      eveningReminderEnabled: prefs.getBool(_kEvening) ?? true,
      quietHoursEnabled: prefs.getBool(_kQuiet) ?? true,
      isPro: prefs.getBool(_kPro) ?? false,
      umpConsentStatus: prefs.getString(_kUmp) ?? 'obtained',
      rewardedExportUntilMs: prefs.getInt(_kRewardedUntil) ?? 0,
      fxLastSyncedAtMs: prefs.getInt(_kFxLastSynced) ?? 0,
    );
  }

  @override
  Future<void> saveSettings(AppSettingsModel settings) async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait(<Future<bool>>[
      prefs.setBool(_kOnboarding, settings.onboardingCompleted),
      prefs.setString(_kLocale, settings.localeCode),
      prefs.setString(_kCurrency, settings.currencyCode),
      prefs.setInt(_kBudget, settings.monthlyBudgetMinor),
      prefs.setString(_kTheme, settings.themeModeName),
      prefs.setBool(_kHaptics, settings.hapticsEnabled),
      prefs.setBool(_kEvening, settings.eveningReminderEnabled),
      prefs.setBool(_kQuiet, settings.quietHoursEnabled),
      prefs.setBool(_kPro, settings.isPro),
      prefs.setString(_kUmp, settings.umpConsentStatus),
      prefs.setInt(_kRewardedUntil, settings.rewardedExportUntilMs),
      prefs.setInt(_kFxLastSynced, settings.fxLastSyncedAtMs),
    ]);
  }

  @override
  Future<List<WalletModel>> loadWallets() async {
    final db = await _helper.database;
    final rows = await db.query('wallets', orderBy: 'is_default DESC, name ASC');
    return rows.map(WalletModel.fromMap).toList();
  }

  @override
  Future<void> upsertWallet(WalletModel wallet) async {
    final db = await _helper.database;
    await db.insert('wallets', wallet.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<CategoryModel>> loadCategories() async {
    final db = await _helper.database;
    final rows = await db.query('categories');
    return rows.map(CategoryModel.fromMap).toList();
  }

  @override
  Future<void> updateCategoryLimit(String categoryId, int monthlyLimitMinor) async {
    final db = await _helper.database;
    await db.update(
      'categories',
      <String, Object?>{'monthly_limit_minor': monthlyLimitMinor},
      where: 'id = ?',
      whereArgs: <Object?>[categoryId],
    );
  }

  @override
  Future<List<TransactionModel>> loadTransactions() async {
    final db = await _helper.database;
    final rows = await db.query('transactions', orderBy: 'occurred_at_ms DESC');
    return rows.map(TransactionModel.fromMap).toList();
  }

  @override
  Future<void> insertTransaction(TransactionModel tx) async {
    final db = await _helper.database;
    await db.insert('transactions', tx.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final db = await _helper.database;
    await db.delete('transactions', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  @override
  Future<List<RecurringBillModel>> loadBills() async {
    final db = await _helper.database;
    final rows = await db.query('recurring_bills', orderBy: 'next_due_ms ASC');
    return rows.map(RecurringBillModel.fromMap).toList();
  }

  @override
  Future<void> upsertBill(RecurringBillModel bill) async {
    final db = await _helper.database;
    await db.insert('recurring_bills', bill.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteBill(String id) async {
    final db = await _helper.database;
    await db.delete('recurring_bills', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  @override
  Future<List<FxRateModel>> loadFxRates() async {
    final db = await _helper.database;
    final rows = await db.query('fx_rates_cache', orderBy: 'pair ASC');
    return rows.map(FxRateModel.fromMap).toList();
  }

  @override
  Future<void> saveFxRates(List<FxRateModel> rates) async {
    if (rates.isEmpty) return;
    final db = await _helper.database;
    await db.transaction((txn) async {
      await txn.delete('fx_rates_cache');
      final batch = txn.batch();
      for (final fx in rates) {
        batch.insert(
          'fx_rates_cache',
          fx.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> wipeUserData({
    required String currencyCode,
    required String localeCode,
  }) async {
    final db = await _helper.database;
    await db.delete('transactions');
    await db.delete('recurring_bills');
    await db.update('categories', <String, Object?>{'monthly_limit_minor': 0});
  }
}

class InMemorySpendStore implements SpendDataStore {
  InMemorySpendStore({
    AppSettingsModel? initialSettings,
    List<TransactionModel>? initialTransactions,
    List<RecurringBillModel>? initialBills,
  })  : _settings = initialSettings ?? AppSettingsModel.defaults,
        _wallets = SeedData.defaultWallets(
          (initialSettings ?? AppSettingsModel.defaults).currencyCode,
          isVi: (initialSettings ?? AppSettingsModel.defaults).localeCode == 'vi',
        ),
        _categories = List<CategoryModel>.from(SeedData.defaultCategories),
        _transactions = List<TransactionModel>.from(initialTransactions ?? const <TransactionModel>[]),
        _bills = List<RecurringBillModel>.from(initialBills ?? const <RecurringBillModel>[]),
        _fxRates = SeedData.defaultFxRates(DateTime.now());

  AppSettingsModel _settings;
  final List<WalletModel> _wallets;
  final List<CategoryModel> _categories;
  final List<TransactionModel> _transactions;
  final List<RecurringBillModel> _bills;
  final List<FxRateModel> _fxRates;

  @override
  Future<AppSettingsModel> loadSettings() async => _settings;

  @override
  Future<void> saveSettings(AppSettingsModel settings) async {
    _settings = settings;
  }

  @override
  Future<List<WalletModel>> loadWallets() async => List<WalletModel>.from(_wallets);

  @override
  Future<void> upsertWallet(WalletModel wallet) async {
    final idx = _wallets.indexWhere((w) => w.id == wallet.id);
    if (idx >= 0) {
      _wallets[idx] = wallet;
    } else {
      _wallets.add(wallet);
    }
  }

  @override
  Future<List<CategoryModel>> loadCategories() async => List<CategoryModel>.from(_categories);

  @override
  Future<void> updateCategoryLimit(String categoryId, int monthlyLimitMinor) async {
    final idx = _categories.indexWhere((c) => c.id == categoryId);
    if (idx >= 0) {
      _categories[idx] = _categories[idx].copyWith(monthlyLimitMinor: monthlyLimitMinor);
    }
  }

  @override
  Future<List<TransactionModel>> loadTransactions() async {
    final copy = List<TransactionModel>.from(_transactions);
    copy.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return copy;
  }

  @override
  Future<void> insertTransaction(TransactionModel tx) async {
    _transactions.removeWhere((t) => t.id == tx.id);
    _transactions.add(tx);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    _transactions.removeWhere((t) => t.id == id);
  }

  @override
  Future<List<RecurringBillModel>> loadBills() async {
    final copy = List<RecurringBillModel>.from(_bills);
    copy.sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    return copy;
  }

  @override
  Future<void> upsertBill(RecurringBillModel bill) async {
    final idx = _bills.indexWhere((b) => b.id == bill.id);
    if (idx >= 0) {
      _bills[idx] = bill;
    } else {
      _bills.add(bill);
    }
  }

  @override
  Future<void> deleteBill(String id) async {
    _bills.removeWhere((b) => b.id == id);
  }

  @override
  Future<List<FxRateModel>> loadFxRates() async => List<FxRateModel>.from(_fxRates);

  @override
  Future<void> saveFxRates(List<FxRateModel> rates) async {
    if (rates.isEmpty) return;
    _fxRates
      ..clear()
      ..addAll(rates);
  }

  @override
  Future<void> wipeUserData({
    required String currencyCode,
    required String localeCode,
  }) async {
    _transactions.clear();
    _bills.clear();
    for (var i = 0; i < _categories.length; i++) {
      _categories[i] = _categories[i].copyWith(monthlyLimitMinor: 0);
    }
  }
}

class SpendController extends ChangeNotifier {
  SpendController({
    required this.store,
    this.clockNow,
    FxSyncService? fxSyncService,
    BillingService? billingService,
    BillingGateway? billingGateway,
  })  : _fxSyncService = fxSyncService ?? const FxSyncService(),
        _ownsBillingService = billingService == null {
    final current = now;
    _selectedMonth = DateTime(current.year, current.month, 1);
    this.billingService = billingService ??
        BillingService(
          gateway: billingGateway,
          onProUnlocked: unlockPro,
          isProGetter: () => _settings.isPro,
        );
  }

  final SpendDataStore store;
  final DateTime? clockNow;
  final FxSyncService _fxSyncService;
  final bool _ownsBillingService;
  late final BillingService billingService;

  DateTime get now => clockNow ?? DateTime.now();

  bool _isLoading = true;
  String? _errorMessage;
  bool _isSyncingFx = false;
  String? _fxSyncError;
  String? _fxSyncSource;
  bool _fxSyncDegraded = false;
  AppSettingsModel _settings = AppSettingsModel.defaults;
  List<WalletModel> _wallets = const <WalletModel>[];
  List<CategoryModel> _categories = const <CategoryModel>[];
  List<TransactionModel> _transactions = const <TransactionModel>[];
  List<RecurringBillModel> _bills = const <RecurringBillModel>[];
  List<FxRateModel> _fxRates = const <FxRateModel>[];

  late DateTime _selectedMonth;
  String? _selectedWalletId; // null = All wallets
  int _activeTabIndex = 0;
  int _idCounter = 0;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isSyncingFx => _isSyncingFx;
  String? get fxSyncError => _fxSyncError;
  String? get fxSyncSource => _fxSyncSource;
  bool get fxSyncDegraded => _fxSyncDegraded;
  DateTime? get fxLastSyncedAt => _settings.fxLastSyncedAtMs > 0
      ? DateTime.fromMillisecondsSinceEpoch(_settings.fxLastSyncedAtMs)
      : null;

  int? get usdToVndRateMicro {
    for (final fx in _fxRates) {
      if (fx.pair == 'USD_VND' && fx.rateMicro > 0) {
        return fx.rateMicro;
      }
    }
    return null;
  }

  int? get usdToVndWhole {
    final micro = usdToVndRateMicro;
    if (micro == null) return null;
    return (micro + 500000) ~/ 1000000;
  }

  String get usdToVndFormatted {
    final whole = usdToVndWhole ?? 25450;
    return MoneyFormatter.format(whole, 'VND');
  }
  AppSettingsModel get settings => _settings;
  AppLocale get locale => AppLocale.fromCode(_settings.localeCode);
  AppStrings get strings => AppStrings(locale);
  String get currencyCode => _settings.currencyCode;
  List<WalletModel> get wallets => _wallets;
  List<CategoryModel> get categories => _categories;
  List<TransactionModel> get transactions => _transactions;
  List<RecurringBillModel> get bills => _bills;
  List<FxRateModel> get fxRates => _fxRates;
  DateTime get selectedMonth => _selectedMonth;
  String? get selectedWalletId => _selectedWalletId;
  int get activeTabIndex => _activeTabIndex;

  ThemeMode get themeMode {
    switch (_settings.themeModeName) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Map<String, CategoryModel> get categoriesById => <String, CategoryModel>{
        for (final c in _categories) c.id: c,
      };

  Map<String, WalletModel> get walletsById => <String, WalletModel>{
        for (final w in _wallets) w.id: w,
      };

  List<CategoryModel> categoriesForType(TxType type) =>
      _categories.where((c) => c.type == type).toList(growable: false);

  String get defaultWalletId =>
      _wallets.isNotEmpty ? _wallets.first.id : 'wallet_main';

  bool canShowAdOn(EcosyScreenSlot slot) => MonetizationService.canShowAd(
        slot: slot,
        isPro: _settings.isPro,
        totalLoggedTransactions: _transactions.length,
      );

  bool get isCsvExportUnlocked => MonetizationService.isCsvExportUnlocked(
        isPro: _settings.isPro,
        rewardedExportUntilMs: _settings.rewardedExportUntilMs,
        now: now,
      );

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final loadedSettings = await store.loadSettings();
      final loadedWallets = await store.loadWallets();
      final loadedCategories = await store.loadCategories();
      final loadedTx = await store.loadTransactions();
      final loadedBills = await store.loadBills();
      final loadedFx = await store.loadFxRates();

      _settings = loadedSettings;
      _wallets = loadedWallets.isEmpty
          ? SeedData.defaultWallets(
              loadedSettings.currencyCode,
              isVi: loadedSettings.localeCode == 'vi',
            )
          : loadedWallets;
      _categories =
          loadedCategories.isEmpty ? SeedData.defaultCategories : loadedCategories;
      _transactions = loadedTx;
      _bills = loadedBills;
      _fxRates = loadedFx;
      _isLoading = false;
      notifyListeners();
      // Attach Google Play / StoreKit purchaseStream listener early without
      // blocking offline-first startup rendering.
      unawaited(billingService.initialize().catchError((Object _) {}));
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  void setActiveTab(int index) {
    if (_activeTabIndex == index) return;
    _activeTabIndex = index;
    notifyListeners();
  }

  void shiftMonth(int deltaMonths) {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + deltaMonths, 1);
    notifyListeners();
  }

  void setSelectedWallet(String? walletId) {
    _selectedWalletId = walletId;
    notifyListeners();
  }

  /// Transactions filtered by selected month and optional wallet.
  List<TransactionModel> get monthTransactions {
    return _transactions.where((tx) {
      final sameMonth =
          tx.occurredAt.year == _selectedMonth.year && tx.occurredAt.month == _selectedMonth.month;
      if (!sameMonth) return false;
      if (_selectedWalletId != null && tx.walletId != _selectedWalletId) return false;
      return true;
    }).toList(growable: false);
  }

  int get monthExpenseMinor => monthTransactions
      .where((t) => t.type == TxType.expense)
      .fold<int>(0, (sum, t) => sum + t.amountMinor);

  int get monthIncomeMinor => monthTransactions
      .where((t) => t.type == TxType.income)
      .fold<int>(0, (sum, t) => sum + t.amountMinor);

  int get monthNetMinor => monthIncomeMinor - monthExpenseMinor;

  int get monthRemainingBudgetMinor => _settings.monthlyBudgetMinor - monthExpenseMinor;

  int get daysRemainingInSelectedMonth {
    final totalDays = BillEngine.daysInMonth(_selectedMonth.year, _selectedMonth.month);
    if (_selectedMonth.year == now.year && _selectedMonth.month == now.month) {
      return (totalDays - now.day + 1).clamp(1, totalDays);
    }
    return totalDays;
  }

  int get dailySafeSpendMinor =>
      MoneyMath.dailySafeMinor(monthRemainingBudgetMinor, daysRemainingInSelectedMonth);

  int get budgetUsedBps =>
      MoneyMath.percentageBps(monthExpenseMinor, _settings.monthlyBudgetMinor);

  RecurringBillModel? get urgentUpcomingBill =>
      BillEngine.mostUrgentWithin(_bills, now, horizonDays: 5);

  List<RecurringBillModel> get prioritizedActiveBills =>
      BillEngine.sortByPriority(_bills, now);

  int get monthlyFixedBurnMinor => BillEngine.totalMonthlyBurnMinor(_bills);
  int get annualFixedBurnMinor => BillEngine.totalAnnualBurnMinor(_bills);

  Future<void> completeOnboarding({
    required String localeCode,
    required String currencyCode,
    required int monthlyBudgetMinor,
    required List<BillCatalogItem> selectedCatalogBills,
  }) async {
    _settings = _settings.copyWith(
      onboardingCompleted: true,
      localeCode: localeCode,
      currencyCode: currencyCode,
      monthlyBudgetMinor: monthlyBudgetMinor,
    );
    await store.saveSettings(_settings);

    // Align default wallets currency on initial setup.
    final updatedWallets = <WalletModel>[];
    for (final w in _wallets) {
      final nextName = w.id == 'wallet_main'
          ? (localeCode == 'vi' ? 'Ví Chính' : 'Main Wallet')
          : (w.id == 'wallet_bank'
              ? (localeCode == 'vi' ? 'Ngân hàng' : 'Bank Account')
              : w.name);
      final updated = w.copyWith(currencyCode: currencyCode, name: nextName);
      await store.upsertWallet(updated);
      updatedWallets.add(updated);
    }
    _wallets = updatedWallets;

    // Seed chosen recurring bills from onboarding.
    final baseDay = DateTime(now.year, now.month, now.day);
    var offset = 2;
    for (final item in selectedCatalogBills) {
      final due = baseDay.add(Duration(days: offset));
      offset += 3;
      final bill = RecurringBillModel(
        id: _nextId('bill'),
        name: item.label(localeCode),
        amountMinor: item.defaultAmountMinor(currencyCode),
        currencyCode: currencyCode,
        cycle: item.cycle,
        nextDueDate: due,
        anchorDay: due.day,
        categoryId: item.categoryId,
        iconKey: item.iconKey,
        isFreeTrial: item.commonFreeTrial,
      );
      await store.upsertBill(bill);
    }
    _bills = await store.loadBills();
    notifyListeners();
  }

  Future<void> addTransaction({
    required TxType type,
    required int amountMinor,
    required String categoryId,
    required String walletId,
    String? targetWalletId,
    required DateTime occurredAt,
    String note = '',
  }) async {
    final tx = TransactionModel(
      id: _nextId('tx'),
      type: type,
      amountMinor: amountMinor,
      currencyCode: currencyCode,
      walletId: walletId,
      targetWalletId: targetWalletId,
      categoryId: categoryId,
      occurredAt: occurredAt,
      note: note.trim(),
    );
    await store.insertTransaction(tx);
    _transactions = await store.loadTransactions();
    notifyListeners();
  }

  Future<void> restoreTransaction(TransactionModel tx) async {
    await store.insertTransaction(tx);
    _transactions = await store.loadTransactions();
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    await store.deleteTransaction(id);
    _transactions = await store.loadTransactions();
    notifyListeners();
  }

  Future<void> addBill({
    required String name,
    required int amountMinor,
    required BillCycle cycle,
    required DateTime nextDueDate,
    required String categoryId,
    required String iconKey,
    required bool isFreeTrial,
  }) async {
    final bill = RecurringBillModel(
      id: _nextId('bill'),
      name: name.trim(),
      amountMinor: amountMinor,
      currencyCode: currencyCode,
      cycle: cycle,
      nextDueDate: DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day),
      anchorDay: nextDueDate.day,
      categoryId: categoryId,
      iconKey: iconKey,
      isFreeTrial: isFreeTrial,
    );
    await store.upsertBill(bill);
    _bills = await store.loadBills();
    notifyListeners();
  }

  /// Logs a real expense transaction and advances the bill's next due date.
  Future<void> markBillPaid(RecurringBillModel bill) async {
    await addTransaction(
      type: TxType.expense,
      amountMinor: bill.amountMinor,
      categoryId: bill.categoryId,
      walletId: defaultWalletId,
      occurredAt: now,
      note: bill.name,
    );
    final nextDue = BillEngine.advanceDueDate(
      bill.nextDueDate,
      bill.cycle,
      anchorDay: bill.anchorDay,
    );
    final updated = bill.copyWith(nextDueDate: nextDue, isFreeTrial: false);
    await store.upsertBill(updated);
    _bills = await store.loadBills();
    notifyListeners();
  }

  Future<void> markTrialCancelled(RecurringBillModel bill) async {
    await store.deleteBill(bill.id);
    _bills = await store.loadBills();
    notifyListeners();
  }

  Future<void> toggleBillReminders(RecurringBillModel bill, bool enabled) async {
    final updated = bill.copyWith(remindT3: enabled, remindT1: enabled);
    await store.upsertBill(updated);
    _bills = await store.loadBills();
    notifyListeners();
  }

  Future<void> updateCategoryLimit(String categoryId, int monthlyLimitMinor) async {
    await store.updateCategoryLimit(categoryId, monthlyLimitMinor);
    _categories = await store.loadCategories();
    notifyListeners();
  }

  Future<void> updateSettings(AppSettingsModel next) async {
    _settings = next;
    await store.saveSettings(_settings);
    notifyListeners();
  }

  Future<void> setLocaleCode(String code) async {
    await updateSettings(_settings.copyWith(localeCode: code));
  }

  Future<void> setCurrencyCode(String code) async {
    final spec = SupportedCurrencies.of(code);
    await updateSettings(
      _settings.copyWith(
        currencyCode: spec.code,
        monthlyBudgetMinor: spec.defaultMonthlyBudgetMinor,
      ),
    );
  }

  Future<void> setThemeModeName(String modeName) async {
    await updateSettings(_settings.copyWith(themeModeName: modeName));
  }

  /// Syncs live integer-micro FX rates from `https://api.ecosy.pro/v1/spend/fx`
  /// into SQLite `fx_rates_cache` and updates `fxLastSyncedAt`.
  /// Never throws; preserves cached offline rates on network failure.
  Future<FxSyncResult> syncLiveFx() async {
    if (_isSyncingFx) {
      return const FxSyncResult.failure('FX sync already in progress');
    }
    _isSyncingFx = true;
    _fxSyncError = null;
    notifyListeners();

    try {
      final payload = await _fxSyncService.fetchLiveRates();
      final syncedAt = now;
      final models = payload.toFxRateModels(syncedAt);
      if (models.isEmpty) {
        throw const FormatException('No FX pairs parsed from server');
      }

      await store.saveFxRates(models);
      _fxRates = await store.loadFxRates();
      _settings = _settings.copyWith(
        fxLastSyncedAtMs: syncedAt.millisecondsSinceEpoch,
      );
      await store.saveSettings(_settings);

      _fxSyncSource = payload.source;
      _fxSyncDegraded = payload.degraded;
      _fxSyncError = null;
      _isSyncingFx = false;
      notifyListeners();

      return FxSyncResult.success(
        pairCount: _fxRates.length,
        syncedAt: syncedAt,
        source: payload.source,
        degraded: payload.degraded,
        usdVndMicro: usdToVndRateMicro,
      );
    } catch (e) {
      _fxSyncError = e.toString();
      _isSyncingFx = false;
      notifyListeners();
      return FxSyncResult.failure(e.toString());
    }
  }

  /// Grants Pro entitlement. MUST only be called by [BillingService] upon a
  /// verified Store `purchased` or `restored` event (never directly from UI).
  Future<void> unlockPro() async {
    await updateSettings(_settings.copyWith(isPro: true));
  }

  @override
  void dispose() {
    if (_ownsBillingService) {
      billingService.dispose();
    }
    super.dispose();
  }

  Future<void> grantRewardedExport24h() async {
    final untilMs = MonetizationService.grantRewarded24hUnlock(now: now);
    await updateSettings(_settings.copyWith(rewardedExportUntilMs: untilMs));
  }

  Future<void> wipeAllData() async {
    await store.wipeUserData(
      currencyCode: _settings.currencyCode,
      localeCode: _settings.localeCode,
    );
    _transactions = await store.loadTransactions();
    _bills = await store.loadBills();
    _categories = await store.loadCategories();
    notifyListeners();
  }

  String exportCsvString() => ExportService.generateTransactionsCsv(
        transactions: _transactions,
        categoriesById: categoriesById,
        walletsById: walletsById,
        localeCode: _settings.localeCode,
      );

  String exportBackupJsonString() => ExportService.generateBackupJson(
        settings: _settings,
        wallets: _wallets,
        categories: _categories,
        transactions: _transactions,
        bills: _bills,
      );

  /// 6-month trailing expense totals (oldest to newest ending at selectedMonth).
  List<MonthlySpendBucket> sixMonthTrendBuckets() {
    final buckets = <MonthlySpendBucket>[];
    for (var offset = 5; offset >= 0; offset--) {
      final m = DateTime(_selectedMonth.year, _selectedMonth.month - offset, 1);
      final total = _transactions
          .where((t) =>
              t.type == TxType.expense &&
              t.occurredAt.year == m.year &&
              t.occurredAt.month == m.month)
          .fold<int>(0, (sum, t) => sum + t.amountMinor);
      buckets.add(MonthlySpendBucket(year: m.year, month: m.month, expenseMinor: total));
    }
    return buckets;
  }

  /// Category totals for a given period (`week`, `month`, `year`).
  Map<String, int> expenseByCategoryForPeriod(String period) {
    final ref = now;
    final map = <String, int>{};
    for (final tx in _transactions) {
      if (tx.type != TxType.expense) continue;
      bool matches;
      if (period == 'week') {
        matches = ref.difference(tx.occurredAt).inDays <= 7 &&
            !tx.occurredAt.isAfter(ref.add(const Duration(days: 1)));
      } else if (period == 'year') {
        matches = tx.occurredAt.year == _selectedMonth.year;
      } else {
        matches = tx.occurredAt.year == _selectedMonth.year &&
            tx.occurredAt.month == _selectedMonth.month;
      }
      if (!matches) continue;
      map[tx.categoryId] = (map[tx.categoryId] ?? 0) + tx.amountMinor;
    }
    return map;
  }

  String _nextId(String prefix) {
    _idCounter += 1;
    return '${prefix}_${now.millisecondsSinceEpoch}_$_idCounter';
  }
}

class MonthlySpendBucket {
  const MonthlySpendBucket({
    required this.year,
    required this.month,
    required this.expenseMinor,
  });

  final int year;
  final int month;
  final int expenseMinor;
}
