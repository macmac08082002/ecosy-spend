/// S6 — Ecosy Pro Paywall (Always Obsidian Ink `#0B0D10`, Play Billing & Apple 3.1.2 Compliant).
///
/// Features:
/// - Immediately visible `X` close button (`48dp` target — zero dark patterns)
/// - 5 crisp Lucide `#2DD4BF` benefits
/// - 3 selectable offers: Lifetime (`pro.ecosy.spend.lifetime`), Annual (`pro.ecosy.spend.pro.annual`),
///   Monthly (`pro.ecosy.spend.pro.monthly`) displaying live Store localized prices with static fallback
/// - 100% genuine Google Play Billing / StoreKit purchase & restore pipeline (ZERO fake Pro unlock)
/// - Mandatory Apple 3.1.2 footer: Restore Purchases, Terms (`https://ecosy.pro/terms`),
///   Privacy (`https://ecosy.pro/privacy`), opened externally via `url_launcher` with Copy URL fallback.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/spend_repository.dart';
import '../services/billing_service.dart';
import '../services/external_link_service.dart';
import '../services/monetization_service.dart';
import '../theme/ecosy_theme.dart';
import '../theme/ecosy_tokens.dart';
import '../widgets/ecosy_icons.dart';
import '../widgets/pressable_scale.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({
    super.key,
    required this.controller,
    this.linkService = ExternalLinkService.instance,
  });

  final SpendController controller;
  final ExternalLinkService linkService;

  static Future<void> show(BuildContext context, SpendController controller) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => PaywallScreen(controller: controller),
      ),
    );
  }

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  ProPlanId _selected = ProPlanId.lifetime;
  bool _actionBusy = false;
  StorePurchaseStatus? _observedPurchaseStatus;
  bool _wasPro = false;

  BillingService get _billing => widget.controller.billingService;

  @override
  void initState() {
    super.initState();
    _wasPro = widget.controller.settings.isPro;
    _observedPurchaseStatus = _billing.lastPurchaseStatus;
    _billing.addListener(_onBillingOrControllerChanged);
    widget.controller.addListener(_onBillingOrControllerChanged);

    if (!_billing.isInitialized) {
      unawaited(_billing.initialize());
    } else if (_billing.productsById.isEmpty && !_billing.isLoadingCatalog) {
      unawaited(_billing.refreshCatalog());
    }
  }

  @override
  void dispose() {
    _billing.removeListener(_onBillingOrControllerChanged);
    widget.controller.removeListener(_onBillingOrControllerChanged);
    super.dispose();
  }

  void _onBillingOrControllerChanged() {
    if (!mounted) return;
    final s = widget.controller.strings;
    final nowPro = widget.controller.settings.isPro;
    final nextStatus = _billing.lastPurchaseStatus;

    if (!_wasPro && nowPro) {
      _wasPro = true;
      if (widget.controller.settings.hapticsEnabled) {
        HapticFeedback.mediumImpact();
      }
      _showSnack(s.s6PurchaseSuccess);
    } else if (nextStatus != null && nextStatus != _observedPurchaseStatus) {
      if (nextStatus == StorePurchaseStatus.canceled) {
        _showSnack(s.s6PurchaseCanceled);
      } else if (nextStatus == StorePurchaseStatus.error) {
        _showSnack(s.s6PurchaseFailed);
      }
    }

    _observedPurchaseStatus = nextStatus;
    setState(() {});
  }

  void _showSnack(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
  }

  Future<void> _purchaseSelected() async {
    if (_actionBusy || _billing.isBusy) return;
    setState(() => _actionBusy = true);
    final result = await _billing.purchasePlan(_selected);
    if (!mounted) return;
    setState(() => _actionBusy = false);

    final s = widget.controller.strings;
    switch (result.status) {
      case BillingActionStatus.launched:
        // Entitlement is unlocked strictly by BillingService purchaseStream
        // upon StorePurchaseStatus.purchased. Never unlock optimistically here.
        break;
      case BillingActionStatus.alreadyPro:
        _showSnack(s.s6ActiveTitle);
      case BillingActionStatus.storeUnavailable:
        _showSnack(s.s6StoreUnavailable);
      case BillingActionStatus.skuNotFound:
        _showSnack(s.s6SkuNotConfigured);
      case BillingActionStatus.failed:
        _showSnack(s.s6PurchaseFailed);
      case BillingActionStatus.restoreRequested:
        break;
    }
  }

  Future<void> _restorePurchases() async {
    if (_actionBusy || _billing.isBusy) return;
    setState(() => _actionBusy = true);
    final result = await _billing.restorePurchases();
    if (result.status == BillingActionStatus.restoreRequested) {
      // Allow a brief window for the platform store to emit restored purchases.
      await Future<void>.delayed(const Duration(milliseconds: 350));
    }
    if (!mounted) return;
    setState(() => _actionBusy = false);

    final s = widget.controller.strings;
    if (result.status == BillingActionStatus.storeUnavailable) {
      _showSnack(s.s6StoreUnavailable);
      return;
    }
    if (result.status == BillingActionStatus.failed) {
      _showSnack(s.s6PurchaseFailed);
      return;
    }

    if (widget.controller.settings.isPro) {
      _showSnack(s.s6ActiveTitle);
    } else {
      _showSnack(s.s6RestoreNotFound);
    }
  }

  Future<void> _openLegalUrl(String title, String url) async {
    final launched = await widget.linkService.openExternalUrl(url);
    if (!launched && mounted) {
      _showLegalUrlDialog(title, url);
    }
  }

  void _showLegalUrlDialog(String title, String url) {
    const c = EcosyColors.obsidianInkDark;
    final s = widget.controller.strings;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.bgSurface,
        title: Text(title, style: EcosyTypography.sectionTitle(c, isVi: s.isVi)),
        content: SelectableText(
          url,
          style: EcosyTypography.bodyMedium(c, color: c.accentPrimary, isVi: s.isVi),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: url));
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: Text(s.isVi ? 'Sao chép URL' : 'Copy URL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Always Obsidian Ink Dark for Studio Pro presentation
    const c = EcosyColors.obsidianInkDark;
    final s = widget.controller.strings;
    final isVi = s.isVi;
    final haptics = widget.controller.settings.hapticsEnabled;
    final isPro = widget.controller.settings.isPro;
    final busy = _actionBusy || _billing.isBusy;

    return Theme(
      data: EcosyTheme.build(c, isVi: isVi),
      child: Scaffold(
        backgroundColor: c.bgCanvas,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              // Top Close Bar (48dp target always visible)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: EcosySpacing.pageX,
                  vertical: EcosySpacing.s2,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: c.accentPrimarySoft,
                        borderRadius: BorderRadius.circular(EcosyRadius.pill),
                        border: Border.all(color: c.accentPrimary.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(EcosyIcons.crown, size: 14, color: c.accentPrimary),
                          const SizedBox(width: 6),
                          Text(
                            s.s6Badge,
                            style: EcosyTypography.microLabel(
                              c,
                              color: c.accentPrimary,
                              isVi: isVi,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PressableScale(
                      haptic: EcosyHapticKind.selection,
                      hapticsEnabled: haptics,
                      minTouchSize: 48,
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: c.bgSurface,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.borderHairline),
                        ),
                        child: Icon(EcosyIcons.close, size: 20, color: c.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: EcosySpacing.pageX),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const SizedBox(height: EcosySpacing.s1),
                      Text(
                        isPro ? s.s6ActiveTitle : s.s6Title,
                        style: EcosyTypography.screenTitle(c, isVi: isVi),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isPro ? s.s6ActiveSub : s.s6Subtitle,
                        style: EcosyTypography.caption(c, color: c.textSecondary, isVi: isVi),
                      ),
                      const SizedBox(height: EcosySpacing.s4),

                      // 5 Studio Benefits (compact editorial spacing so pricing cards sit above the fold)
                      _benefitRow(c, EcosyIcons.ban, s.s6Benefit1, isVi),
                      _benefitRow(c, EcosyIcons.wallet, s.s6Benefit2, isVi),
                      _benefitRow(c, EcosyIcons.fileSpreadsheet, s.s6Benefit3, isVi),
                      _benefitRow(c, EcosyIcons.bellRing, s.s6Benefit4, isVi),
                      _benefitRow(c, EcosyIcons.shieldCheck, s.s6Benefit5, isVi),

                      const SizedBox(height: EcosySpacing.s3),

                      if (!isPro) ...[
                        for (final offer in MonetizationService.plans) ...[
                          _planCard(c, offer, isVi, haptics),
                          const SizedBox(height: EcosySpacing.s2),
                        ],
                      ],
                      const SizedBox(height: EcosySpacing.s2),
                    ],
                  ),
                ),
              ),

              // Bottom CTA + Apple 3.1.2 Mandatory Footer
              Container(
                padding: const EdgeInsets.fromLTRB(
                  EcosySpacing.pageX,
                  EcosySpacing.s2,
                  EcosySpacing.pageX,
                  EcosySpacing.s2,
                ),
                decoration: BoxDecoration(
                  color: c.bgCanvas,
                  border: Border(top: BorderSide(color: c.borderHairline)),
                ),
                child: Column(
                  children: <Widget>[
                    if (!isPro)
                      PressableScale(
                        enabled: !busy,
                        haptic: EcosyHapticKind.medium,
                        hapticsEnabled: haptics,
                        onTap: _purchaseSelected,
                        child: Container(
                          width: double.infinity,
                          height: 50,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.accentPrimary,
                            borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                          ),
                          child: busy
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: c.accentOnPrimary,
                                  ),
                                )
                              : Text(
                                  s.s6Cta,
                                  style: EcosyTypography.sectionTitle(
                                    c,
                                    color: c.accentOnPrimary,
                                    isVi: isVi,
                                  ),
                                ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          _legalLink(c, s.s6Restore, _restorePurchases, isVi),
                          Text(' · ', style: EcosyTypography.microLabel(c, color: c.textTertiary)),
                          _legalLink(
                            c,
                            s.s6Terms,
                            () => _openLegalUrl(s.s6Terms, MonetizationService.termsUrl),
                            isVi,
                          ),
                          Text(' · ', style: EcosyTypography.microLabel(c, color: c.textTertiary)),
                          _legalLink(
                            c,
                            s.s6Privacy,
                            () => _openLegalUrl(s.s6Privacy, MonetizationService.privacyUrl),
                            isVi,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.s6StoreDisclaimer,
                      textAlign: TextAlign.center,
                      style: EcosyTypography.microLabel(
                        c,
                        color: c.textTertiary,
                        isVi: isVi,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legalLink(EcosyColors c, String label, VoidCallback onTap, bool isVi) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(EcosyRadius.tag),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Text(
          label,
          style: EcosyTypography.microLabel(c, color: c.textSecondary, isVi: isVi),
        ),
      ),
    );
  }

  Widget _benefitRow(EcosyColors c, IconData icon, String label, bool isVi) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: c.accentPrimarySoft,
              borderRadius: BorderRadius.circular(EcosyRadius.tag),
            ),
            child: Icon(icon, size: 15, color: c.accentPrimary),
          ),
          const SizedBox(width: EcosySpacing.s3),
          Expanded(
            child: Text(
              label,
              style: EcosyTypography.caption(c, color: c.textPrimary, isVi: isVi),
            ),
          ),
        ],
      ),
    );
  }

  Widget _planCard(EcosyColors c, ProPlanOffer offer, bool isVi, bool haptics) {
    final s = widget.controller.strings;
    final selected = _selected == offer.id;
    final priceLabel = _billing.displayPriceFor(offer, widget.controller.currencyCode);

    String title;
    String subtitle;
    switch (offer.id) {
      case ProPlanId.lifetime:
        title = s.s6Lifetime;
        subtitle = s.s6LifetimeBadge;
      case ProPlanId.annual:
        title = s.s6Annual;
        subtitle = s.s6AnnualSub;
      case ProPlanId.monthly:
        title = s.s6Monthly;
        subtitle = s.s6MonthlySub;
    }

    return PressableScale(
      haptic: EcosyHapticKind.selection,
      hapticsEnabled: haptics,
      onTap: () => setState(() => _selected = offer.id),
      child: Container(
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? c.accentPrimarySoft : c.bgSurface,
          borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
          border: Border.all(
            color: selected ? c.accentPrimary : c.borderHairline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: EcosyTypography.sectionTitle(c, isVi: isVi)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: EcosyTypography.microLabel(
                      c,
                      color: offer.isHighlighted ? c.accentPrimary : c.textTertiary,
                      isVi: isVi,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: EcosySpacing.s3),
            Text(
              priceLabel,
              style: EcosyTypography.titleMedium(
                c,
                color: selected ? c.accentPrimary : c.textPrimary,
                tabular: true,
                isVi: isVi,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
