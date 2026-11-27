/// Respectful Google Mobile Ads Banner Widget for Ecosy Spend (`pro.ecosy.spend`).
///
/// Compliance Guarantees:
/// - Strictly gated by [MonetizationService.canShowAd] (0 ads Day 0 `<3` tx,
///   0 ads on S1/S3/S6/S7, 0 ads for Ecosy Pro members).
/// - Supports `--dart-define=ADMOB_ANDROID_BANNER_ID=...` and
///   `--dart-define=ADMOB_IOS_BANNER_ID=...`, defaulting to Google Official Test
///   Banner IDs when unset.
/// - Gracefully collapses to `SizedBox.shrink()` if offline, no ad fill, or in
///   headless/widget-test environments where the native AdMob plugin is absent.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/i18n.dart';
import '../services/monetization_service.dart';
import '../theme/ecosy_theme.dart';
import '../theme/ecosy_tokens.dart';
import 'pressable_scale.dart';

class EcosyBannerAdSlot extends StatefulWidget {
  const EcosyBannerAdSlot({
    super.key,
    required this.strings,
    required this.onRemoveAdsTap,
    this.androidUnitId,
    this.iosUnitId,
  });

  final AppStrings strings;
  final VoidCallback onRemoveAdsTap;
  final String? androidUnitId;
  final String? iosUnitId;

  @override
  State<EcosyBannerAdSlot> createState() => _EcosyBannerAdSlotState();
}

class _EcosyBannerAdSlotState extends State<EcosyBannerAdSlot> {
  BannerAd? _bannerAd;
  bool _loaded = false;

  bool get _isSupportedMobilePlatform {
    if (kIsWeb) return false;
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  String _resolveAdUnitId() {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return MonetizationService.resolvedIosBannerId(override: widget.iosUnitId);
    }
    return MonetizationService.resolvedAndroidBannerId(override: widget.androidUnitId);
  }

  @override
  void initState() {
    super.initState();
    _loadBannerIfSupported();
  }

  void _loadBannerIfSupported() {
    if (!_isSupportedMobilePlatform) return;
    try {
      final ad = BannerAd(
        adUnitId: _resolveAdUnitId(),
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (Ad loadedAd) {
            if (!mounted) {
              loadedAd.dispose();
              return;
            }
            setState(() {
              _loaded = true;
            });
          },
          onAdFailedToLoad: (Ad failedAd, LoadAdError error) {
            failedAd.dispose();
            if (mounted) {
              setState(() {
                _bannerAd = null;
                _loaded = false;
              });
            }
          },
        ),
      );
      _bannerAd = ad;
      ad.load();
    } on MissingPluginException {
      _bannerAd = null;
    } on PlatformException {
      _bannerAd = null;
    } catch (_) {
      _bannerAd = null;
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _bannerAd = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _bannerAd;
    if (!_loaded || ad == null) {
      return const SizedBox.shrink();
    }

    final c = context.ecosy;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(EcosySpacing.s2),
      decoration: BoxDecoration(
        color: c.bgSurfaceSubtle,
        borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
        border: Border.all(color: c.borderHairline, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(EcosyRadius.badge),
                  border: Border.all(color: c.borderStrong, width: 1),
                ),
                child: Text(
                  widget.strings.adLabel,
                  style: EcosyTypography.microLabel(
                    c,
                    color: c.textSecondary,
                    isVi: widget.strings.isVi,
                  ),
                ),
              ),
              PressableScale(
                onTap: widget.onRemoveAdsTap,
                minTouchSize: 36,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: c.bgSurface,
                    borderRadius: BorderRadius.circular(EcosyRadius.tag),
                    border: Border.all(color: c.borderHairline),
                  ),
                  child: Text(
                    widget.strings.isVi ? 'Gỡ QC · Pro' : 'No Ads · Pro',
                    style: EcosyTypography.microLabel(
                      c,
                      color: c.accentPrimary,
                      isVi: widget.strings.isVi,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: EcosySpacing.s2),
          SizedBox(
            width: ad.size.width.toDouble(),
            height: ad.size.height.toDouble(),
            child: AdWidget(ad: ad),
          ),
        ],
      ),
    );
  }
}
