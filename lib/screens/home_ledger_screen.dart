/// S2 — Home / Today Ledger Screen.
///
/// Features:
/// - Month switcher + Wallet filter pill (`48dp` targets)
/// - Hero Safe-to-Spend Card (`displayHero` tabular-nums, Daily Pace, 3-col Income/Expense/Net)
/// - Conditional Amber/Crimson Upcoming Bill & Free-Trial Alert Strip
/// - Grouped Transaction Timeline (`Dismissible` Swipe-to-Delete + Undo SnackBar)
/// - Respectful Test Ad slot strictly gated (0 ads Day 0 / < 3 transactions / Pro)
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/bills.dart';
import '../core/i18n.dart';
import '../core/money.dart';
import '../data/models.dart';
import '../data/spend_repository.dart';
import '../services/monetization_service.dart';
import '../theme/ecosy_theme.dart';
import '../theme/ecosy_tokens.dart';
import '../widgets/ecosy_icons.dart';
import '../widgets/ecosy_states.dart';
import '../widgets/pressable_scale.dart';

class HomeLedgerScreen extends StatelessWidget {
  const HomeLedgerScreen({
    super.key,
    required this.controller,
    required this.onOpenQuickLog,
    required this.onOpenPaywall,
  });

  final SpendController controller;
  final VoidCallback onOpenQuickLog;
  final VoidCallback onOpenPaywall;

  @override
  Widget build(BuildContext context) {
    final s = controller.strings;
    final isVi = s.isVi;
    final haptics = controller.settings.hapticsEnabled;

    if (controller.isLoading) {
      return const SafeArea(child: LedgerSkeletonView());
    }

    if (controller.errorMessage != null) {
      return SafeArea(
        child: ErrorStateCard(
          title: s.errLoadTitle,
          body: s.errLoadBody,
          retryLabel: s.retry,
          onRetry: controller.initialize,
          isVi: isVi,
        ),
      );
    }

    final txs = controller.monthTransactions;
    final grouped = _groupByDate(txs);
    final urgentBill = controller.urgentUpcomingBill;
    final showBanner = controller.canShowAdOn(EcosyScreenSlot.s2HomeLedger);

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: <Widget>[
          // Top Utility Bar: Month Switcher + Wallet Pill
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                EcosySpacing.pageX,
                EcosySpacing.s3,
                EcosySpacing.pageX,
                EcosySpacing.s4,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(
                    child: _MonthSwitcherPill(
                      label: s.formatMonthYear(
                        controller.selectedMonth.year,
                        controller.selectedMonth.month,
                      ),
                      hapticsEnabled: haptics,
                      isVi: isVi,
                      onPrev: () => controller.shiftMonth(-1),
                      onNext: () => controller.shiftMonth(1),
                    ),
                  ),
                  const SizedBox(width: EcosySpacing.s2),
                  Flexible(
                    child: _WalletFilterPill(
                      controller: controller,
                      s: s,
                      hapticsEnabled: haptics,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Hero Safe-to-Spend Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: EcosySpacing.pageX),
              child: _HeroSafeToSpendCard(controller: controller, s: s),
            ),
          ),

          // Conditional Urgent Bill / Free-Trial Alert Strip
          if (urgentBill != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  EcosySpacing.pageX,
                  EcosySpacing.s4,
                  EcosySpacing.pageX,
                  0,
                ),
                child: _UpcomingBillStrip(
                  bill: urgentBill,
                  daysLeft: BillEngine.daysUntilDue(urgentBill, controller.now),
                  s: s,
                  hapticsEnabled: haptics,
                  onTap: () => controller.setActiveTab(1),
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: EcosySpacing.s5)),

          // Empty State or Grouped Timeline
          if (grouped.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: EcosySpacing.pageX),
                child: EmptyStateView(
                  kind: EmptyArtKind.ledger,
                  title: s.s2EmptyTitle,
                  body: s.s2EmptyBody,
                  ctaLabel: s.s2EmptyCta,
                  onCtaTap: onOpenQuickLog,
                  isVi: isVi,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: EcosySpacing.pageX),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final group = grouped[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: EcosySpacing.s4),
                      child: _DayTransactionGroup(
                        group: group,
                        controller: controller,
                        s: s,
                      ),
                    );
                  },
                  childCount: grouped.length,
                ),
              ),
            ),

          // Gated AdMob Adaptive Banner Slot (0 ads Day 0 & Pro)
          if (showBanner)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  EcosySpacing.pageX,
                  EcosySpacing.s2,
                  EcosySpacing.pageX,
                  EcosySpacing.s4,
                ),
                child: AdSlotCard(
                  strings: s,
                  testUnitId: MonetizationService.androidTestBannerId,
                  onRemoveAdsTap: onOpenPaywall,
                ),
              ),
            ),

          // Breathing room (compact when Empty State hides FAB, 96dp when FAB is active)
          SliverToBoxAdapter(child: SizedBox(height: grouped.isEmpty ? 32 : 96)),
        ],
      ),
    );
  }

  List<_TxDayGroup> _groupByDate(List<TransactionModel> txs) {
    final map = <DateTime, List<TransactionModel>>{};
    for (final tx in txs) {
      final key = DateTime(tx.occurredAt.year, tx.occurredAt.month, tx.occurredAt.day);
      map.putIfAbsent(key, () => <TransactionModel>[]).add(tx);
    }
    final dates = map.keys.toList()..sort((a, b) => b.compareTo(a));
    return dates
        .map((d) => _TxDayGroup(date: d, items: map[d]!))
        .toList(growable: false);
  }
}

class _MonthSwitcherPill extends StatelessWidget {
  const _MonthSwitcherPill({
    required this.label,
    required this.hapticsEnabled,
    required this.isVi,
    required this.onPrev,
    required this.onNext,
  });

  final String label;
  final bool hapticsEnabled;
  final bool isVi;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(EcosyRadius.pill),
        border: Border.all(color: c.borderHairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          PressableScale(
            haptic: EcosyHapticKind.selection,
            hapticsEnabled: hapticsEnabled,
            minTouchSize: 40,
            onTap: onPrev,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Icon(EcosyIcons.chevronLeft, size: 18, color: c.textSecondary),
            ),
          ),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EcosyTypography.caption(c, color: c.textPrimary, tabular: true, isVi: isVi),
            ),
          ),
          PressableScale(
            haptic: EcosyHapticKind.selection,
            hapticsEnabled: hapticsEnabled,
            minTouchSize: 40,
            onTap: onNext,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Icon(EcosyIcons.chevronRight, size: 18, color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletFilterPill extends StatelessWidget {
  const _WalletFilterPill({
    required this.controller,
    required this.s,
    required this.hapticsEnabled,
  });

  final SpendController controller;
  final AppStrings s;
  final bool hapticsEnabled;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final activeWallet = controller.selectedWalletId == null
        ? null
        : controller.walletsById[controller.selectedWalletId!];
    final label = activeWallet == null
        ? '${s.s2AllWallets} · ${controller.currencyCode}'
        : '${activeWallet.name} · ${activeWallet.currencyCode}';

    return PressableScale(
      haptic: EcosyHapticKind.selection,
      hapticsEnabled: hapticsEnabled,
      minTouchSize: 48,
      onTap: () => _showWalletPicker(context),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(EcosyRadius.pill),
          border: Border.all(color: c.borderHairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(EcosyIcons.wallet, size: 16, color: c.accentPrimary),
            const SizedBox(width: EcosySpacing.s2),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: EcosyTypography.caption(c, color: c.textPrimary, isVi: s.isVi),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showWalletPicker(BuildContext context) {
    final c = context.ecosy;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(EcosyRadius.sheetTop)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(EcosySpacing.pageX),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(s.s2AllWallets, style: EcosyTypography.sectionTitle(c, isVi: s.isVi)),
                const SizedBox(height: EcosySpacing.s3),
                _walletOptionTile(
                  ctx,
                  c,
                  title: s.s2AllWallets,
                  selected: controller.selectedWalletId == null,
                  onTap: () {
                    controller.setSelectedWallet(null);
                    Navigator.pop(ctx);
                  },
                ),
                for (final w in controller.wallets)
                  _walletOptionTile(
                    ctx,
                    c,
                    title: '${w.name} (${w.currencyCode})',
                    selected: controller.selectedWalletId == w.id,
                    onTap: () {
                      controller.setSelectedWallet(w.id);
                      Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _walletOptionTile(
    BuildContext context,
    EcosyColors c, {
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      minVerticalPadding: 12,
      leading: Icon(EcosyIcons.wallet, color: selected ? c.accentPrimary : c.textSecondary),
      title: Text(title, style: EcosyTypography.bodyMedium(c, isVi: s.isVi)),
      trailing: selected ? Icon(EcosyIcons.check, color: c.accentPrimary) : null,
      onTap: onTap,
    );
  }
}

class _HeroSafeToSpendCard extends StatelessWidget {
  const _HeroSafeToSpendCard({
    required this.controller,
    required this.s,
  });

  final SpendController controller;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final remaining = controller.monthRemainingBudgetMinor;
    final isOver = remaining < 0;
    final usedBps = controller.budgetUsedBps;
    final progress = (usedBps / 10000.0).clamp(0.0, 1.0);

    final Color barColor;
    if (usedBps >= 10000) {
      barColor = c.semanticDanger;
    } else if (usedBps >= 8000) {
      barColor = c.semanticWarning;
    } else {
      barColor = c.accentPrimary;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(EcosySpacing.cardPad),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
        border: Border.all(color: c.borderHairline, width: 1),
        boxShadow: c.elevationMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  isOver ? s.s2OverBudget : s.s2SafeToSpend,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: EcosyTypography.microLabel(
                    c,
                    color: isOver ? c.semanticDanger : c.textTertiary,
                    isVi: s.isVi,
                  ),
                ),
              ),
              const SizedBox(width: EcosySpacing.s2),
              Text(
                s.s2DaysLeft(controller.daysRemainingInSelectedMonth),
                style: EcosyTypography.caption(
                  c,
                  color: c.textSecondary,
                  tabular: true,
                  isVi: s.isVi,
                ),
              ),
            ],
          ),
          const SizedBox(height: EcosySpacing.s2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              MoneyFormatter.format(remaining, controller.currencyCode),
              style: EcosyTypography.displayHero(
                c,
                color: isOver ? c.semanticDanger : c.textPrimary,
                isVi: s.isVi,
              ),
            ),
          ),
          const SizedBox(height: EcosySpacing.s3),
          ClipRRect(
            borderRadius: BorderRadius.circular(EcosyRadius.pill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: c.bgSurfaceSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: EcosySpacing.s2),
          Text(
            isOver
                ? s.s2DailyExceeded
                : s.s2DailyPace(
                    MoneyFormatter.format(
                      controller.dailySafeSpendMinor,
                      controller.currencyCode,
                    ),
                  ),
            style: EcosyTypography.caption(
              c,
              color: isOver ? c.semanticDanger : c.accentPrimary,
              tabular: true,
              isVi: s.isVi,
            ),
          ),
          const SizedBox(height: EcosySpacing.s4),
          Container(
            padding: const EdgeInsets.only(top: EcosySpacing.s3),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.borderHairline)),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _MetricColumn(
                    label: s.s2Income,
                    value: MoneyFormatter.format(
                      controller.monthIncomeMinor,
                      controller.currencyCode,
                    ),
                    valueColor: c.semanticIncome,
                    isVi: s.isVi,
                  ),
                ),
                Container(width: 1, height: 32, color: c.borderHairline),
                Expanded(
                  child: _MetricColumn(
                    label: s.s2Expense,
                    value: MoneyFormatter.format(
                      controller.monthExpenseMinor,
                      controller.currencyCode,
                    ),
                    valueColor: c.semanticExpense,
                    isVi: s.isVi,
                  ),
                ),
                Container(width: 1, height: 32, color: c.borderHairline),
                Expanded(
                  child: _MetricColumn(
                    label: s.s2Net,
                    value: MoneyFormatter.format(
                      controller.monthNetMinor,
                      controller.currencyCode,
                      signed: true,
                    ),
                    valueColor: c.textPrimary,
                    isVi: s.isVi,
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

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: EcosyTypography.microLabel(c, isVi: isVi)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: EcosyTypography.amountRow(c, color: valueColor, isVi: isVi),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingBillStrip extends StatelessWidget {
  const _UpcomingBillStrip({
    required this.bill,
    required this.daysLeft,
    required this.s,
    required this.hapticsEnabled,
    required this.onTap,
  });

  final RecurringBillModel bill;
  final int daysLeft;
  final AppStrings s;
  final bool hapticsEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final urgent = daysLeft <= 1;
    final bg = urgent ? c.bgDangerSoft : c.bgWarningSoft;
    final fg = urgent ? c.semanticDanger : c.semanticWarning;

    return PressableScale(
      haptic: EcosyHapticKind.light,
      hapticsEnabled: hapticsEnabled,
      minTouchSize: 48,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
          border: Border.all(color: fg.withValues(alpha: 0.28)),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 4,
              height: 48,
              decoration: BoxDecoration(
                color: fg,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(EcosyRadius.cardSm),
                ),
              ),
            ),
            const SizedBox(width: EcosySpacing.s3),
            Icon(
              bill.isFreeTrial ? EcosyIcons.hourglass : EcosyIcons.bellRing,
              size: 18,
              color: fg,
            ),
            const SizedBox(width: EcosySpacing.s2),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  s.s2AlertStrip(
                    bill.name,
                    daysLeft,
                    MoneyFormatter.format(bill.amountMinor, bill.currencyCode),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: EcosyTypography.caption(
                    c,
                    color: fg,
                    tabular: true,
                    isVi: s.isVi,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Icon(EcosyIcons.chevronRight, size: 16, color: fg),
            ),
          ],
        ),
      ),
    );
  }
}

class _TxDayGroup {
  const _TxDayGroup({required this.date, required this.items});
  final DateTime date;
  final List<TransactionModel> items;

  int get expenseTotalMinor => items
      .where((t) => t.type == TxType.expense)
      .fold<int>(0, (sum, t) => sum + t.amountMinor);
}

class _DayTransactionGroup extends StatelessWidget {
  const _DayTransactionGroup({
    required this.group,
    required this.controller,
    required this.s,
  });

  final _TxDayGroup group;
  final SpendController controller;
  final AppStrings s;

  String _dateHeaderLabel() {
    final now = controller.now;
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    if (group.date == today) return s.s2Today;
    if (group.date == yesterday) return s.s2Yesterday;
    return '${group.date.day.toString().padLeft(2, '0')}/'
        '${group.date.month.toString().padLeft(2, '0')}/${group.date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final cats = controller.categoriesById;
    final wallets = controller.walletsById;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: EcosySpacing.s2, left: 4, right: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                _dateHeaderLabel(),
                style: EcosyTypography.microLabel(c, tabular: true, isVi: s.isVi),
              ),
              if (group.expenseTotalMinor > 0)
                Text(
                  '-${MoneyFormatter.format(group.expenseTotalMinor, controller.currencyCode)}',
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
        Container(
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
            border: Border.all(color: c.borderHairline),
            boxShadow: c.elevationSm,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: List<Widget>.generate(group.items.length, (i) {
              final tx = group.items[i];
              final cat = cats[tx.categoryId];
              final wallet = wallets[tx.walletId];
              final isLast = i == group.items.length - 1;

              return Dismissible(
                key: ValueKey<String>(tx.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: c.semanticDanger,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(EcosyIcons.trash, size: 18, color: c.textInverse),
                      const SizedBox(width: 6),
                      Text(
                        s.delete,
                        style: EcosyTypography.caption(
                          c,
                          color: c.textInverse,
                          isVi: s.isVi,
                        ),
                      ),
                    ],
                  ),
                ),
                onDismissed: (_) async {
                  if (controller.settings.hapticsEnabled) {
                    HapticFeedback.mediumImpact();
                  }
                  await controller.deleteTransaction(tx.id);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        duration: const Duration(seconds: 3),
                        content: Text(s.s2DeletedToast),
                        action: SnackBarAction(
                          label: s.undo,
                          onPressed: () => controller.restoreTransaction(tx),
                        ),
                      ),
                    );
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 64),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    border: isLast
                        ? null
                        : Border(bottom: BorderSide(color: c.borderHairline)),
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: tx.type == TxType.income
                              ? c.bgIncomeSoft
                              : (tx.type == TxType.transfer
                                  ? c.accentPrimarySoft
                                  : c.bgSurfaceSubtle),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          tx.type == TxType.transfer
                              ? EcosyIcons.arrowLeftRight
                              : EcosyIcons.fromKey(cat?.iconKey ?? 'circle'),
                          size: 18,
                          color: tx.type == TxType.income
                              ? c.semanticIncome
                              : (tx.type == TxType.transfer
                                  ? c.accentPrimary
                                  : c.textPrimary),
                        ),
                      ),
                      const SizedBox(width: EcosySpacing.s3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              tx.type == TxType.transfer
                                  ? s.s3Transfer
                                  : (cat?.label(controller.settings.localeCode) ?? tx.categoryId),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: EcosyTypography.bodyMedium(c, isVi: s.isVi),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tx.note.isNotEmpty
                                  ? tx.note
                                  : (wallet?.name ?? ''),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: EcosyTypography.caption(
                                c,
                                color: c.textTertiary,
                                isVi: s.isVi,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: EcosySpacing.s3),
                      Text(
                        _formatTxAmount(tx),
                        style: EcosyTypography.amountRow(
                          c,
                          color: tx.type == TxType.income
                              ? c.semanticIncome
                              : (tx.type == TxType.transfer
                                  ? c.accentPrimary
                                  : c.semanticExpense),
                          isVi: s.isVi,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  String _formatTxAmount(TransactionModel tx) {
    final formatted = MoneyFormatter.format(tx.amountMinor, tx.currencyCode);
    switch (tx.type) {
      case TxType.expense:
        return '-$formatted';
      case TxType.income:
        return '+$formatted';
      case TxType.transfer:
        return formatted;
    }
  }
}
