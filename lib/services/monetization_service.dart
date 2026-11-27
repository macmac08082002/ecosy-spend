/// Monetization, AdMob Test ID Guard, UMP Consent & Ecosy Pro Plans Service.
///
/// Strict Compliance Laws:
/// - Locked to Google Official Test Ad Unit IDs until store production release.
/// - ZERO ads on Day 0 (< 3 logged transactions).
/// - ZERO ads on S1 Onboarding, S3 3-Second Quick-Log Keypad, and S6 Paywall.
/// - ZERO ads for Ecosy Pro members.
library;

enum UmpConsentStatus {
  unknown('unknown'),
  notRequired('notRequired'),
  required('required'),
  obtained('obtained');

  const UmpConsentStatus(this.code);
  final String code;

  static UmpConsentStatus fromCode(String code) {
    for (final s in UmpConsentStatus.values) {
      if (s.code == code) return s;
    }
    return UmpConsentStatus.unknown;
  }
}

enum EcosyScreenSlot {
  s1Onboarding,
  s2HomeLedger,
  s3QuickLogSheet,
  s4BillsRadar,
  s5Insights,
  s6Paywall,
  s7Settings,
}

enum ProPlanId {
  lifetime,
  annual,
  monthly,
}

class ProPlanOffer {
  const ProPlanOffer({
    required this.id,
    required this.priceVnd,
    required this.priceUsd,
    required this.isHighlighted,
  });

  final ProPlanId id;
  final String priceVnd;
  final String priceUsd;
  final bool isHighlighted;

  String formattedPrice(String currencyCode) =>
      currencyCode.toUpperCase() == 'VND' ? priceVnd : priceUsd;
}

class MonetizationService {
  MonetizationService._();

  /// Google Official AdMob Test Ad Unit IDs (safe for dev/QA/device testing).
  static const String androidTestAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const String iosTestAppId = 'ca-app-pub-3940256099942544~1458002511';

  static const String androidTestBannerId = 'ca-app-pub-3940256099942544/6300978111';
  static const String iosTestBannerId = 'ca-app-pub-3940256099942544/2934735716';

  static const String androidTestNativeId = 'ca-app-pub-3940256099942544/2247696110';
  static const String iosTestNativeId = 'ca-app-pub-3940256099942544/3986624511';

  static const String androidTestRewardedId = 'ca-app-pub-3940256099942544/5224354917';
  static const String iosTestRewardedId = 'ca-app-pub-3940256099942544/1712485313';

  static const String termsUrl = 'https://ecosy.pro/terms';
  static const String privacyUrl = 'https://ecosy.pro/privacy';
  static const String supportUrl = 'https://ecosy.pro/support';

  static const int minTransactionsForAds = 3;

  static const List<ProPlanOffer> plans = <ProPlanOffer>[
    ProPlanOffer(
      id: ProPlanId.lifetime,
      priceVnd: '99.000₫',
      priceUsd: '\$4.99',
      isHighlighted: true,
    ),
    ProPlanOffer(
      id: ProPlanId.annual,
      priceVnd: '59.000₫/năm',
      priceUsd: '\$2.99/yr',
      isHighlighted: false,
    ),
    ProPlanOffer(
      id: ProPlanId.monthly,
      priceVnd: '19.000₫/tháng',
      priceUsd: '\$0.99/mo',
      isHighlighted: false,
    ),
  ];

  /// Deterministic ad eligibility gate.
  static bool canShowAd({
    required EcosyScreenSlot slot,
    required bool isPro,
    required int totalLoggedTransactions,
  }) {
    if (isPro) return false;
    // Day 0 protection: strictly 0 ads before 3 logged transactions.
    if (totalLoggedTransactions < minTransactionsForAds) return false;
    // Hard-blocked sacred UX surfaces: Onboarding, 3-Second Keypad, Paywall, Settings.
    switch (slot) {
      case EcosyScreenSlot.s1Onboarding:
      case EcosyScreenSlot.s3QuickLogSheet:
      case EcosyScreenSlot.s6Paywall:
      case EcosyScreenSlot.s7Settings:
        return false;
      case EcosyScreenSlot.s2HomeLedger:
      case EcosyScreenSlot.s4BillsRadar:
      case EcosyScreenSlot.s5Insights:
        return true;
    }
  }

  static bool isCsvExportUnlocked({
    required bool isPro,
    required int rewardedExportUntilMs,
    DateTime? now,
  }) {
    if (isPro) return true;
    final refMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return rewardedExportUntilMs > refMs;
  }

  static int grantRewarded24hUnlock({DateTime? now}) {
    final ref = now ?? DateTime.now();
    return ref.add(const Duration(hours: 24)).millisecondsSinceEpoch;
  }
}
