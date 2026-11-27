import 'dart:async';

import 'package:ecosy_spend/data/models.dart';
import 'package:ecosy_spend/data/spend_repository.dart';
import 'package:ecosy_spend/screens/paywall_screen.dart';
import 'package:ecosy_spend/services/billing_service.dart';
import 'package:ecosy_spend/services/external_link_service.dart';
import 'package:ecosy_spend/services/monetization_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class FakeBillingGateway implements BillingGateway {
  FakeBillingGateway({
    this.available = true,
    this.products = const <StoreProduct>[],
    this.notFoundIds = const <String>{},
    this.buyReturnsTrue = true,
    this.onRestore,
  });

  bool available;
  List<StoreProduct> products;
  Set<String> notFoundIds;
  bool buyReturnsTrue;
  Future<void> Function(FakeBillingGateway gateway)? onRestore;

  final StreamController<List<StorePurchaseEvent>> _controller =
      StreamController<List<StorePurchaseEvent>>.broadcast();

  final List<Set<String>> queriedProductSets = <Set<String>>[];
  final List<String> boughtProductIds = <String>[];
  final List<StorePurchaseEvent> completedEvents = <StorePurchaseEvent>[];
  int restoreCallCount = 0;

  void emitEvents(List<StorePurchaseEvent> events) {
    _controller.add(events);
  }

  Future<void> close() => _controller.close();

  @override
  Stream<List<StorePurchaseEvent>> get purchaseStream => _controller.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<StoreProductQueryResult> queryProducts(Set<String> productIds) async {
    queriedProductSets.add(productIds);
    return StoreProductQueryResult(
      products: products,
      notFoundIds: notFoundIds,
    );
  }

  @override
  Future<bool> buyNonConsumable(String productId) async {
    boughtProductIds.add(productId);
    return buyReturnsTrue;
  }

  @override
  Future<void> restorePurchases() async {
    restoreCallCount += 1;
    if (onRestore != null) {
      await onRestore!(this);
    }
  }

  @override
  Future<void> completePurchase(StorePurchaseEvent event) async {
    completedEvents.add(event);
  }
}

const List<StoreProduct> _sampleStoreProducts = <StoreProduct>[
  StoreProduct(
    id: MonetizationService.skuLifetime,
    title: 'Ecosy Pro Lifetime',
    description: 'One-time permanent Pro unlock',
    price: '109.000 ₫',
    rawPrice: 109000,
    currencyCode: 'VND',
  ),
  StoreProduct(
    id: MonetizationService.skuAnnual,
    title: 'Ecosy Pro Annual',
    description: 'Yearly Pro subscription',
    price: '65.000 ₫',
    rawPrice: 65000,
    currencyCode: 'VND',
  ),
  StoreProduct(
    id: MonetizationService.skuMonthly,
    title: 'Ecosy Pro Monthly',
    description: 'Monthly Pro subscription',
    price: '22.000 ₫',
    rawPrice: 22000,
    currencyCode: 'VND',
  ),
];

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('MonetizationService Store SKUs & AdMob configuration', () {
    test('matches canonical Play Console & App Store Connect SKU IDs', () {
      expect(MonetizationService.skuLifetime, 'pro.ecosy.spend.lifetime');
      expect(MonetizationService.skuAnnual, 'pro.ecosy.spend.pro.annual');
      expect(MonetizationService.skuMonthly, 'pro.ecosy.spend.pro.monthly');
      expect(MonetizationService.allProSkus.length, 3);
      expect(
        MonetizationService.productIdFor(ProPlanId.lifetime),
        'pro.ecosy.spend.lifetime',
      );
      expect(
        MonetizationService.planIdForProduct('pro.ecosy.spend.pro.annual'),
        ProPlanId.annual,
      );
    });

    test('resolves Google Test Banner ID by default and supports override', () {
      expect(
        MonetizationService.resolvedAndroidBannerId(),
        MonetizationService.androidTestBannerId,
      );
      expect(
        MonetizationService.resolvedAndroidBannerId(override: '   '),
        MonetizationService.androidTestBannerId,
      );
      expect(
        MonetizationService.resolvedAndroidBannerId(
          override: 'ca-app-pub-1234567890123456/0987654321',
        ),
        'ca-app-pub-1234567890123456/0987654321',
      );
    });
  });

  group('BillingService unit tests (Play Billing v6+ & StoreKit compliance)', () {
    test('queries all 3 SKUs and displays live Store price with static fallback', () async {
      final gateway = FakeBillingGateway(
        available: true,
        products: <StoreProduct>[_sampleStoreProducts.first],
        notFoundIds: const <String>{
          MonetizationService.skuAnnual,
          MonetizationService.skuMonthly,
        },
      );
      addTearDown(gateway.close);

      var unlocked = false;
      final service = BillingService(
        gateway: gateway,
        onProUnlocked: () async => unlocked = true,
        isProGetter: () => unlocked,
      );
      addTearDown(service.dispose);

      await service.initialize();

      expect(service.isStoreAvailable, isTrue);
      expect(gateway.queriedProductSets.single, MonetizationService.allProSkus);
      expect(
        service.displayPriceFor(MonetizationService.plans[0], 'VND'),
        '109.000 ₫',
      );
      // Missing SKU falls back cleanly to static catalog price
      expect(
        service.displayPriceFor(MonetizationService.plans[1], 'VND'),
        '59.000₫/năm',
      );
      expect(
        service.displayPriceFor(MonetizationService.plans[0], 'USD'),
        '109.000 ₫',
      );
    });

    test('purchased event unlocks Pro and completes pending purchase', () async {
      final gateway = FakeBillingGateway(
        available: true,
        products: _sampleStoreProducts,
      );
      addTearDown(gateway.close);

      var unlockCalls = 0;
      final service = BillingService(
        gateway: gateway,
        onProUnlocked: () async => unlockCalls += 1,
        isProGetter: () => unlockCalls > 0,
      );
      addTearDown(service.dispose);

      await service.initialize();
      final action = await service.purchasePlan(ProPlanId.lifetime);

      expect(action.status, BillingActionStatus.launched);
      expect(gateway.boughtProductIds, <String>['pro.ecosy.spend.lifetime']);
      // Strictly NO optimistic unlock before store confirms purchase
      expect(unlockCalls, 0);

      gateway.emitEvents(const <StorePurchaseEvent>[
        StorePurchaseEvent(
          productId: MonetizationService.skuLifetime,
          purchaseId: 'GPA.3301-1111-2222-33333',
          status: StorePurchaseStatus.purchased,
          pendingCompletePurchase: true,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(unlockCalls, 1);
      expect(service.lastPurchaseStatus, StorePurchaseStatus.purchased);
      expect(service.isPurchasePending, isFalse);
      expect(gateway.completedEvents.length, 1);
      expect(service.completedPurchaseCount, 1);
    });

    test('restored event unlocks Pro and completes pending purchase', () async {
      final gateway = FakeBillingGateway(
        available: true,
        products: _sampleStoreProducts,
        onRestore: (FakeBillingGateway g) async {
          g.emitEvents(const <StorePurchaseEvent>[
            StorePurchaseEvent(
              productId: MonetizationService.skuAnnual,
              purchaseId: 'GPA.3301-9999-8888-77777',
              status: StorePurchaseStatus.restored,
              pendingCompletePurchase: true,
            ),
          ]);
        },
      );
      addTearDown(gateway.close);

      var unlocked = false;
      final service = BillingService(
        gateway: gateway,
        onProUnlocked: () async => unlocked = true,
        isProGetter: () => unlocked,
      );
      addTearDown(service.dispose);

      await service.initialize();
      final action = await service.restorePurchases();
      await Future<void>.delayed(Duration.zero);

      expect(action.status, BillingActionStatus.restoreRequested);
      expect(gateway.restoreCallCount, 1);
      expect(unlocked, isTrue);
      expect(service.lastPurchaseStatus, StorePurchaseStatus.restored);
      expect(gateway.completedEvents.length, 1);
    });

    test('canceled and error events NEVER unlock Pro', () async {
      final gateway = FakeBillingGateway(
        available: true,
        products: _sampleStoreProducts,
      );
      addTearDown(gateway.close);

      var unlockCalls = 0;
      final service = BillingService(
        gateway: gateway,
        onProUnlocked: () async => unlockCalls += 1,
        isProGetter: () => false,
      );
      addTearDown(service.dispose);

      await service.initialize();
      await service.purchasePlan(ProPlanId.monthly);

      gateway.emitEvents(const <StorePurchaseEvent>[
        StorePurchaseEvent(
          productId: MonetizationService.skuMonthly,
          status: StorePurchaseStatus.canceled,
          pendingCompletePurchase: true,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(unlockCalls, 0);
      expect(service.lastPurchaseStatus, StorePurchaseStatus.canceled);
      expect(service.isPurchasePending, isFalse);
      expect(gateway.completedEvents.length, 1);

      gateway.emitEvents(const <StorePurchaseEvent>[
        StorePurchaseEvent(
          productId: MonetizationService.skuMonthly,
          status: StorePurchaseStatus.error,
          errorMessage: 'BillingResponse.userCanceled',
          pendingCompletePurchase: true,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(unlockCalls, 0);
      expect(service.lastPurchaseStatus, StorePurchaseStatus.error);
      expect(service.lastErrorMessage, 'BillingResponse.userCanceled');
      expect(gateway.completedEvents.length, 2);
    });

    test('rejects unrecognized product SKU even if status is purchased', () async {
      final gateway = FakeBillingGateway(
        available: true,
        products: _sampleStoreProducts,
      );
      addTearDown(gateway.close);

      var unlockCalls = 0;
      final service = BillingService(
        gateway: gateway,
        onProUnlocked: () async => unlockCalls += 1,
      );
      addTearDown(service.dispose);

      await service.initialize();
      gateway.emitEvents(const <StorePurchaseEvent>[
        StorePurchaseEvent(
          productId: 'com.unknown.forged.sku',
          status: StorePurchaseStatus.purchased,
          pendingCompletePurchase: true,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(unlockCalls, 0);
      expect(service.lastPurchaseStatus, StorePurchaseStatus.error);
    });

    test('returns honest storeUnavailable and skuNotFound without unlocking Pro', () async {
      final unavailableGateway = FakeBillingGateway(available: false);
      addTearDown(unavailableGateway.close);

      var unlockCalls = 0;
      final unavailableService = BillingService(
        gateway: unavailableGateway,
        onProUnlocked: () async => unlockCalls += 1,
      );
      addTearDown(unavailableService.dispose);

      final resUnavailable = await unavailableService.purchasePlan(ProPlanId.lifetime);
      final resRestoreUnavailable = await unavailableService.restorePurchases();
      expect(resUnavailable.status, BillingActionStatus.storeUnavailable);
      expect(resRestoreUnavailable.status, BillingActionStatus.storeUnavailable);
      expect(unlockCalls, 0);

      final missingSkuGateway = FakeBillingGateway(
        available: true,
        products: const <StoreProduct>[],
        notFoundIds: MonetizationService.allProSkus,
      );
      addTearDown(missingSkuGateway.close);

      final missingSkuService = BillingService(
        gateway: missingSkuGateway,
        onProUnlocked: () async => unlockCalls += 1,
      );
      addTearDown(missingSkuService.dispose);

      final resMissing = await missingSkuService.purchasePlan(ProPlanId.lifetime);
      expect(resMissing.status, BillingActionStatus.skuNotFound);
      expect(missingSkuGateway.boughtProductIds, isEmpty);
      expect(unlockCalls, 0);
    });
  });

  group('ExternalLinkService unit tests', () {
    test('launches https links in externalApplication mode and blocks unsafe schemes', () async {
      Uri? capturedUri;
      LaunchMode? capturedMode;
      final service = ExternalLinkService(
        launcher: (Uri uri, LaunchMode mode) async {
          capturedUri = uri;
          capturedMode = mode;
          return true;
        },
      );

      final ok = await service.openExternalUrl(MonetizationService.termsUrl);
      expect(ok, isTrue);
      expect(capturedUri, Uri.parse('https://ecosy.pro/terms'));
      expect(capturedMode, LaunchMode.externalApplication);

      final blocked = await service.openExternalUrl('javascript:alert(1)');
      expect(blocked, isFalse);
    });

    test('returns false cleanly when platform launcher throws', () async {
      final service = ExternalLinkService(
        launcher: (Uri uri, LaunchMode mode) async => throw StateError('No browser'),
      );
      expect(await service.openExternalUrl(MonetizationService.privacyUrl), isFalse);
    });
  });

  group('PaywallScreen widget tests (Zero Fake Pro Unlock + URL Launcher)', () {
    testWidgets('NEVER unlocks Pro when store is unavailable or SKU not configured',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final gateway = FakeBillingGateway(available: false);
      addTearDown(gateway.close);

      final controller = SpendController(
        store: InMemorySpendStore(
          initialSettings: AppSettingsModel.defaults.copyWith(
            onboardingCompleted: true,
            localeCode: 'vi',
            hapticsEnabled: false,
            isPro: false,
          ),
        ),
        billingGateway: gateway,
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: PaywallScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      // Fallback static price displayed
      expect(find.text('99.000₫'), findsOneWidget);

      // Tap "Tiếp tục" -> must show honest SnackBar and MUST NOT unlock Pro!
      await tester.tap(find.text('Tiếp tục'));
      await tester.pumpAndSettle();

      expect(controller.settings.isPro, isFalse);
      expect(find.textContaining('Google Play Billing'), findsOneWidget);

      // Wait for floating SnackBar to dismiss before tapping bottom footer link
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Tap "Khôi phục giao dịch" -> still NOT Pro
      await tester.tap(find.text('Khôi phục giao dịch'));
      await tester.pumpAndSettle();
      expect(controller.settings.isPro, isFalse);
    });

    testWidgets('displays live Store price, unlocks ONLY on real purchased event & opens Terms externally',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final gateway = FakeBillingGateway(
        available: true,
        products: _sampleStoreProducts,
      );
      addTearDown(gateway.close);

      final launchedUrls = <String>[];
      final linkService = ExternalLinkService(
        launcher: (Uri uri, LaunchMode mode) async {
          launchedUrls.add('${mode.name}:$uri');
          return uri.path == '/terms'; // /terms succeeds, /privacy falls back to dialog
        },
      );

      final controller = SpendController(
        store: InMemorySpendStore(
          initialSettings: AppSettingsModel.defaults.copyWith(
            onboardingCompleted: true,
            localeCode: 'vi',
            hapticsEnabled: false,
            isPro: false,
          ),
        ),
        billingGateway: gateway,
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: PaywallScreen(
            controller: controller,
            linkService: linkService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Displays live Store price from Play Billing queryProductDetails
      expect(find.text('109.000 ₫'), findsOneWidget);

      // Terms opens externally via url_launcher
      await tester.tap(find.text('Điều khoản'));
      await tester.pumpAndSettle();
      expect(launchedUrls, contains('externalApplication:https://ecosy.pro/terms'));

      // Privacy falls back cleanly to Copy URL dialog when launcher returns false
      await tester.tap(find.text('Quyền riêng tư'));
      await tester.pumpAndSettle();
      expect(find.text('Sao chép URL'), findsOneWidget);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();

      // Tap Tiếp tục -> launches purchase sheet, still NOT Pro before stream confirmation
      await tester.tap(find.text('Tiếp tục'));
      await tester.pump();
      expect(gateway.boughtProductIds, <String>[MonetizationService.skuLifetime]);
      expect(controller.settings.isPro, isFalse);

      // Store emits real purchased event -> Pro unlocks & completes purchase
      gateway.emitEvents(const <StorePurchaseEvent>[
        StorePurchaseEvent(
          productId: MonetizationService.skuLifetime,
          purchaseId: 'GPA.LIVE-0001',
          status: StorePurchaseStatus.purchased,
          pendingCompletePurchase: true,
        ),
      ]);
      await tester.pumpAndSettle();

      expect(controller.settings.isPro, isTrue);
      expect(find.text('Ecosy Pro đang hoạt động'), findsOneWidget);
      expect(gateway.completedEvents.length, 1);
    });
  });
}
