/// S4 — Recurring Bills & Free-Trial Radar Screen.
///
/// Features:
/// - Monthly / Annual fixed burn summary pair (`tabularFigures`)
/// - Filter tabs: All | Free Trials | Bills
/// - Urgent Free Trials section prioritized at top (T-1 crimson / T-3 amber)
/// - Quick actions: Mark Paid (logs tx + advances due date) & Mark Cancelled
/// - Add Bill modal with searchable 20-service VN & International Catalog + Custom entry
library;

import 'package:flutter/material.dart';

import '../core/bills.dart';
import '../core/i18n.dart';
import '../core/money.dart';
import '../data/spend_repository.dart';
import '../services/monetization_service.dart';
import '../theme/ecosy_theme.dart';
import '../theme/ecosy_tokens.dart';
import '../widgets/ecosy_icons.dart';
import '../widgets/ecosy_states.dart';
import '../widgets/pressable_scale.dart';

class BillsRadarScreen extends StatefulWidget {
  const BillsRadarScreen({
    super.key,
    required this.controller,
    required this.onOpenPaywall,
  });

  final SpendController controller;
  final VoidCallback onOpenPaywall;

  @override
  State<BillsRadarScreen> createState() => _BillsRadarScreenState();
}

class _BillsRadarScreenState extends State<BillsRadarScreen> {
  int _filterIndex = 0; // 0 = All, 1 = Trials, 2 = Bills

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final s = widget.controller.strings;
    final isVi = s.isVi;
    final haptics = widget.controller.settings.hapticsEnabled;

    final allSorted = widget.controller.prioritizedActiveBills;
    final filtered = allSorted.where((b) {
      if (_filterIndex == 1) return b.isFreeTrial;
      if (_filterIndex == 2) return !b.isFreeTrial;
      return true;
    }).toList(growable: false);

    final trials = filtered.where((b) => b.isFreeTrial).toList(growable: false);
    final regularBills = filtered.where((b) => !b.isFreeTrial).toList(growable: false);
    final showAd = widget.controller.canShowAdOn(EcosyScreenSlot.s4BillsRadar);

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
          // Header + Add Pill
          Row(
            children: <Widget>[
              Expanded(
                child: Text(s.s4Title, style: EcosyTypography.screenTitle(c, isVi: isVi)),
              ),
              PressableScale(
                haptic: EcosyHapticKind.light,
                hapticsEnabled: haptics,
                minTouchSize: 48,
                onTap: () => _openAddBillSheet(context),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: c.accentPrimarySoft,
                    borderRadius: BorderRadius.circular(EcosyRadius.pill),
                    border: Border.all(color: c.accentPrimary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(EcosyIcons.plus, size: 16, color: c.accentPrimary),
                      const SizedBox(width: 6),
                      Text(
                        s.add,
                        style: EcosyTypography.bodyMedium(
                          c,
                          color: c.accentPrimary,
                          isVi: isVi,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: EcosySpacing.s4),

          // 2-Card Burn Summary Pair
          Row(
            children: <Widget>[
              Expanded(
                child: _BurnSummaryCard(
                  label: s.s4MonthlyBurn,
                  value: MoneyFormatter.format(
                    widget.controller.monthlyFixedBurnMinor,
                    widget.controller.currencyCode,
                  ),
                  valueColor: c.textPrimary,
                  isVi: isVi,
                ),
              ),
              const SizedBox(width: EcosySpacing.s3),
              Expanded(
                child: _BurnSummaryCard(
                  label: s.s4AnnualBurn,
                  value: MoneyFormatter.format(
                    widget.controller.annualFixedBurnMinor,
                    widget.controller.currencyCode,
                  ),
                  valueColor: c.semanticExpense,
                  isVi: isVi,
                ),
              ),
            ],
          ),

          const SizedBox(height: EcosySpacing.s4),

          // Filter Tabs: All | Free Trials | Bills
          Container(
            height: 44,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: c.bgSurfaceSubtle,
              borderRadius: BorderRadius.circular(EcosyRadius.pill),
            ),
            child: Row(
              children: <Widget>[
                _filterChip(c, 0, s.s4FilterAll, isVi, haptics),
                _filterChip(c, 1, s.s4FilterTrials, isVi, haptics),
                _filterChip(c, 2, s.s4FilterBills, isVi, haptics),
              ],
            ),
          ),

          const SizedBox(height: EcosySpacing.s5),

          if (filtered.isEmpty)
            EmptyStateView(
              kind: EmptyArtKind.radar,
              title: s.s4EmptyTitle,
              body: s.s4EmptyBody,
              ctaLabel: s.s4EmptyCta,
              onCtaTap: () => _openAddBillSheet(context),
              isVi: isVi,
            )
          else ...[
            if (trials.isNotEmpty) ...[
              Text(
                s.s4TrialsHeading,
                style: EcosyTypography.microLabel(c, color: c.semanticDanger, isVi: isVi),
              ),
              const SizedBox(height: EcosySpacing.s2),
              for (final bill in trials) ...[
                _BillCard(
                  bill: bill,
                  controller: widget.controller,
                  s: s,
                ),
                const SizedBox(height: EcosySpacing.s3),
              ],
              const SizedBox(height: EcosySpacing.s2),
            ],
            if (regularBills.isNotEmpty) ...[
              Text(
                s.s4BillsHeading,
                style: EcosyTypography.microLabel(c, isVi: isVi),
              ),
              const SizedBox(height: EcosySpacing.s2),
              for (final bill in regularBills) ...[
                _BillCard(
                  bill: bill,
                  controller: widget.controller,
                  s: s,
                ),
                const SizedBox(height: EcosySpacing.s3),
              ],
            ],
          ],

          if (showAd) ...[
            const SizedBox(height: EcosySpacing.s2),
            AdSlotCard(
              strings: s,
              testUnitId: MonetizationService.androidTestNativeId,
              onRemoveAdsTap: widget.onOpenPaywall,
            ),
          ],
        ],
      ),
    );
  }

  Widget _filterChip(EcosyColors c, int idx, String label, bool isVi, bool haptics) {
    final active = _filterIndex == idx;
    return Expanded(
      child: PressableScale(
        haptic: EcosyHapticKind.selection,
        hapticsEnabled: haptics,
        onTap: () => setState(() => _filterIndex = idx),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? c.bgSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(EcosyRadius.pill),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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

  void _openAddBillSheet(BuildContext context) {
    final c = context.ecosy;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(EcosyRadius.sheetTop)),
      ),
      builder: (_) => _AddBillSheet(controller: widget.controller),
    );
  }
}

class _BurnSummaryCard extends StatelessWidget {
  const _BurnSummaryCard({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.isVi,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool isVi;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    return Container(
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
          Text(label, style: EcosyTypography.microLabel(c, isVi: isVi)),
          const SizedBox(height: EcosySpacing.s2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: EcosyTypography.titleMedium(
                c,
                color: valueColor,
                tabular: true,
                isVi: isVi,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BillCard extends StatelessWidget {
  const _BillCard({
    required this.bill,
    required this.controller,
    required this.s,
  });

  final RecurringBillModel bill;
  final SpendController controller;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final daysLeft = BillEngine.daysUntilDue(bill, controller.now);
    final level = BillEngine.alertLevel(bill, controller.now);
    final haptics = controller.settings.hapticsEnabled;

    Color accentBarColor;
    Color badgeBg;
    Color badgeFg;
    switch (level) {
      case BillAlertLevel.urgentT1:
        accentBarColor = c.semanticDanger;
        badgeBg = c.bgDangerSoft;
        badgeFg = c.semanticDanger;
      case BillAlertLevel.warningT3:
        accentBarColor = c.semanticWarning;
        badgeBg = c.bgWarningSoft;
        badgeFg = c.semanticWarning;
      default:
        accentBarColor = bill.isFreeTrial ? c.semanticWarning : c.accentPrimary;
        badgeBg = c.bgSurfaceSubtle;
        badgeFg = c.textSecondary;
    }

    final cycleLabel = bill.cycle == BillCycle.yearly
        ? s.s4CycleYearly
        : (bill.cycle == BillCycle.weekly ? s.s4CycleWeekly : s.s4CycleMonthly);

    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
        border: Border.all(color: c.borderHairline),
        boxShadow: c.elevationSm,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(width: 4, color: accentBarColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(EcosySpacing.cardPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: bill.isFreeTrial ? badgeBg : c.bgSurfaceSubtle,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            EcosyIcons.fromKey(bill.iconKey),
                            size: 18,
                            color: bill.isFreeTrial ? badgeFg : c.textPrimary,
                          ),
                        ),
                        const SizedBox(width: EcosySpacing.s3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                bill.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: EcosyTypography.bodyMedium(c, isVi: s.isVi),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$cycleLabel · ${bill.nextDueDate.day}/${bill.nextDueDate.month}/${bill.nextDueDate.year}',
                                style: EcosyTypography.caption(
                                  c,
                                  color: c.textTertiary,
                                  tabular: true,
                                  isVi: s.isVi,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            Text(
                              MoneyFormatter.format(bill.amountMinor, bill.currencyCode),
                              style: EcosyTypography.amountRow(c, isVi: s.isVi),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: BorderRadius.circular(EcosyRadius.pill),
                              ),
                              child: Text(
                                s.s4Countdown(daysLeft),
                                style: EcosyTypography.microLabel(
                                  c,
                                  color: badgeFg,
                                  tabular: true,
                                  isVi: s.isVi,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: EcosySpacing.s3),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: PressableScale(
                            haptic: EcosyHapticKind.light,
                            hapticsEnabled: haptics,
                            minTouchSize: 44,
                            onTap: () async {
                              await controller.markBillPaid(bill);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(s.s4PaidToast(bill.name))),
                              );
                            },
                            child: Container(
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.accentPrimarySoft,
                                borderRadius: BorderRadius.circular(EcosyRadius.control),
                              ),
                              child: Text(
                                s.s4MarkPaid,
                                style: EcosyTypography.caption(
                                  c,
                                  color: c.accentPrimary,
                                  isVi: s.isVi,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: EcosySpacing.s2),
                        Expanded(
                          child: PressableScale(
                            haptic: EcosyHapticKind.light,
                            hapticsEnabled: haptics,
                            minTouchSize: 44,
                            onTap: () async {
                              await controller.markTrialCancelled(bill);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(s.s4CancelledToast(bill.name))),
                              );
                            },
                            child: Container(
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.bgSurfaceSubtle,
                                borderRadius: BorderRadius.circular(EcosyRadius.control),
                                border: Border.all(color: c.borderHairline),
                              ),
                              child: Text(
                                bill.isFreeTrial ? s.s4CancelTrial : s.delete,
                                style: EcosyTypography.caption(
                                  c,
                                  color: c.textSecondary,
                                  isVi: s.isVi,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddBillSheet extends StatefulWidget {
  const _AddBillSheet({required this.controller});

  final SpendController controller;

  @override
  State<_AddBillSheet> createState() => _AddBillSheetState();
}

class _AddBillSheetState extends State<_AddBillSheet> {
  int _tab = 0; // 0 = 20-Service Catalog, 1 = Custom
  String _query = '';
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _amountCtrl = TextEditingController();
  BillCycle _cycle = BillCycle.monthly;
  bool _isFreeTrial = false;
  int _dueInDays = 3;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final s = widget.controller.strings;
    final isVi = s.isVi;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final filteredCatalog = BillCatalog.items.where((item) {
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return item.nameVi.toLowerCase().contains(q) || item.nameEn.toLowerCase().contains(q);
    }).toList(growable: false);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          EcosySpacing.pageX,
          EcosySpacing.s3,
          EcosySpacing.pageX,
          bottomInset + EcosySpacing.s4,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.borderStrong,
                    borderRadius: BorderRadius.circular(EcosyRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: EcosySpacing.s3),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(s.s4AddBill, style: EcosyTypography.titleMedium(c, isVi: isVi)),
                  ),
                  PressableScale(
                    minTouchSize: 44,
                    onTap: () => Navigator.pop(context),
                    child: Icon(EcosyIcons.close, color: c.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: EcosySpacing.s3),
              Container(
                height: 44,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: c.bgSurfaceSubtle,
                  borderRadius: BorderRadius.circular(EcosyRadius.pill),
                ),
                child: Row(
                  children: <Widget>[
                    _modeBtn(c, 0, s.s4CatalogTab, isVi),
                    _modeBtn(c, 1, s.s4CustomTab, isVi),
                  ],
                ),
              ),
              const SizedBox(height: EcosySpacing.s3),

              if (_tab == 0) ...[
                TextField(
                  style: EcosyTypography.bodyMedium(c, isVi: isVi),
                  decoration: InputDecoration(
                    hintText: s.search,
                    prefixIcon: Icon(EcosyIcons.search, size: 18, color: c.textTertiary),
                    filled: true,
                    fillColor: c.bgSurfaceSubtle,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: EcosySpacing.s3),
                Expanded(
                  child: ListView.separated(
                    itemCount: filteredCatalog.length,
                    separatorBuilder: (_, _) => Divider(height: 1, color: c.borderHairline),
                    itemBuilder: (_, idx) {
                      final item = filteredCatalog[idx];
                      final minor = item.defaultAmountMinor(widget.controller.currencyCode);
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c.bgSurfaceSubtle,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(EcosyIcons.fromKey(item.iconKey), size: 18, color: c.accentPrimary),
                        ),
                        title: Text(
                          item.label(widget.controller.settings.localeCode),
                          style: EcosyTypography.bodyMedium(c, isVi: isVi),
                        ),
                        subtitle: Text(
                          item.commonFreeTrial ? s.s4FilterTrials : s.s4CycleMonthly,
                          style: EcosyTypography.caption(c, color: c.textTertiary, isVi: isVi),
                        ),
                        trailing: Text(
                          MoneyFormatter.format(minor, widget.controller.currencyCode),
                          style: EcosyTypography.amountRow(c, isVi: isVi),
                        ),
                        onTap: () async {
                          final due = widget.controller.now.add(
                            Duration(days: item.commonFreeTrial ? 2 : 7),
                          );
                          await widget.controller.addBill(
                            name: item.label(widget.controller.settings.localeCode),
                            amountMinor: minor,
                            cycle: item.cycle,
                            nextDueDate: due,
                            categoryId: item.categoryId,
                            iconKey: item.iconKey,
                            isFreeTrial: item.commonFreeTrial,
                          );
                          if (!context.mounted) return;
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
              ] else ...[
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(s.s4NameLabel, style: EcosyTypography.caption(c, isVi: isVi)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _nameCtrl,
                          style: EcosyTypography.bodyMedium(c, isVi: isVi),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: c.bgSurfaceSubtle,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: EcosySpacing.s4),
                        Text(s.s4AmountLabel, style: EcosyTypography.caption(c, isVi: isVi)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: EcosyTypography.titleMedium(c, tabular: true, isVi: isVi),
                          decoration: InputDecoration(
                            suffixText: widget.controller.currencyCode,
                            filled: true,
                            fillColor: c.bgSurfaceSubtle,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: EcosySpacing.s4),
                        Row(
                          children: <Widget>[
                            _cycleChip(c, BillCycle.monthly, s.s4CycleMonthly, isVi),
                            const SizedBox(width: EcosySpacing.s2),
                            _cycleChip(c, BillCycle.yearly, s.s4CycleYearly, isVi),
                            const SizedBox(width: EcosySpacing.s2),
                            _cycleChip(c, BillCycle.weekly, s.s4CycleWeekly, isVi),
                          ],
                        ),
                        const SizedBox(height: EcosySpacing.s3),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              '${s.s4DueInDays}: $_dueInDays',
                              style: EcosyTypography.bodyMedium(c, tabular: true, isVi: isVi),
                            ),
                            Row(
                              children: <Widget>[
                                IconButton(
                                  onPressed: _dueInDays > 1
                                      ? () => setState(() => _dueInDays -= 1)
                                      : null,
                                  icon: Icon(EcosyIcons.chevronLeft, color: c.textPrimary),
                                ),
                                IconButton(
                                  onPressed: () => setState(() => _dueInDays += 1),
                                  icon: Icon(EcosyIcons.chevronRight, color: c.textPrimary),
                                ),
                              ],
                            ),
                          ],
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _isFreeTrial,
                          title: Text(
                            s.s4FreeTrialSwitch,
                            style: EcosyTypography.bodyMedium(c, isVi: isVi),
                          ),
                          onChanged: (v) => setState(() => _isFreeTrial = v),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _error!,
                            style: EcosyTypography.caption(c, color: c.semanticDanger, isVi: isVi),
                          ),
                        ],
                        const SizedBox(height: EcosySpacing.s4),
                        PressableScale(
                          onTap: () async {
                            final name = _nameCtrl.text.trim();
                            final minor = MoneyFormatter.parseMajorInput(
                              _amountCtrl.text,
                              widget.controller.currencyCode,
                            );
                            if (name.isEmpty || minor == null || minor <= 0) {
                              setState(() => _error = s.s3ErrZero);
                              return;
                            }
                            await widget.controller.addBill(
                              name: name,
                              amountMinor: minor,
                              cycle: _cycle,
                              nextDueDate: widget.controller.now.add(Duration(days: _dueInDays)),
                              categoryId: 'cat_subs',
                              iconKey: _isFreeTrial ? 'sparkles' : 'repeat',
                              isFreeTrial: _isFreeTrial,
                            );
                            if (!context.mounted) return;
                            Navigator.pop(context);
                          },
                          child: Container(
                            width: double.infinity,
                            height: 52,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.accentPrimary,
                              borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                            ),
                            child: Text(
                              s.save,
                              style: EcosyTypography.sectionTitle(
                                c,
                                color: c.accentOnPrimary,
                                isVi: isVi,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeBtn(EcosyColors c, int idx, String label, bool isVi) {
    final active = _tab == idx;
    return Expanded(
      child: PressableScale(
        onTap: () => setState(() => _tab = idx),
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

  Widget _cycleChip(EcosyColors c, BillCycle cycle, String label, bool isVi) {
    final active = _cycle == cycle;
    return Expanded(
      child: PressableScale(
        onTap: () => setState(() => _cycle = cycle),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? c.accentPrimarySoft : c.bgSurfaceSubtle,
            borderRadius: BorderRadius.circular(EcosyRadius.control),
            border: Border.all(color: active ? c.accentPrimary : c.borderHairline),
          ),
          child: Text(
            label,
            style: EcosyTypography.caption(
              c,
              color: active ? c.accentPrimary : c.textSecondary,
              isVi: isVi,
            ),
          ),
        ),
      ),
    );
  }
}
