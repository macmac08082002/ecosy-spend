/// 120fps Flat Vector Financial Charts for Ecosy Spend (S5 Insights):
/// - `CategoryDonutChart`: Clean 14px-stroke flat vector donut (0 3D slop).
/// - `SixMonthBarChart`: Interactive 6-month trend bars with current-month accent.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/money.dart';
import '../data/spend_repository.dart';
import '../theme/ecosy_theme.dart';
import '../theme/ecosy_tokens.dart';
import 'pressable_scale.dart';

class DonutSlice {
  const DonutSlice({
    required this.id,
    required this.label,
    required this.amountMinor,
    required this.color,
  });

  final String id;
  final String label;
  final int amountMinor;
  final Color color;
}

class CategoryDonutChart extends StatelessWidget {
  const CategoryDonutChart({
    super.key,
    required this.slices,
    required this.totalMinor,
    required this.currencyCode,
    required this.centerLabel,
    this.isVi = true,
  });

  final List<DonutSlice> slices;
  final int totalMinor;
  final String currencyCode;
  final String centerLabel;
  final bool isVi;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    return SizedBox(
      width: 184,
      height: 184,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          CustomPaint(
            size: const Size(184, 184),
            painter: _DonutPainter(
              slices: slices,
              totalMinor: totalMinor,
              trackColor: c.bgSurfaceSubtle,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  centerLabel,
                  style: EcosyTypography.microLabel(c, color: c.textTertiary, isVi: isVi),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    MoneyFormatter.format(totalMinor, currencyCode),
                    style: EcosyTypography.titleMedium(
                      c,
                      tabular: true,
                      isVi: isVi,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.slices,
    required this.totalMinor,
    required this.trackColor,
  });

  final List<DonutSlice> slices;
  final int totalMinor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 14.0;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);

    if (totalMinor <= 0 || slices.isEmpty) return;

    var startAngle = -math.pi / 2;
    final gapRadians = slices.length > 1 ? 0.04 : 0.0;

    for (final slice in slices) {
      if (slice.amountMinor <= 0) continue;
      final fraction = slice.amountMinor / totalMinor;
      final sweep = math.max(0.02, (fraction * math.pi * 2) - gapRadians);
      final paint = Paint()
        ..color = slice.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += fraction * math.pi * 2;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.totalMinor != totalMinor ||
      oldDelegate.slices.length != slices.length ||
      oldDelegate.trackColor != trackColor;
}

class SixMonthBarChart extends StatefulWidget {
  const SixMonthBarChart({
    super.key,
    required this.buckets,
    required this.currencyCode,
    this.isVi = true,
    this.hapticsEnabled = true,
  });

  final List<MonthlySpendBucket> buckets;
  final String currencyCode;
  final bool isVi;
  final bool hapticsEnabled;

  @override
  State<SixMonthBarChart> createState() => _SixMonthBarChartState();
}

class _SixMonthBarChartState extends State<SixMonthBarChart> {
  int _selectedIndex = 5;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    if (widget.buckets.isEmpty) return const SizedBox.shrink();
    final safeIdx = _selectedIndex.clamp(0, widget.buckets.length - 1);
    final selected = widget.buckets[safeIdx];

    var maxMinor = 0;
    for (final b in widget.buckets) {
      if (b.expenseMinor > maxMinor) maxMinor = b.expenseMinor;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              widget.isVi ? 'Tháng ${selected.month}/${selected.year}' : '${selected.month}/${selected.year}',
              style: EcosyTypography.caption(c, color: c.textSecondary, tabular: true, isVi: widget.isVi),
            ),
            Text(
              MoneyFormatter.format(selected.expenseMinor, widget.currencyCode),
              style: EcosyTypography.amountRow(c, color: c.accentPrimary, isVi: widget.isVi),
            ),
          ],
        ),
        const SizedBox(height: EcosySpacing.s4),
        SizedBox(
          height: 132,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List<Widget>.generate(widget.buckets.length, (i) {
              final b = widget.buckets[i];
              final isSelected = i == safeIdx;
              final isCurrent = i == widget.buckets.length - 1;
              final ratio = maxMinor > 0 ? (b.expenseMinor / maxMinor) : 0.0;
              final barHeight = 12.0 + (ratio * 84.0);

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: PressableScale(
                    haptic: EcosyHapticKind.selection,
                    hapticsEnabled: widget.hapticsEnabled,
                    onTap: () => setState(() => _selectedIndex = i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          height: barHeight,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? c.accentPrimary
                                : (isCurrent
                                    ? c.accentPrimary.withValues(alpha: 0.55)
                                    : c.bgSurfaceSubtle),
                            borderRadius: BorderRadius.circular(6),
                            border: isSelected
                                ? null
                                : Border.all(color: c.borderHairline, width: 1),
                          ),
                        ),
                        const SizedBox(height: EcosySpacing.s2),
                        Text(
                          'T${b.month}',
                          style: EcosyTypography.microLabel(
                            c,
                            color: isSelected ? c.textPrimary : c.textTertiary,
                            tabular: true,
                            isVi: widget.isVi,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
