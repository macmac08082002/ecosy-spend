/// Universal 5-State Studio Components for Ecosy Spend:
/// 1. Minimalist 2-tone CustomPainter Vector Empty State Illustrations (0 emojis!)
/// 2. Animated 1200ms Shimmer Skeleton Cards (respecting reduced-motion)
/// 3. ErrorStateCard with deterministic Retry CTA
/// 4. Respectful AdSlotCard (Google Test Ad preview with clear AD / AdChoices badge)
library;

import 'package:flutter/material.dart';

import '../core/i18n.dart';
import '../theme/ecosy_theme.dart';
import '../theme/ecosy_tokens.dart';
import 'ecosy_icons.dart';
import 'pressable_scale.dart';

enum EmptyArtKind {
  ledger,
  radar,
  insights,
}

class EcosyEmptyIllustration extends StatelessWidget {
  const EcosyEmptyIllustration({
    super.key,
    required this.kind,
    this.size = 76,
  });

  final EmptyArtKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.ecosy;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _EmptyVectorPainter(kind: kind, colors: colors),
      ),
    );
  }
}

class _EmptyVectorPainter extends CustomPainter {
  _EmptyVectorPainter({required this.kind, required this.colors});

  final EmptyArtKind kind;
  final EcosyColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final softFill = Paint()
      ..color = colors.accentPrimarySoft
      ..style = PaintingStyle.fill;

    final strokeMain = Paint()
      ..color = colors.accentPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final strokeSubtle = Paint()
      ..color = colors.borderStrong
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    // Subtle geometric backing circle
    canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.42, softFill);

    switch (kind) {
      case EmptyArtKind.ledger:
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.24, h * 0.20, w * 0.52, h * 0.60),
          const Radius.circular(8),
        );
        canvas.drawRRect(rect, strokeMain);
        canvas.drawLine(Offset(w * 0.34, h * 0.36), Offset(w * 0.66, h * 0.36), strokeMain);
        canvas.drawLine(Offset(w * 0.34, h * 0.50), Offset(w * 0.58, h * 0.50), strokeSubtle);
        canvas.drawLine(Offset(w * 0.34, h * 0.64), Offset(w * 0.52, h * 0.64), strokeSubtle);
      case EmptyArtKind.radar:
        final center = Offset(w * 0.5, h * 0.5);
        canvas.drawCircle(center, w * 0.28, strokeMain);
        canvas.drawCircle(center, w * 0.16, strokeSubtle);
        canvas.drawLine(center, Offset(w * 0.68, h * 0.34), strokeMain);
        canvas.drawCircle(center, 2.5, Paint()..color = colors.accentPrimary);
      case EmptyArtKind.insights:
        canvas.drawLine(Offset(w * 0.22, h * 0.70), Offset(w * 0.78, h * 0.70), strokeSubtle);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.28, h * 0.48, w * 0.10, h * 0.22),
            const Radius.circular(3),
          ),
          strokeSubtle,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.45, h * 0.36, w * 0.10, h * 0.34),
            const Radius.circular(3),
          ),
          strokeMain,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.62, h * 0.26, w * 0.10, h * 0.44),
            const Radius.circular(3),
          ),
          strokeMain,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _EmptyVectorPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.colors != colors;
}

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.kind,
    required this.title,
    required this.body,
    required this.ctaLabel,
    required this.onCtaTap,
    this.isVi = true,
  });

  final EmptyArtKind kind;
  final String title;
  final String body;
  final String ctaLabel;
  final VoidCallback onCtaTap;
  final bool isVi;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
        border: Border.all(color: c.borderHairline, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          EcosyEmptyIllustration(kind: kind),
          const SizedBox(height: EcosySpacing.s4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: EcosyTypography.sectionTitle(c, isVi: isVi),
          ),
          const SizedBox(height: EcosySpacing.s2),
          Text(
            body,
            textAlign: TextAlign.center,
            style: EcosyTypography.bodyRegular(c, isVi: isVi),
          ),
          const SizedBox(height: EcosySpacing.s5),
          PressableScale(
            onTap: onCtaTap,
            minTouchSize: EcosySpacing.minTouchAndroid,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: c.accentPrimary,
                borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(EcosyIcons.plus, size: 18, color: c.accentOnPrimary),
                  const SizedBox(width: EcosySpacing.s2),
                  Flexible(
                    child: Text(
                      ctaLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: EcosyTypography.bodyMedium(
                        c,
                        color: c.accentOnPrimary,
                        isVi: isVi,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated 1200ms Shimmer Box respecting `MediaQuery.disableAnimations`.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.radius = EcosyRadius.cardSm,
  });

  final double width;
  final double height;
  final double radius;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: c.bgSurfaceSubtle,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        final color = Color.lerp(c.bgSurfaceSubtle, c.bgSurfaceHover, t);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}

class LedgerSkeletonView extends StatelessWidget {
  const LedgerSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    return Padding(
      padding: const EdgeInsets.all(EcosySpacing.pageX),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              ShimmerBox(width: 140, height: 36, radius: 999),
              ShimmerBox(width: 120, height: 36, radius: 999),
            ],
          ),
          const SizedBox(height: EcosySpacing.s5),
          Container(
            padding: const EdgeInsets.all(EcosySpacing.cardPad),
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
              border: Border.all(color: c.borderHairline),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ShimmerBox(width: 160, height: 14, radius: 6),
                SizedBox(height: 12),
                ShimmerBox(width: 220, height: 36, radius: 8),
                SizedBox(height: 16),
                ShimmerBox(width: double.infinity, height: 8, radius: 4),
                SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(child: ShimmerBox(width: double.infinity, height: 32, radius: 8)),
                    SizedBox(width: 12),
                    Expanded(child: ShimmerBox(width: double.infinity, height: 32, radius: 8)),
                    SizedBox(width: 12),
                    Expanded(child: ShimmerBox(width: double.infinity, height: 32, radius: 8)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: EcosySpacing.s5),
          for (var i = 0; i < 3; i++) ...[
            const ShimmerBox(width: double.infinity, height: 64, radius: EcosyRadius.cardSm),
            const SizedBox(height: EcosySpacing.s3),
          ],
        ],
      ),
    );
  }
}

class ErrorStateCard extends StatelessWidget {
  const ErrorStateCard({
    super.key,
    required this.title,
    required this.body,
    required this.retryLabel,
    required this.onRetry,
    this.isVi = true,
  });

  final String title;
  final String body;
  final String retryLabel;
  final VoidCallback onRetry;
  final bool isVi;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(EcosySpacing.pageX),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(EcosySpacing.cardPadLg),
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
            border: Border.all(color: c.semanticDanger.withValues(alpha: 0.35)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: c.bgDangerSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(EcosyIcons.alertCircle, color: c.semanticDanger, size: 24),
              ),
              const SizedBox(height: EcosySpacing.s4),
              Text(
                title,
                textAlign: TextAlign.center,
                style: EcosyTypography.sectionTitle(c, isVi: isVi),
              ),
              const SizedBox(height: EcosySpacing.s2),
              Text(
                body,
                textAlign: TextAlign.center,
                style: EcosyTypography.bodyRegular(c, isVi: isVi),
              ),
              const SizedBox(height: EcosySpacing.s5),
              PressableScale(
                onTap: onRetry,
                minTouchSize: EcosySpacing.minTouchAndroid,
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: c.accentPrimary,
                    borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(EcosyIcons.refresh, size: 18, color: c.accentOnPrimary),
                      const SizedBox(width: EcosySpacing.s2),
                      Text(
                        retryLabel,
                        style: EcosyTypography.bodyMedium(
                          c,
                          color: c.accentOnPrimary,
                          isVi: isVi,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Respectful Google Test Ad Container (always clearly separated & labelled `AD`).
class AdSlotCard extends StatelessWidget {
  const AdSlotCard({
    super.key,
    required this.strings,
    required this.testUnitId,
    required this.onRemoveAdsTap,
  });

  final AppStrings strings;
  final String testUnitId;
  final VoidCallback onRemoveAdsTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(EcosySpacing.s3),
      decoration: BoxDecoration(
        color: c.bgSurfaceSubtle,
        borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
        border: Border.all(color: c.borderHairline, width: 1),
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(EcosyRadius.badge),
              border: Border.all(color: c.borderStrong, width: 1),
            ),
            child: Text(
              strings.adLabel,
              style: EcosyTypography.microLabel(c, color: c.textSecondary, isVi: strings.isVi),
            ),
          ),
          const SizedBox(width: EcosySpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.adPreviewTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: EcosyTypography.caption(c, color: c.textPrimary, isVi: strings.isVi),
                ),
                const SizedBox(height: 2),
                Text(
                  '${strings.adChoices} · $testUnitId',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: EcosyTypography.microLabel(c, color: c.textTertiary, isVi: strings.isVi),
                ),
              ],
            ),
          ),
          const SizedBox(width: EcosySpacing.s2),
          PressableScale(
            onTap: onRemoveAdsTap,
            minTouchSize: 44,
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(EcosyRadius.tag),
                border: Border.all(color: c.borderHairline),
              ),
              child: Text(
                'Pro',
                style: EcosyTypography.caption(c, color: c.accentPrimary, isVi: strings.isVi),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
