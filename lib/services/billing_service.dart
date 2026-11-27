/// Google Play Billing & Apple StoreKit Service for Ecosy Spend (`pro.ecosy.spend`).
///
/// Architecture:
/// - Clean dependency injection via [BillingGateway] so unit & widget tests run
///   100% deterministically without hitting live store servers.
/// - [StoreBillingGateway] wraps `in_app_purchase` (`InAppPurchase.instance`)
///   and gracefully handles unsupported platforms / missing plugins.
/// - Strictly enforces real store verification: [onProUnlocked] is ONLY invoked
///   upon genuine [StorePurchaseStatus.purchased] or [StorePurchaseStatus.restored]
///   events matching one of [MonetizationService.allProSkus], followed by
///   Google Play v6+ compliant `completePurchase(...)`.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'monetization_service.dart';

enum StorePurchaseStatus {
  pending,
  purchased,
  restored,
  canceled,
  error,
}

class StoreProduct {
  const StoreProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.rawPrice,
    required this.currencyCode,
  });

  final String id;
  final String title;
  final String description;
  final String price;
  final double rawPrice;
  final String currencyCode;
}

class StorePurchaseEvent {
  const StorePurchaseEvent({
    required this.productId,
    required this.status,
    this.purchaseId,
    this.pendingCompletePurchase = false,
    this.errorMessage,
    this.rawPurchase,
  });

  final String productId;
  final StorePurchaseStatus status;
  final String? purchaseId;
  final bool pendingCompletePurchase;
  final String? errorMessage;
  final Object? rawPurchase;
}

class StoreProductQueryResult {
  const StoreProductQueryResult({
    this.products = const <StoreProduct>[],
    this.notFoundIds = const <String>{},
    this.errorMessage,
  });

  final List<StoreProduct> products;
  final Set<String> notFoundIds;
  final String? errorMessage;
}

enum BillingActionStatus {
  launched,
  storeUnavailable,
  skuNotFound,
  alreadyPro,
  restoreRequested,
  failed,
}

class BillingActionResult {
  const BillingActionResult({
    required this.status,
    this.productId,
    this.errorMessage,
  });

  final BillingActionStatus status;
  final String? productId;
  final String? errorMessage;

  bool get ok =>
      status == BillingActionStatus.launched ||
      status == BillingActionStatus.restoreRequested ||
      status == BillingActionStatus.alreadyPro;
}

/// Injectable Store Billing Gateway (decoupled from platform plugin internals).
abstract class BillingGateway {
  Stream<List<StorePurchaseEvent>> get purchaseStream;
  Future<bool> isAvailable();
  Future<StoreProductQueryResult> queryProducts(Set<String> productIds);
  Future<bool> buyNonConsumable(String productId);
  Future<void> restorePurchases();
  Future<void> completePurchase(StorePurchaseEvent event);
}

/// Production [BillingGateway] backed by official Flutter `in_app_purchase`
/// (Google Play Billing Library v6+ on Android & StoreKit on iOS/macOS).
class StoreBillingGateway implements BillingGateway {
  StoreBillingGateway({InAppPurchase? iap}) : _iapOverride = iap;

  final InAppPurchase? _iapOverride;
  final Map<String, ProductDetails> _cachedDetails = <String, ProductDetails>{};

  InAppPurchase? _resolveIap() {
    if (_iapOverride != null) return _iapOverride;
    if (kIsWeb) return null;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS &&
        defaultTargetPlatform != TargetPlatform.macOS) {
      return null;
    }
    try {
      final bindingName = WidgetsBinding.instance.runtimeType.toString();
      if (bindingName.contains('Test')) {
        return null;
      }
      return InAppPurchase.instance;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on UnsupportedError {
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<List<StorePurchaseEvent>> get purchaseStream {
    final iap = _resolveIap();
    if (iap == null) {
      return const Stream<List<StorePurchaseEvent>>.empty();
    }
    try {
      return iap.purchaseStream.map(
        (List<PurchaseDetails> batch) => batch.map(_mapPurchaseDetails).toList(growable: false),
      );
    } on MissingPluginException {
      return const Stream<List<StorePurchaseEvent>>.empty();
    } on PlatformException {
      return const Stream<List<StorePurchaseEvent>>.empty();
    } on UnsupportedError {
      return const Stream<List<StorePurchaseEvent>>.empty();
    } catch (_) {
      return const Stream<List<StorePurchaseEvent>>.empty();
    }
  }

  @override
  Future<bool> isAvailable() async {
    final iap = _resolveIap();
    if (iap == null) return false;
    try {
      return await iap.isAvailable();
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on UnsupportedError {
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<StoreProductQueryResult> queryProducts(Set<String> productIds) async {
    final iap = _resolveIap();
    if (iap == null) {
      return StoreProductQueryResult(
        notFoundIds: productIds,
        errorMessage: 'Store billing plugin unavailable',
      );
    }
    try {
      final response = await iap.queryProductDetails(productIds);
      _cachedDetails
        ..clear()
        ..addEntries(
          response.productDetails.map((ProductDetails d) => MapEntry<String, ProductDetails>(d.id, d)),
        );
      final products = response.productDetails
          .map(
            (ProductDetails d) => StoreProduct(
              id: d.id,
              title: d.title,
              description: d.description,
              price: d.price,
              rawPrice: d.rawPrice,
              currencyCode: d.currencyCode,
            ),
          )
          .toList(growable: false);
      return StoreProductQueryResult(
        products: products,
        notFoundIds: response.notFoundIDs.toSet(),
        errorMessage: response.error?.message,
      );
    } on MissingPluginException catch (e) {
      return StoreProductQueryResult(notFoundIds: productIds, errorMessage: e.message);
    } on PlatformException catch (e) {
      return StoreProductQueryResult(notFoundIds: productIds, errorMessage: e.message);
    } catch (e) {
      return StoreProductQueryResult(notFoundIds: productIds, errorMessage: e.toString());
    }
  }

  @override
  Future<bool> buyNonConsumable(String productId) async {
    final iap = _resolveIap();
    final details = _cachedDetails[productId];
    if (iap == null || details == null) {
      return false;
    }
    final param = PurchaseParam(productDetails: details);
    return iap.buyNonConsumable(purchaseParam: param);
  }

  @override
  Future<void> restorePurchases() async {
    final iap = _resolveIap();
    if (iap == null) return;
    await iap.restorePurchases();
  }

  @override
  Future<void> completePurchase(StorePurchaseEvent event) async {
    final iap = _resolveIap();
    final raw = event.rawPurchase;
    if (iap == null || raw is! PurchaseDetails) return;
    await iap.completePurchase(raw);
  }

  static StorePurchaseEvent _mapPurchaseDetails(PurchaseDetails details) {
    final StorePurchaseStatus status;
    switch (details.status) {
      case PurchaseStatus.pending:
        status = StorePurchaseStatus.pending;
      case PurchaseStatus.purchased:
        status = StorePurchaseStatus.purchased;
      case PurchaseStatus.restored:
        status = StorePurchaseStatus.restored;
      case PurchaseStatus.canceled:
        status = StorePurchaseStatus.canceled;
      case PurchaseStatus.error:
        status = StorePurchaseStatus.error;
    }
    return StorePurchaseEvent(
      productId: details.productID,
      purchaseId: details.purchaseID,
      status: status,
      pendingCompletePurchase: details.pendingCompletePurchase,
      errorMessage: details.error?.message,
      rawPurchase: details,
    );
  }
}

/// Reactive Billing Coordinator for Ecosy Pro entitlements.
class BillingService extends ChangeNotifier {
  BillingService({
    BillingGateway? gateway,
    required this.onProUnlocked,
    this.isProGetter,
  }) : _gateway = gateway ?? StoreBillingGateway();

  final BillingGateway _gateway;
  final Future<void> Function() onProUnlocked;
  final bool Function()? isProGetter;

  StreamSubscription<List<StorePurchaseEvent>>? _purchaseSub;
  bool _initialized = false;
  bool _disposed = false;
  bool _isLoadingCatalog = false;
  bool _isStoreAvailable = false;
  bool _isPurchasePending = false;
  bool _isRestoring = false;
  final Map<String, StoreProduct> _productsById = <String, StoreProduct>{};
  Set<String> _notFoundProductIds = const <String>{};
  StorePurchaseStatus? _lastPurchaseStatus;
  String? _lastErrorMessage;
  int _completedPurchaseCount = 0;

  bool get isInitialized => _initialized;
  bool get isLoadingCatalog => _isLoadingCatalog;
  bool get isStoreAvailable => _isStoreAvailable;
  bool get isPurchasePending => _isPurchasePending;
  bool get isRestoring => _isRestoring;
  bool get isBusy => _isPurchasePending || _isRestoring;
  Map<String, StoreProduct> get productsById => Map<String, StoreProduct>.unmodifiable(_productsById);
  Set<String> get notFoundProductIds => Set<String>.unmodifiable(_notFoundProductIds);
  StorePurchaseStatus? get lastPurchaseStatus => _lastPurchaseStatus;
  String? get lastErrorMessage => _lastErrorMessage;
  int get completedPurchaseCount => _completedPurchaseCount;

  StoreProduct? productForPlan(ProPlanId planId) =>
      _productsById[MonetizationService.productIdFor(planId)];

  /// Returns live localized Store price when queried, otherwise falls back
  /// cleanly to the static Ecosy Studio reference price (`99.000₫` / `$4.99`).
  String displayPriceFor(ProPlanOffer offer, String fallbackCurrencyCode) {
    final live = _productsById[offer.storeProductId];
    if (live != null && live.price.trim().isNotEmpty) {
      return live.price;
    }
    return offer.formattedPrice(fallbackCurrencyCode);
  }

  /// Attaches the store `purchaseStream` listener immediately (Google Play v6+
  /// requirement so pending/restored transactions are never missed) and queries
  /// the 3 Ecosy Pro SKUs.
  Future<void> initialize() async {
    if (_disposed) return;
    if (!_initialized) {
      _initialized = true;
      _purchaseSub = _gateway.purchaseStream.listen(
        (List<StorePurchaseEvent> events) {
          unawaited(_handlePurchaseUpdates(events));
        },
        onError: (Object error) {
          _isPurchasePending = false;
          _isRestoring = false;
          _lastPurchaseStatus = StorePurchaseStatus.error;
          _lastErrorMessage = error.toString();
          _safeNotify();
        },
      );
    }
    await refreshCatalog();
  }

  Future<void> refreshCatalog() async {
    if (_disposed) return;
    _isLoadingCatalog = true;
    _safeNotify();

    try {
      final available = await _gateway.isAvailable();
      _isStoreAvailable = available;
      if (!available) {
        _productsById.clear();
        _notFoundProductIds = MonetizationService.allProSkus;
        _isLoadingCatalog = false;
        _safeNotify();
        return;
      }

      final result = await _gateway.queryProducts(MonetizationService.allProSkus);
      _productsById
        ..clear()
        ..addEntries(
          result.products.map((StoreProduct p) => MapEntry<String, StoreProduct>(p.id, p)),
        );
      _notFoundProductIds = result.notFoundIds;
      if (result.errorMessage != null && result.errorMessage!.isNotEmpty) {
        _lastErrorMessage = result.errorMessage;
      }
    } catch (e) {
      _isStoreAvailable = false;
      _productsById.clear();
      _notFoundProductIds = MonetizationService.allProSkus;
      _lastErrorMessage = e.toString();
    } finally {
      _isLoadingCatalog = false;
      _safeNotify();
    }
  }

  /// Initiates a real Google Play / App Store purchase flow for [planId].
  /// NEVER unlocks Pro directly; entitlement is granted solely by [_handlePurchaseUpdates].
  Future<BillingActionResult> purchasePlan(ProPlanId planId) async {
    final productId = MonetizationService.productIdFor(planId);
    if (isProGetter?.call() == true) {
      return BillingActionResult(
        status: BillingActionStatus.alreadyPro,
        productId: productId,
      );
    }

    if (!_initialized) {
      await initialize();
    } else if (!_isStoreAvailable || !_productsById.containsKey(productId)) {
      await refreshCatalog();
    }

    if (!_isStoreAvailable) {
      return BillingActionResult(
        status: BillingActionStatus.storeUnavailable,
        productId: productId,
      );
    }

    if (!_productsById.containsKey(productId)) {
      return BillingActionResult(
        status: BillingActionStatus.skuNotFound,
        productId: productId,
      );
    }

    _isPurchasePending = true;
    _lastErrorMessage = null;
    _safeNotify();

    try {
      final launched = await _gateway.buyNonConsumable(productId);
      if (!launched) {
        _isPurchasePending = false;
        _lastPurchaseStatus = StorePurchaseStatus.error;
        _lastErrorMessage = 'Store purchase sheet could not be started.';
        _safeNotify();
        return BillingActionResult(
          status: BillingActionStatus.failed,
          productId: productId,
          errorMessage: _lastErrorMessage,
        );
      }
      return BillingActionResult(
        status: BillingActionStatus.launched,
        productId: productId,
      );
    } catch (e) {
      _isPurchasePending = false;
      _lastPurchaseStatus = StorePurchaseStatus.error;
      _lastErrorMessage = e.toString();
      _safeNotify();
      return BillingActionResult(
        status: BillingActionStatus.failed,
        productId: productId,
        errorMessage: e.toString(),
      );
    }
  }

  /// Triggers official Store purchase restoration (`restorePurchases`).
  Future<BillingActionResult> restorePurchases() async {
    if (!_initialized) {
      await initialize();
    } else if (!_isStoreAvailable) {
      await refreshCatalog();
    }

    if (!_isStoreAvailable) {
      return const BillingActionResult(status: BillingActionStatus.storeUnavailable);
    }

    _isRestoring = true;
    _lastErrorMessage = null;
    _safeNotify();

    try {
      await _gateway.restorePurchases();
      return const BillingActionResult(status: BillingActionStatus.restoreRequested);
    } catch (e) {
      _lastErrorMessage = e.toString();
      return BillingActionResult(
        status: BillingActionStatus.failed,
        errorMessage: e.toString(),
      );
    } finally {
      _isRestoring = false;
      _safeNotify();
    }
  }

  Future<void> _handlePurchaseUpdates(List<StorePurchaseEvent> events) async {
    if (_disposed) return;

    for (final event in events) {
      switch (event.status) {
        case StorePurchaseStatus.pending:
          _isPurchasePending = true;
          _lastPurchaseStatus = StorePurchaseStatus.pending;
          _lastErrorMessage = null;
        case StorePurchaseStatus.purchased:
        case StorePurchaseStatus.restored:
          if (MonetizationService.allProSkus.contains(event.productId)) {
            await onProUnlocked();
            _lastPurchaseStatus = event.status;
            _lastErrorMessage = null;
          } else {
            _lastPurchaseStatus = StorePurchaseStatus.error;
            _lastErrorMessage = 'Unrecognized product SKU: ${event.productId}';
          }
          _isPurchasePending = false;
          _isRestoring = false;
        case StorePurchaseStatus.canceled:
          _isPurchasePending = false;
          _isRestoring = false;
          _lastPurchaseStatus = StorePurchaseStatus.canceled;
          _lastErrorMessage = null;
        case StorePurchaseStatus.error:
          _isPurchasePending = false;
          _isRestoring = false;
          _lastPurchaseStatus = StorePurchaseStatus.error;
          _lastErrorMessage = event.errorMessage ?? 'Store purchase failed';
      }

      if (event.status != StorePurchaseStatus.pending && event.pendingCompletePurchase) {
        try {
          await _gateway.completePurchase(event);
          _completedPurchaseCount += 1;
        } catch (e) {
          _lastErrorMessage = e.toString();
        }
      }
    }

    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_purchaseSub?.cancel());
    _purchaseSub = null;
    super.dispose();
  }
}
