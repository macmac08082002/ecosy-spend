/// Recurring Bills & Free-Trial Radar domain engine.
///
/// Handles exact calendar month/leap-year recurrence, monthly/annual burn
/// projection in integer minor units, T-3 / T-1 countdown logic, priority
/// sorting (Free Trials Ending Soon first), and the curated 20-service
/// Vietnam & International catalog (0 emojis — pure vector icon keys).
library;

enum BillCycle {
  monthly('monthly'),
  yearly('yearly'),
  weekly('weekly');

  const BillCycle(this.dbValue);
  final String dbValue;

  static BillCycle fromDb(String value) {
    for (final c in BillCycle.values) {
      if (c.dbValue == value) return c;
    }
    return BillCycle.monthly;
  }
}

enum BillAlertLevel {
  urgentT1, // <= 1 day left or overdue
  warningT3, // 2..3 days left
  upcoming7d, // 4..7 days left
  normal, // > 7 days left
}

class RecurringBillModel {
  const RecurringBillModel({
    required this.id,
    required this.name,
    required this.amountMinor,
    required this.currencyCode,
    required this.cycle,
    required this.nextDueDate,
    required this.anchorDay,
    required this.categoryId,
    required this.iconKey,
    this.isFreeTrial = false,
    this.isActive = true,
    this.remindT3 = true,
    this.remindT1 = true,
    this.note = '',
  });

  final String id;
  final String name;
  final int amountMinor;
  final String currencyCode;
  final BillCycle cycle;
  final DateTime nextDueDate;
  final int anchorDay;
  final String categoryId;
  final String iconKey;
  final bool isFreeTrial;
  final bool isActive;
  final bool remindT3;
  final bool remindT1;
  final String note;

  RecurringBillModel copyWith({
    String? id,
    String? name,
    int? amountMinor,
    String? currencyCode,
    BillCycle? cycle,
    DateTime? nextDueDate,
    int? anchorDay,
    String? categoryId,
    String? iconKey,
    bool? isFreeTrial,
    bool? isActive,
    bool? remindT3,
    bool? remindT1,
    String? note,
  }) {
    return RecurringBillModel(
      id: id ?? this.id,
      name: name ?? this.name,
      amountMinor: amountMinor ?? this.amountMinor,
      currencyCode: currencyCode ?? this.currencyCode,
      cycle: cycle ?? this.cycle,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      anchorDay: anchorDay ?? this.anchorDay,
      categoryId: categoryId ?? this.categoryId,
      iconKey: iconKey ?? this.iconKey,
      isFreeTrial: isFreeTrial ?? this.isFreeTrial,
      isActive: isActive ?? this.isActive,
      remindT3: remindT3 ?? this.remindT3,
      remindT1: remindT1 ?? this.remindT1,
      note: note ?? this.note,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'name': name,
        'amount_minor': amountMinor,
        'currency_code': currencyCode,
        'cycle': cycle.dbValue,
        'next_due_ms': nextDueDate.millisecondsSinceEpoch,
        'anchor_day': anchorDay,
        'category_id': categoryId,
        'icon_key': iconKey,
        'is_free_trial': isFreeTrial ? 1 : 0,
        'is_active': isActive ? 1 : 0,
        'remind_t3': remindT3 ? 1 : 0,
        'remind_t1': remindT1 ? 1 : 0,
        'note': note,
      };

  factory RecurringBillModel.fromMap(Map<String, Object?> map) {
    final due = DateTime.fromMillisecondsSinceEpoch(map['next_due_ms'] as int);
    return RecurringBillModel(
      id: map['id'] as String,
      name: map['name'] as String,
      amountMinor: map['amount_minor'] as int,
      currencyCode: map['currency_code'] as String,
      cycle: BillCycle.fromDb(map['cycle'] as String),
      nextDueDate: DateTime(due.year, due.month, due.day),
      anchorDay: (map['anchor_day'] as int?) ?? due.day,
      categoryId: (map['category_id'] as String?) ?? 'cat_subs',
      iconKey: (map['icon_key'] as String?) ?? 'repeat',
      isFreeTrial: (map['is_free_trial'] as int? ?? 0) == 1,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      remindT3: (map['remind_t3'] as int? ?? 1) == 1,
      remindT1: (map['remind_t1'] as int? ?? 1) == 1,
      note: (map['note'] as String?) ?? '',
    );
  }
}

class BillCatalogItem {
  const BillCatalogItem({
    required this.id,
    required this.nameVi,
    required this.nameEn,
    required this.iconKey,
    required this.categoryId,
    required this.defaultVndMinor,
    required this.defaultUsdMinor,
    required this.cycle,
    this.commonFreeTrial = false,
    this.featuredOnboarding = false,
  });

  final String id;
  final String nameVi;
  final String nameEn;
  final String iconKey;
  final String categoryId;
  final int defaultVndMinor;
  final int defaultUsdMinor;
  final BillCycle cycle;
  final bool commonFreeTrial;
  final bool featuredOnboarding;

  String label(String locale) => locale == 'vi' ? nameVi : nameEn;

  int defaultAmountMinor(String currencyCode) {
    switch (currencyCode.toUpperCase()) {
      case 'VND':
        return defaultVndMinor;
      case 'JPY':
        return (defaultUsdMinor * 150) ~/ 100;
      case 'KRW':
        return (defaultUsdMinor * 1350) ~/ 100;
      default:
        return defaultUsdMinor;
    }
  }
}

class BillCatalog {
  BillCatalog._();

  /// 20 curated popular Vietnam & International recurring bills/subscriptions.
  static const List<BillCatalogItem> items = <BillCatalogItem>[
    BillCatalogItem(
      id: 'netflix',
      nameVi: 'Netflix',
      nameEn: 'Netflix',
      iconKey: 'film',
      categoryId: 'cat_subs',
      defaultVndMinor: 260000,
      defaultUsdMinor: 1549,
      cycle: BillCycle.monthly,
      featuredOnboarding: true,
    ),
    BillCatalogItem(
      id: 'icloud',
      nameVi: 'iCloud+',
      nameEn: 'iCloud+',
      iconKey: 'cloud',
      categoryId: 'cat_subs',
      defaultVndMinor: 79000,
      defaultUsdMinor: 299,
      cycle: BillCycle.monthly,
      featuredOnboarding: true,
    ),
    BillCatalogItem(
      id: 'spotify',
      nameVi: 'Spotify Premium',
      nameEn: 'Spotify Premium',
      iconKey: 'music',
      categoryId: 'cat_subs',
      defaultVndMinor: 59000,
      defaultUsdMinor: 1199,
      cycle: BillCycle.monthly,
      commonFreeTrial: true,
      featuredOnboarding: true,
    ),
    BillCatalogItem(
      id: 'chatgpt',
      nameVi: 'ChatGPT Plus',
      nameEn: 'ChatGPT Plus',
      iconKey: 'sparkles',
      categoryId: 'cat_subs',
      defaultVndMinor: 520000,
      defaultUsdMinor: 2000,
      cycle: BillCycle.monthly,
      featuredOnboarding: true,
    ),
    BillCatalogItem(
      id: 'claude',
      nameVi: 'Claude Pro',
      nameEn: 'Claude Pro',
      iconKey: 'cpu',
      categoryId: 'cat_subs',
      defaultVndMinor: 520000,
      defaultUsdMinor: 2000,
      cycle: BillCycle.monthly,
    ),
    BillCatalogItem(
      id: 'youtube',
      nameVi: 'YouTube Premium',
      nameEn: 'YouTube Premium',
      iconKey: 'play_circle',
      categoryId: 'cat_subs',
      defaultVndMinor: 79000,
      defaultUsdMinor: 1399,
      cycle: BillCycle.monthly,
      commonFreeTrial: true,
      featuredOnboarding: true,
    ),
    BillCatalogItem(
      id: 'internet_fpt',
      nameVi: 'Internet FPT',
      nameEn: 'FPT Fiber Internet',
      iconKey: 'wifi',
      categoryId: 'cat_bills',
      defaultVndMinor: 230000,
      defaultUsdMinor: 5000,
      cycle: BillCycle.monthly,
      featuredOnboarding: true,
    ),
    BillCatalogItem(
      id: 'internet_viettel',
      nameVi: 'Internet Viettel',
      nameEn: 'Viettel Fiber Internet',
      iconKey: 'wifi',
      categoryId: 'cat_bills',
      defaultVndMinor: 220000,
      defaultUsdMinor: 5000,
      cycle: BillCycle.monthly,
    ),
    BillCatalogItem(
      id: 'evn_electric',
      nameVi: 'Tiền điện EVN',
      nameEn: 'Electricity (EVN)',
      iconKey: 'zap',
      categoryId: 'cat_bills',
      defaultVndMinor: 650000,
      defaultUsdMinor: 9000,
      cycle: BillCycle.monthly,
      featuredOnboarding: true,
    ),
    BillCatalogItem(
      id: 'rent',
      nameVi: 'Tiền nhà',
      nameEn: 'Monthly Rent',
      iconKey: 'home',
      categoryId: 'cat_housing',
      defaultVndMinor: 5500000,
      defaultUsdMinor: 120000,
      cycle: BillCycle.monthly,
      featuredOnboarding: true,
    ),
    BillCatalogItem(
      id: 'water',
      nameVi: 'Tiền nước',
      nameEn: 'Water Utility',
      iconKey: 'droplets',
      categoryId: 'cat_bills',
      defaultVndMinor: 120000,
      defaultUsdMinor: 3500,
      cycle: BillCycle.monthly,
    ),
    BillCatalogItem(
      id: 'mobile_4g',
      nameVi: 'Gói 4G/5G Di động',
      nameEn: 'Mobile 4G/5G Plan',
      iconKey: 'smartphone',
      categoryId: 'cat_bills',
      defaultVndMinor: 120000,
      defaultUsdMinor: 3500,
      cycle: BillCycle.monthly,
    ),
    BillCatalogItem(
      id: 'apple_one',
      nameVi: 'Apple One',
      nameEn: 'Apple One',
      iconKey: 'layers',
      categoryId: 'cat_subs',
      defaultVndMinor: 239000,
      defaultUsdMinor: 1995,
      cycle: BillCycle.monthly,
      commonFreeTrial: true,
    ),
    BillCatalogItem(
      id: 'google_one',
      nameVi: 'Google One',
      nameEn: 'Google One',
      iconKey: 'hard_drive',
      categoryId: 'cat_subs',
      defaultVndMinor: 45000,
      defaultUsdMinor: 199,
      cycle: BillCycle.monthly,
      commonFreeTrial: true,
    ),
    BillCatalogItem(
      id: 'notion',
      nameVi: 'Notion Plus',
      nameEn: 'Notion Plus',
      iconKey: 'file_text',
      categoryId: 'cat_subs',
      defaultVndMinor: 250000,
      defaultUsdMinor: 1000,
      cycle: BillCycle.monthly,
    ),
    BillCatalogItem(
      id: 'canva',
      nameVi: 'Canva Pro',
      nameEn: 'Canva Pro',
      iconKey: 'palette',
      categoryId: 'cat_subs',
      defaultVndMinor: 150000,
      defaultUsdMinor: 1299,
      cycle: BillCycle.monthly,
      commonFreeTrial: true,
    ),
    BillCatalogItem(
      id: 'gym',
      nameVi: 'Phòng tập Gym',
      nameEn: 'Gym & Fitness',
      iconKey: 'dumbbell',
      categoryId: 'cat_health',
      defaultVndMinor: 500000,
      defaultUsdMinor: 4500,
      cycle: BillCycle.monthly,
    ),
    BillCatalogItem(
      id: 'insurance',
      nameVi: 'Bảo hiểm định kỳ',
      nameEn: 'Health / Life Insurance',
      iconKey: 'shield_check',
      categoryId: 'cat_health',
      defaultVndMinor: 1200000,
      defaultUsdMinor: 12000,
      cycle: BillCycle.yearly,
    ),
    BillCatalogItem(
      id: 'adobe',
      nameVi: 'Adobe Creative Cloud',
      nameEn: 'Adobe Creative Cloud',
      iconKey: 'pen_tool',
      categoryId: 'cat_subs',
      defaultVndMinor: 550000,
      defaultUsdMinor: 5499,
      cycle: BillCycle.monthly,
      commonFreeTrial: true,
    ),
    BillCatalogItem(
      id: 'microsoft365',
      nameVi: 'Microsoft 365',
      nameEn: 'Microsoft 365',
      iconKey: 'briefcase',
      categoryId: 'cat_subs',
      defaultVndMinor: 1699000,
      defaultUsdMinor: 6999,
      cycle: BillCycle.yearly,
      commonFreeTrial: true,
    ),
  ];

  static List<BillCatalogItem> get onboardingFeatured =>
      items.where((i) => i.featuredOnboarding).toList(growable: false);
}

class BillEngine {
  BillEngine._();

  static bool isLeapYear(int year) {
    return (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
  }

  static int daysInMonth(int year, int month) {
    switch (month) {
      case 1:
      case 3:
      case 5:
      case 7:
      case 8:
      case 10:
      case 12:
        return 31;
      case 4:
      case 6:
      case 9:
      case 11:
        return 30;
      case 2:
        return isLeapYear(year) ? 29 : 28;
      default:
        return 30;
    }
  }

  /// Advances a recurring due date accurately across end-of-month and leap years.
  /// Example: Jan 31 (anchor 31) -> Feb 28 (or Feb 29 on leap year) -> Mar 31.
  static DateTime advanceDueDate(
    DateTime current,
    BillCycle cycle, {
    int? anchorDay,
  }) {
    final anchor = anchorDay ?? current.day;
    switch (cycle) {
      case BillCycle.weekly:
        return DateTime(current.year, current.month, current.day + 7);
      case BillCycle.monthly:
        var nextYear = current.year;
        var nextMonth = current.month + 1;
        if (nextMonth > 12) {
          nextMonth = 1;
          nextYear += 1;
        }
        final maxDay = daysInMonth(nextYear, nextMonth);
        final targetDay = anchor > maxDay ? maxDay : anchor;
        return DateTime(nextYear, nextMonth, targetDay);
      case BillCycle.yearly:
        final nextYear = current.year + 1;
        final maxDay = daysInMonth(nextYear, current.month);
        final targetDay = anchor > maxDay ? maxDay : anchor;
        return DateTime(nextYear, current.month, targetDay);
    }
  }

  /// Exact integer monthly equivalent in minor units.
  static int monthlyEquivalentMinor(RecurringBillModel bill) {
    if (!bill.isActive) return 0;
    switch (bill.cycle) {
      case BillCycle.monthly:
        return bill.amountMinor;
      case BillCycle.yearly:
        return (BigInt.from(bill.amountMinor) + BigInt.from(6) ~/ BigInt.one) ~/
                    BigInt.from(12) ==
                BigInt.zero
            ? bill.amountMinor ~/ 12
            : ((BigInt.from(bill.amountMinor) + BigInt.from(6)) ~/ BigInt.from(12)).toInt();
      case BillCycle.weekly:
        // 52 weeks / 12 months = 13/3
        return ((BigInt.from(bill.amountMinor) * BigInt.from(52) + BigInt.from(6)) ~/
                BigInt.from(12))
            .toInt();
    }
  }

  /// Exact integer annual equivalent in minor units.
  static int annualEquivalentMinor(RecurringBillModel bill) {
    if (!bill.isActive) return 0;
    switch (bill.cycle) {
      case BillCycle.monthly:
        return bill.amountMinor * 12;
      case BillCycle.yearly:
        return bill.amountMinor;
      case BillCycle.weekly:
        return bill.amountMinor * 52;
    }
  }

  static int totalMonthlyBurnMinor(Iterable<RecurringBillModel> bills) {
    var total = 0;
    for (final b in bills) {
      if (b.isActive) total += monthlyEquivalentMinor(b);
    }
    return total;
  }

  static int totalAnnualBurnMinor(Iterable<RecurringBillModel> bills) {
    var total = 0;
    for (final b in bills) {
      if (b.isActive) total += annualEquivalentMinor(b);
    }
    return total;
  }

  static int daysUntilDue(RecurringBillModel bill, DateTime referenceNow) {
    final today = DateTime(referenceNow.year, referenceNow.month, referenceNow.day);
    final due = DateTime(bill.nextDueDate.year, bill.nextDueDate.month, bill.nextDueDate.day);
    return due.difference(today).inDays;
  }

  static BillAlertLevel alertLevel(RecurringBillModel bill, DateTime referenceNow) {
    final days = daysUntilDue(bill, referenceNow);
    if (days <= 1) return BillAlertLevel.urgentT1;
    if (days <= 3) return BillAlertLevel.warningT3;
    if (days <= 7) return BillAlertLevel.upcoming7d;
    return BillAlertLevel.normal;
  }

  /// Prioritizes active Free Trials ending within 7 days first, then all active
  /// bills sorted by nearest due date.
  static List<RecurringBillModel> sortByPriority(
    Iterable<RecurringBillModel> bills,
    DateTime referenceNow,
  ) {
    final list = bills.where((b) => b.isActive).toList();
    list.sort((a, b) {
      final daysA = daysUntilDue(a, referenceNow);
      final daysB = daysUntilDue(b, referenceNow);
      final urgentTrialA = a.isFreeTrial && daysA <= 7;
      final urgentTrialB = b.isFreeTrial && daysB <= 7;
      if (urgentTrialA != urgentTrialB) {
        return urgentTrialA ? -1 : 1;
      }
      if (daysA != daysB) {
        return daysA.compareTo(daysB);
      }
      return b.amountMinor.compareTo(a.amountMinor);
    });
    return list;
  }

  /// Returns the single most urgent upcoming alert within `horizonDays` (default 5).
  static RecurringBillModel? mostUrgentWithin(
    Iterable<RecurringBillModel> bills,
    DateTime referenceNow, {
    int horizonDays = 5,
  }) {
    final sorted = sortByPriority(bills, referenceNow);
    for (final b in sorted) {
      if (daysUntilDue(b, referenceNow) <= horizonDays) {
        return b;
      }
    }
    return null;
  }
}
