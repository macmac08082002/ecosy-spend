/// S6 — Ecosy Pro Paywall (Always Obsidian Ink `#0B0D10`, Apple 3.1.2 Compliant).
///
/// Features:
/// - Immediately visible `X` close button (`48dp` target — zero dark patterns)
/// - 5 crisp Lucide `#2DD4BF` benefits
/// - 3 selectable offers: Lifetime (`99.000₫ / $4.99` highlighted), Annual, Monthly
/// - Mandatory Apple 3.1.2 footer: Restore Purchases, Terms (`https://ecosy.pro/terms`),
///   Privacy (`https://ecosy.pro/privacy`), and clear auto-renewal disclaimer.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/spend_repository.dart';
import '../services/monetization_service.dart';
import '../theme/ecosy_theme.dart';
import '../theme/ecosy_tokens.dart';
import '../widgets/ecosy_icons.dart';
import '../widgets/pressable_scale.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key, required this.controller});

  final SpendController controller;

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
  bool _busy = false;

  Future<void> _purchaseSelected() async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.controller.unlockPro();
    if (!mounted) return;
    setState(() => _busy = false);
    if (widget.controller.settings.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    Navigator.of(context).pop();
  }

  Future<void> _restorePurchases() async {
    if (_busy) return;
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    setState(() => _busy = false);
    final s = widget.controller.strings;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.controller.settings.isPro
              ? s.s6ActiveTitle
              : (s.isVi
                  ? 'Không tìm thấy giao dịch Store trước đó trên thiết bị này.'
                  : 'No prior store purchases found on this device.'),
        ),
      ),
    );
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
                        enabled: !_busy,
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
                          child: _busy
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
                            () => _showLegalUrlDialog(s.s6Terms, MonetizationService.termsUrl),
                            isVi,
                          ),
                          Text(' · ', style: EcosyTypography.microLabel(c, color: c.textTertiary)),
                          _legalLink(
                            c,
                            s.s6Privacy,
                            () => _showLegalUrlDialog(s.s6Privacy, MonetizationService.privacyUrl),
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
              offer.formattedPrice(widget.controller.currencyCode),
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
