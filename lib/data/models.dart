/// Core immutable data models for Ecosy Spend SQLite offline-first storage.
library;

enum TxType {
  expense('expense'),
  income('income'),
  transfer('transfer');

  const TxType(this.dbValue);
  final String dbValue;

  static TxType fromDb(String value) {
    for (final t in TxType.values) {
      if (t.dbValue == value) return t;
    }
    return TxType.expense;
  }
}

class WalletModel {
  const WalletModel({
    required this.id,
    required this.name,
    required this.currencyCode,
    required this.initialBalanceMinor,
    required this.iconKey,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final String currencyCode;
  final int initialBalanceMinor;
  final String iconKey;
  final bool isDefault;

  WalletModel copyWith({
    String? id,
    String? name,
    String? currencyCode,
    int? initialBalanceMinor,
    String? iconKey,
    bool? isDefault,
  }) {
    return WalletModel(
      id: id ?? this.id,
      name: name ?? this.name,
      currencyCode: currencyCode ?? this.currencyCode,
      initialBalanceMinor: initialBalanceMinor ?? this.initialBalanceMinor,
      iconKey: iconKey ?? this.iconKey,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'name': name,
        'currency_code': currencyCode,
        'initial_balance_minor': initialBalanceMinor,
        'icon_key': iconKey,
        'is_default': isDefault ? 1 : 0,
      };

  factory WalletModel.fromMap(Map<String, Object?> map) => WalletModel(
        id: map['id'] as String,
        name: map['name'] as String,
        currencyCode: map['currency_code'] as String,
        initialBalanceMinor: map['initial_balance_minor'] as int,
        iconKey: (map['icon_key'] as String?) ?? 'wallet',
        isDefault: (map['is_default'] as int? ?? 0) == 1,
      );
}

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.nameVi,
    required this.nameEn,
    required this.iconKey,
    required this.type,
    required this.colorIndex,
    this.monthlyLimitMinor = 0,
  });

  final String id;
  final String nameVi;
  final String nameEn;
  final String iconKey;
  final TxType type;
  final int colorIndex;
  final int monthlyLimitMinor;

  String label(String locale) => locale == 'vi' ? nameVi : nameEn;

  CategoryModel copyWith({int? monthlyLimitMinor}) {
    return CategoryModel(
      id: id,
      nameVi: nameVi,
      nameEn: nameEn,
      iconKey: iconKey,
      type: type,
      colorIndex: colorIndex,
      monthlyLimitMinor: monthlyLimitMinor ?? this.monthlyLimitMinor,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'name_vi': nameVi,
        'name_en': nameEn,
        'icon_key': iconKey,
        'tx_type': type.dbValue,
        'color_index': colorIndex,
        'monthly_limit_minor': monthlyLimitMinor,
      };

  factory CategoryModel.fromMap(Map<String, Object?> map) => CategoryModel(
        id: map['id'] as String,
        nameVi: map['name_vi'] as String,
        nameEn: map['name_en'] as String,
        iconKey: map['icon_key'] as String,
        type: TxType.fromDb(map['tx_type'] as String),
        colorIndex: map['color_index'] as int,
        monthlyLimitMinor: (map['monthly_limit_minor'] as int?) ?? 0,
      );
}

class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.type,
    required this.amountMinor,
    required this.currencyCode,
    required this.walletId,
    this.targetWalletId,
    required this.categoryId,
    required this.occurredAt,
    this.note = '',
  });

  final String id;
  final TxType type;
  final int amountMinor;
  final String currencyCode;
  final String walletId;
  final String? targetWalletId;
  final String categoryId;
  final DateTime occurredAt;
  final String note;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'tx_type': type.dbValue,
        'amount_minor': amountMinor,
        'currency_code': currencyCode,
        'wallet_id': walletId,
        'target_wallet_id': targetWalletId,
        'category_id': categoryId,
        'occurred_at_ms': occurredAt.millisecondsSinceEpoch,
        'note': note,
      };

  factory TransactionModel.fromMap(Map<String, Object?> map) => TransactionModel(
        id: map['id'] as String,
        type: TxType.fromDb(map['tx_type'] as String),
        amountMinor: map['amount_minor'] as int,
        currencyCode: map['currency_code'] as String,
        walletId: map['wallet_id'] as String,
        targetWalletId: map['target_wallet_id'] as String?,
        categoryId: map['category_id'] as String,
        occurredAt: DateTime.fromMillisecondsSinceEpoch(map['occurred_at_ms'] as int),
        note: (map['note'] as String?) ?? '',
      );
}

class FxRateModel {
  const FxRateModel({
    required this.pair,
    required this.rateMicro,
    required this.updatedAt,
  });

  final String pair;
  final int rateMicro;
  final DateTime updatedAt;

  Map<String, Object?> toMap() => <String, Object?>{
        'pair': pair,
        'rate_micro': rateMicro,
        'updated_at_ms': updatedAt.millisecondsSinceEpoch,
      };

  factory FxRateModel.fromMap(Map<String, Object?> map) => FxRateModel(
        pair: map['pair'] as String,
        rateMicro: map['rate_micro'] as int,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at_ms'] as int),
      );
}

class AppSettingsModel {
  const AppSettingsModel({
    required this.onboardingCompleted,
    required this.localeCode,
    required this.currencyCode,
    required this.monthlyBudgetMinor,
    required this.themeModeName,
    required this.hapticsEnabled,
    required this.eveningReminderEnabled,
    required this.quietHoursEnabled,
    required this.isPro,
    required this.umpConsentStatus,
    this.rewardedExportUntilMs = 0,
    this.fxLastSyncedAtMs = 0,
  });

  final bool onboardingCompleted;
  final String localeCode;
  final String currencyCode;
  final int monthlyBudgetMinor;
  final String themeModeName; // system | light | dark
  final bool hapticsEnabled;
  final bool eveningReminderEnabled;
  final bool quietHoursEnabled;
  final bool isPro;
  final String umpConsentStatus; // unknown | obtained | notRequired
  final int rewardedExportUntilMs;
  final int fxLastSyncedAtMs;

  static const AppSettingsModel defaults = AppSettingsModel(
    onboardingCompleted: false,
    localeCode: 'vi',
    currencyCode: 'VND',
    monthlyBudgetMinor: 10000000,
    themeModeName: 'system',
    hapticsEnabled: true,
    eveningReminderEnabled: true,
    quietHoursEnabled: true,
    isPro: false,
    umpConsentStatus: 'obtained',
    rewardedExportUntilMs: 0,
    fxLastSyncedAtMs: 0,
  );

  AppSettingsModel copyWith({
    bool? onboardingCompleted,
    String? localeCode,
    String? currencyCode,
    int? monthlyBudgetMinor,
    String? themeModeName,
    bool? hapticsEnabled,
    bool? eveningReminderEnabled,
    bool? quietHoursEnabled,
    bool? isPro,
    String? umpConsentStatus,
    int? rewardedExportUntilMs,
    int? fxLastSyncedAtMs,
  }) {
    return AppSettingsModel(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      localeCode: localeCode ?? this.localeCode,
      currencyCode: currencyCode ?? this.currencyCode,
      monthlyBudgetMinor: monthlyBudgetMinor ?? this.monthlyBudgetMinor,
      themeModeName: themeModeName ?? this.themeModeName,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      eveningReminderEnabled: eveningReminderEnabled ?? this.eveningReminderEnabled,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      isPro: isPro ?? this.isPro,
      umpConsentStatus: umpConsentStatus ?? this.umpConsentStatus,
      rewardedExportUntilMs: rewardedExportUntilMs ?? this.rewardedExportUntilMs,
      fxLastSyncedAtMs: fxLastSyncedAtMs ?? this.fxLastSyncedAtMs,
    );
  }
}
