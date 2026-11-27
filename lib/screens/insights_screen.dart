/// S5 — Insights & Category Budgets Screen.
///
/// Features:
/// - Period Switcher (`Week | Month | Year`)
/// - Flat Vector Donut Chart (`CategoryDonutChart`) + Top 5 Legend (`tabularFigures`)
/// - Interactive 6-Month Bar Chart (`SixMonthBarChart`)
/// - Category Budget Envelopes with 80% Amber / 100% Crimson badges & tap-to-edit limit
/// - Export CSV (UTF-8 BOM + Formula Guard) & Free JSON Backup
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/money.dart';
import '../data/models.dart';
import '../data/spend_repository.dart';
import '../services/monetization_service.dart';
import '../theme/ecosy_theme.dart';
import '../theme/ecosy_tokens.dart';
import '../widgets/charts.dart';
import '../widgets/ecosy_icons.dart';
import '../widgets/ecosy_states.dart';
import '../widgets/pressable_scale.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({
    super.key,
    required this.controller,
    required this.onOpenQuickLog,
    required this.onOpenPaywall,
  });

  final SpendController controller;
  final VoidCallback onOpenQuickLog;
  final VoidCallback onOpenPaywall;

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  String _period = 'month'; // week | month | year

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final s = widget.controller.strings;
    final isVi = s.isVi;
    final haptics = widget.controller.settings.hapticsEnabled;

    final byCat = widget.controller.expenseByCategoryForPeriod(_period);
    final totalMinor = byCat.values.fold<int>(0, (sum, v) => sum + v);
    final catsById = widget.controller.categoriesById;

    final sortedEntries = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final slices = <DonutSlice>[];
    for (var i = 0; i < sortedEntries.length; i++) {
      final entry = sortedEntries[i];
      final cat = catsById[entry.key];
      slices.add(
        DonutSlice(
          id: entry.key,
          label: cat?.label(widget.controller.settings.localeCode) ?? entry.key,
          amountMinor: entry.value,
          color: c.chartColorAt(cat?.colorIndex ?? i),
        ),
      );
    }

    final expenseCategories = widget.controller.categoriesForType(TxType.expense);
    final monthByCat = widget.controller.expenseByCategoryForPeriod('month');
    final showAd = widget.controller.canShowAdOn(EcosyScreenSlot.s5Insights);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          EcosySpacing.pageX,
          EcosySpacing.s3,
          EcosySpacing.pageX,
          96,
        ),
        children: <Widget>[
          Text(s.s5Title, style: EcosyTypography.screenTitle(c, isVi: isVi)),
          const SizedBox(height: EcosySpacing.s4),

          // Period Switcher
          Container(
            height: 44,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: c.bgSurfaceSubtle,
              borderRadius: BorderRadius.circular(EcosyRadius.pill),
            ),
            child: Row(
              children: <Widget>[
                _periodChip(c, 'week', s.s5Week, isVi, haptics),
                _periodChip(c, 'month', s.s5Month, isVi, haptics),
                _periodChip(c, 'year', s.s5Year, isVi, haptics),
              ],
            ),
          ),

          const SizedBox(height: EcosySpacing.s5),

          if (totalMinor == 0)
            EmptyStateView(
              kind: EmptyArtKind.insights,
              title: s.s5EmptyTitle,
              body: s.s5EmptyBody,
              ctaLabel: s.s2EmptyCta,
              onCtaTap: widget.onOpenQuickLog,
              isVi: isVi,
            )
          else ...[
            // Card 1: Flat Vector Donut Chart + Top 5 Legend
            Container(
              padding: const EdgeInsets.all(EcosySpacing.cardPad),
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
                border: Border.all(color: c.borderHairline),
                boxShadow: c.elevationSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(s.s5DonutTitle, style: EcosyTypography.sectionTitle(c, isVi: isVi)),
                  const SizedBox(height: EcosySpacing.s4),
                  Center(
                    child: CategoryDonutChart(
                      slices: slices,
                      totalMinor: totalMinor,
                      currencyCode: widget.controller.currencyCode,
                      centerLabel: s.s5TotalSpend,
                      isVi: isVi,
                    ),
                  ),
                  const SizedBox(height: EcosySpacing.s4),
                  for (final slice in slices.take(5)) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: slice.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: EcosySpacing.s2),
                          Expanded(
                            child: Text(
                              slice.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: EcosyTypography.bodyMedium(c, isVi: isVi),
                            ),
                          ),
                          Text(
                            MoneyFormatter.format(
                              slice.amountMinor,
                              widget.controller.currencyCode,
                            ),
                            style: EcosyTypography.amountRow(c, isVi: isVi),
                          ),
                          const SizedBox(width: EcosySpacing.s2),
                          SizedBox(
                            width: 40,
                            child: Text(
                              '${MoneyMath.percentageWhole(slice.amountMinor, totalMinor)}%',
                              textAlign: TextAlign.right,
                              style: EcosyTypography.caption(
                                c,
                                color: c.textTertiary,
                                tabular: true,
                                isVi: isVi,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: EcosySpacing.s4),

            // Card 2: 6-Month Bar Trend
            Container(
              padding: const EdgeInsets.all(EcosySpacing.cardPad),
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
                border: Border.all(color: c.borderHairline),
                boxShadow: c.elevationSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(s.s5TrendTitle, style: EcosyTypography.sectionTitle(c, isVi: isVi)),
                  const SizedBox(height: EcosySpacing.s3),
                  SixMonthBarChart(
                    buckets: widget.controller.sixMonthTrendBuckets(),
                    currencyCode: widget.controller.currencyCode,
                    isVi: isVi,
                    hapticsEnabled: haptics,
                  ),
                ],
              ),
            ),
          ],

          if (showAd) ...[
            const SizedBox(height: EcosySpacing.s4),
            AdSlotCard(
              strings: s,
              testUnitId: MonetizationService.androidTestNativeId,
              onRemoveAdsTap: widget.onOpenPaywall,
            ),
          ],

          const SizedBox(height: EcosySpacing.s4),

          // Card 3: Category Budget Envelopes (80% / 100% warnings)
          Container(
            padding: const EdgeInsets.all(EcosySpacing.cardPad),
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
              border: Border.all(color: c.borderHairline),
              boxShadow: c.elevationSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(s.s5BudgetsTitle, style: EcosyTypography.sectionTitle(c, isVi: isVi)),
                const SizedBox(height: EcosySpacing.s3),
                for (final cat in expenseCategories.take(6)) ...[
                  _CategoryBudgetRow(
                    category: cat,
                    spentMinor: monthByCat[cat.id] ?? 0,
                    controller: widget.controller,
                    onTap: () => _editCategoryLimitDialog(context, cat),
                  ),
                  const SizedBox(height: EcosySpacing.s3),
                ],
              ],
            ),
          ),

          const SizedBox(height: EcosySpacing.s4),

          // Export Action Bar (CSV & JSON)
          Row(
            children: <Widget>[
              Expanded(
                child: PressableScale(
                  haptic: EcosyHapticKind.light,
                  hapticsEnabled: haptics,
                  minTouchSize: 48,
                  onTap: () => _handleCsvExport(context),
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.accentPrimary,
                      borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(EcosyIcons.fileSpreadsheet, size: 18, color: c.accentOnPrimary),
                        const SizedBox(width: 8),
                        Text(
                          s.s5ExportCsv,
                          style: EcosyTypography.caption(
                            c,
                            color: c.accentOnPrimary,
                            isVi: isVi,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: EcosySpacing.s3),
              Expanded(
                child: PressableScale(
                  haptic: EcosyHapticKind.light,
                  hapticsEnabled: haptics,
                  minTouchSize: 48,
                  onTap: () => _showExportPreview(
                    context,
                    title: s.s5BackupJson,
                    content: widget.controller.exportBackupJsonString(),
                  ),
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.bgSurface,
                      borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                      border: Border.all(color: c.borderStrong),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(EcosyIcons.download, size: 18, color: c.textPrimary),
                        const SizedBox(width: 8),
                        Text(
                          s.s5BackupJson,
                          style: EcosyTypography.caption(
                            c,
                            color: c.textPrimary,
                            isVi: isVi,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _periodChip(
    EcosyColors c,
    String key,
    String label,
    bool isVi,
    bool haptics,
  ) {
    final active = _period == key;
    return Expanded(
      child: PressableScale(
        haptic: EcosyHapticKind.selection,
        hapticsEnabled: haptics,
        onTap: () => setState(() => _period = key),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? c.bgSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(EcosyRadius.pill),
          ),
          child: Text(
            label,
            style: EcosyTypography.caption(
              c,
              color: active ? c.textPrimary : c.textSecondary,
              isVi: isVi,
            ),
          ),
        ),
      ),
    );
  }

  void _handleCsvExport(BuildContext context) {
    final s = widget.controller.strings;
    if (widget.controller.isCsvExportUnlocked) {
      _showExportPreview(
        context,
        title: s.s5ExportCsv,
        content: widget.controller.exportCsvString(),
      );
      return;
    }

    final c = context.ecosy;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.bgSurface,
        title: Text(s.s5RewardedTitle, style: EcosyTypography.sectionTitle(c, isVi: s.isVi)),
        content: Text(s.s5RewardedBody, style: EcosyTypography.bodyRegular(c, isVi: s.isVi)),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              widget.onOpenPaywall();
            },
            child: Text(s.s5GoPro),
          ),
          FilledButton(
            onPressed: () async {
              await widget.controller.grantRewardedExport24h();
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (!context.mounted) return;
              _showExportPreview(
                context,
                title: s.s5ExportCsv,
                content: widget.controller.exportCsvString(),
              );
            },
            child: Text(s.s5WatchRewarded),
          ),
        ],
      ),
    );
  }

  void _showExportPreview(
    BuildContext context, {
    required String title,
    required String content,
  }) {
    final c = context.ecosy;
    final s = widget.controller.strings;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(EcosyRadius.sheetTop)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(EcosySpacing.pageX),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(title, style: EcosyTypography.sectionTitle(c, isVi: s.isVi)),
                  ),
                  TextButton(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: content));
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                    },
                    child: Text(s.isVi ? 'Sao chép' : 'Copy'),
                  ),
                ],
              ),
              const SizedBox(height: EcosySpacing.s2),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 240),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.bgSurfaceSubtle,
                  borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    content,
                    style: EcosyTypography.caption(c, color: c.textPrimary, tabular: true),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editCategoryLimitDialog(BuildContext context, CategoryModel cat) {
    final c = context.ecosy;
    final s = widget.controller.strings;
    final ctrl = TextEditingController(
      text: cat.monthlyLimitMinor > 0
          ? MoneyFormatter.format(
              cat.monthlyLimitMinor,
              widget.controller.currencyCode,
              showSymbol: false,
            )
          : '',
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.bgSurface,
        title: Text(
          '${s.s5SetLimit}: ${cat.label(widget.controller.settings.localeCode)}',
          style: EcosyTypography.sectionTitle(c, isVi: s.isVi),
        ),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: EcosyTypography.titleMedium(c, tabular: true, isVi: s.isVi),
          decoration: InputDecoration(
            suffixText: widget.controller.currencyCode,
            hintText: '0',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () async {
              final minor = MoneyFormatter.parseMajorInput(
                    ctrl.text,
                    widget.controller.currencyCode,
                  ) ??
                  0;
              await widget.controller.updateCategoryLimit(cat.id, minor);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
  }
}

class _CategoryBudgetRow extends StatelessWidget {
  const _CategoryBudgetRow({
    required this.category,
    required this.spentMinor,
    required this.controller,
    required this.onTap,
  });

  final CategoryModel category;
  final int spentMinor;
  final SpendController controller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final s = controller.strings;
    final limit = category.monthlyLimitMinor;
    final pct = limit > 0 ? MoneyMath.percentageWhole(spentMinor, limit) : 0;
    final progress = limit > 0 ? (spentMinor / limit).clamp(0.0, 1.0) : 0.0;

    Color barColor = c.accentPrimary;
    String? badgeLabel;
    Color? badgeBg;
    Color? badgeFg;

    if (limit > 0 && pct >= 100) {
      barColor = c.semanticDanger;
      badgeLabel = '${s.s5OverLimit} $pct%';
      badgeBg = c.bgDangerSoft;
      badgeFg = c.semanticDanger;
    } else if (limit > 0 && pct >= 80) {
      barColor = c.semanticWarning;
      badgeLabel = '${s.s5NearLimit} $pct%';
      badgeBg = c.bgWarningSoft;
      badgeFg = c.semanticWarning;
    }

    return PressableScale(
      haptic: EcosyHapticKind.selection,
      hapticsEnabled: controller.settings.hapticsEnabled,
      minTouchSize: 48,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                EcosyIcons.fromKey(category.iconKey),
                size: 16,
                color: c.textSecondary,
              ),
              const SizedBox(width: EcosySpacing.s2),
              Expanded(
                child: Text(
                  category.label(controller.settings.localeCode),
                  style: EcosyTypography.bodyMedium(c, isVi: s.isVi),
                ),
              ),
              if (badgeLabel != null)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(EcosyRadius.pill),
                  ),
                  child: Text(
                    badgeLabel,
                    style: EcosyTypography.microLabel(
                      c,
                      color: badgeFg,
                      tabular: true,
                      isVi: s.isVi,
                    ),
                  ),
                ),
              Text(
                limit > 0
                    ? '${MoneyFormatter.format(spentMinor, controller.currencyCode)} / ${MoneyFormatter.format(limit, controller.currencyCode)}'
                    : s.s5SetLimit,
                style: EcosyTypography.caption(
                  c,
                  color: limit > 0 ? c.textSecondary : c.accentPrimary,
                  tabular: true,
                  isVi: s.isVi,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(EcosyRadius.pill),
            child: LinearProgressIndicator(
              value: limit > 0 ? progress : 0.0,
              minHeight: 6,
              backgroundColor: c.bgSurfaceSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }
}
