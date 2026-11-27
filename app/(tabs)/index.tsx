/**
 * S2 — Home / Today Ledger
 *
 * Hero Safe-to-Spend card (tabular-nums) + Daily Safe Pace + Amber Upcoming Alert Strip +
 * Grouped Today/Yesterday Timeline + Floating "+" CTA + Day-2+ Separated Banner Ad Slot.
 */

import React, { useMemo } from 'react';
import {
  Alert,
  ScrollView,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import {
  BellRing,
  ChevronLeft,
  ChevronRight,
  Plus,
  Trash2,
  Wallet as WalletIcon,
} from 'lucide-react-native';
import { AnchoredBannerSlot } from '../../src/components/AdSlot';
import { CategoryIconBadge } from '../../src/components/CategoryIcon';
import { EmptyStateCard, OfflineNoticeBanner, SkeletonCard } from '../../src/components/States';
import { computeBillsBurnSummary, formatCalendarDate } from '../../src/core/bills';
import {
  calculateDailySafePace,
  convertMinorUnits,
  formatMoney,
} from '../../src/core/money';
import type { TransactionRecord } from '../../src/db/repository';
import { shouldShowBannerAd } from '../../src/services/monetization';
import { useAppStore } from '../../src/state/AppStoreContext';
import {
  ICON_STROKE_WIDTH,
  MIN_TOUCH_TARGET,
  RADIUS,
  SPACING,
  TABULAR_NUMS_STYLE,
  TYPOGRAPHY,
} from '../../src/theme/tokens';

function shiftMonthKey(monthKey: string, delta: number): string {
  const [yStr = '2026', mStr = '1'] = monthKey.split('-');
  const d = new Date(Number(yStr), Number(mStr) - 1 + delta, 1);
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
}

function formatMonthLabel(monthKey: string, locale: 'en' | 'vi'): string {
  const [yStr = '2026', mStr = '1'] = monthKey.split('-');
  const monthIdx = Number(mStr) - 1;
  const enMonths = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  if (locale === 'vi') {
    return `Tháng ${Number(mStr)}, ${yStr}`;
  }
  return `${enMonths[monthIdx] ?? mStr} ${yStr}`;
}

export default function HomeLedgerScreen() {
  const router = useRouter();
  const {
    isReady,
    isOffline,
    locale,
    palette,
    baseCurrency,
    monthlyBudgetMinor,
    selectedMonthKey,
    setSelectedMonthKey,
    activeWalletId,
    setActiveWalletId,
    firstInstallDate,
    wallets,
    categories,
    transactions,
    allTransactionsCount,
    recurringBills,
    fxLookup,
    monetization,
    adUnits,
    removeTransaction,
    triggerHaptic,
    t,
  } = useAppStore();

  const todayIso = useMemo(() => formatCalendarDate(new Date()), []);
  const yesterdayIso = useMemo(() => {
    const d = new Date();
    d.setDate(d.getDate() - 1);
    return formatCalendarDate(d);
  }, []);

  const categoryMap = useMemo(
    () => new Map(categories.map((c) => [c.id, c])),
    [categories],
  );

  const monthTransactions = useMemo(
    () =>
      transactions.filter((tx) => {
        if (!tx.localDate.startsWith(selectedMonthKey)) return false;
        if (activeWalletId && tx.walletId !== activeWalletId && tx.targetWalletId !== activeWalletId) {
          return false;
        }
        return true;
      }),
    [activeWalletId, selectedMonthKey, transactions],
  );

  const monthStats = useMemo(() => {
    let spentMinor = 0;
    let incomeMinor = 0;
    for (const tx of monthTransactions) {
      if (tx.type === 'transfer') continue;
      const rate = tx.currencyCode === baseCurrency ? 1 : fxLookup.getRate(tx.currencyCode, baseCurrency);
      const converted = convertMinorUnits(tx.amountMinor, tx.currencyCode, baseCurrency, rate);
      if (tx.type === 'expense') spentMinor += converted;
      else if (tx.type === 'income') incomeMinor += converted;
    }
    return {
      spentMinor,
      incomeMinor,
      netMinor: incomeMinor - spentMinor,
    };
  }, [baseCurrency, fxLookup, monthTransactions]);

  const pace = useMemo(
    () => calculateDailySafePace(monthlyBudgetMinor, monthStats.spentMinor, new Date()),
    [monthlyBudgetMinor, monthStats.spentMinor],
  );

  const billsSummary = useMemo(
    () => computeBillsBurnSummary(recurringBills, baseCurrency, fxLookup.getRate, todayIso),
    [baseCurrency, fxLookup.getRate, recurringBills, todayIso],
  );

  const groupedByDate = useMemo(() => {
    const groups = new Map<string, TransactionRecord[]>();
    for (const tx of monthTransactions) {
      const list = groups.get(tx.localDate) ?? [];
      list.push(tx);
      groups.set(tx.localDate, list);
    }
    return Array.from(groups.entries()).sort((a, b) => (a[0] < b[0] ? 1 : -1));
  }, [monthTransactions]);

  const activeWallet = wallets.find((w) => w.id === activeWalletId) ?? null;

  const cycleWalletFilter = () => {
    triggerHaptic('light');
    if (wallets.length === 0) return;
    if (!activeWalletId) {
      setActiveWalletId(wallets[0]!.id);
    } else {
      const idx = wallets.findIndex((w) => w.id === activeWalletId);
      const next = wallets[idx + 1];
      setActiveWalletId(next ? next.id : null);
    }
  };

  const confirmDelete = (tx: TransactionRecord) => {
    Alert.alert(t('common.delete'), t('home.deleteConfirm'), [
      { text: t('common.cancel'), style: 'cancel' },
      {
        text: t('common.delete'),
        style: 'destructive',
        onPress: () => void removeTransaction(tx.id),
      },
    ]);
  };

  const showBanner = shouldShowBannerAd('home_ledger', {
    isPro: monetization.isPro,
    canRequestAds: monetization.canRequestAds,
    firstInstallDate,
    todayDate: todayIso,
    totalTransactionsCount: allTransactionsCount,
  });

  const progressFillColor =
    pace.percentUsed >= 100
      ? palette.semantic.danger
      : pace.percentUsed >= 80
        ? palette.semantic.warning
        : palette.accent.primary;

  const progressWidthPct = Math.min(100, Math.max(0, pace.percentUsed));

  const formatGroupTitle = (dateIso: string) => {
    if (dateIso === todayIso) return t('common.today');
    if (dateIso === yesterdayIso) return t('common.yesterday');
    return dateIso;
  };

  const urgentAlertText = useMemo(() => {
    const top = billsSummary.topUrgentBill;
    if (!top) return null;
    const amt = formatMoney(top.bill.amountMinor, top.bill.currencyCode);
    if (top.daysLeft < 0) {
      return t('home.upcomingOverdue', {
        title: top.bill.title,
        days: Math.abs(top.daysLeft),
        amount: amt,
      });
    }
    if (top.daysLeft === 0) {
      return t('home.upcomingDueToday', { title: top.bill.title, amount: amt });
    }
    if (top.bill.isFreeTrial) {
      return t('home.upcomingTrialDays', {
        title: top.bill.title,
        days: top.daysLeft,
        amount: amt,
      });
    }
    return t('home.upcomingDueDays', {
      title: top.bill.title,
      days: top.daysLeft,
      amount: amt,
    });
  }, [billsSummary.topUrgentBill, t]);

  return (
    <SafeAreaView style={[styles.safe, { backgroundColor: palette.bg.canvas }]} edges={['top']}>
      {/* Header: Month Selector & Wallet Switcher */}
      <View style={styles.topBar}>
        <View
          style={[
            styles.monthPill,
            { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
          ]}
        >
          <TouchableOpacity
            onPress={() => {
              triggerHaptic('light');
              setSelectedMonthKey(shiftMonthKey(selectedMonthKey, -1));
            }}
            accessibilityRole="button"
            style={styles.monthArrowBtn}
          >
            <ChevronLeft size={16} color={palette.text.secondary} strokeWidth={ICON_STROKE_WIDTH} />
          </TouchableOpacity>
          <Text style={[styles.monthText, { color: palette.text.primary }]}>
            {formatMonthLabel(selectedMonthKey, locale)}
          </Text>
          <TouchableOpacity
            onPress={() => {
              triggerHaptic('light');
              setSelectedMonthKey(shiftMonthKey(selectedMonthKey, 1));
            }}
            accessibilityRole="button"
            style={styles.monthArrowBtn}
          >
            <ChevronRight size={16} color={palette.text.secondary} strokeWidth={ICON_STROKE_WIDTH} />
          </TouchableOpacity>
        </View>

        <TouchableOpacity
          onPress={cycleWalletFilter}
          accessibilityRole="button"
          style={[
            styles.walletPill,
            { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
          ]}
        >
          <WalletIcon size={14} color={palette.accent.primary} strokeWidth={ICON_STROKE_WIDTH} />
          <Text numberOfLines={1} style={[styles.walletText, { color: palette.text.primary }]}>
            {activeWallet
              ? `${activeWallet.name} · ${activeWallet.currencyCode}`
              : baseCurrency}
          </Text>
        </TouchableOpacity>
      </View>

      <ScrollView
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
      >
        <OfflineNoticeBanner
          visible={isOffline}
          message={t('common.offline')}
          palette={palette}
        />

        {!isReady ? (
          <SkeletonCard palette={palette} />
        ) : (
          <>
            {/* Hero Safe-to-Spend Card */}
            <View
              style={[
                styles.heroCard,
                {
                  backgroundColor: palette.bg.surface,
                  borderColor: palette.border.hairline,
                },
              ]}
            >
              <View style={styles.heroTopRow}>
                <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
                  {t('home.safeToSpend')}
                </Text>
                <Text style={[TYPOGRAPHY.caption, TABULAR_NUMS_STYLE, { color: palette.text.tertiary }]}>
                  {t('home.daysLeft', { days: pace.daysRemainingInMonth })}
                </Text>
              </View>

              <Text
                numberOfLines={1}
                adjustsFontSizeToFit
                style={[
                  TYPOGRAPHY.heroBalance,
                  {
                    color: pace.isOverBudget ? palette.semantic.danger : palette.text.primary,
                    marginTop: 6,
                  },
                ]}
              >
                {formatMoney(pace.remainingMinor, baseCurrency)}
              </Text>

              <View
                style={[styles.progressTrack, { backgroundColor: palette.bg.surfaceSubtle }]}
              >
                <View
                  style={[
                    styles.progressFill,
                    {
                      width: `${progressWidthPct}%`,
                      backgroundColor: progressFillColor,
                    },
                  ]}
                />
              </View>

              <View style={styles.heroMetaRow}>
                <Text style={[TYPOGRAPHY.caption, TABULAR_NUMS_STYLE, { color: palette.text.secondary }]}>
                  {pace.isOverBudget
                    ? t('home.overBudgetBy', {
                        amount: formatMoney(Math.abs(pace.remainingMinor), baseCurrency),
                      })
                    : t('home.spentOf', {
                        spent: formatMoney(monthStats.spentMinor, baseCurrency),
                        budget: formatMoney(monthlyBudgetMinor, baseCurrency),
                      })}
                </Text>
              </View>

              <Text
                style={[
                  styles.dailyPaceText,
                  TABULAR_NUMS_STYLE,
                  { color: palette.accent.primary },
                ]}
              >
                {t('home.dailyPace', {
                  amount: formatMoney(pace.dailySafeMinor, baseCurrency),
                })}
              </Text>

              <View
                style={[styles.cashflowStrip, { borderTopColor: palette.border.hairline }]}
              >
                <View style={styles.cashflowCol}>
                  <Text style={[styles.cashflowLabel, { color: palette.text.tertiary }]}>
                    {t('home.incomeLabel')}
                  </Text>
                  <Text
                    numberOfLines={1}
                    style={[
                      styles.cashflowVal,
                      TABULAR_NUMS_STYLE,
                      { color: palette.semantic.income },
                    ]}
                  >
                    {formatMoney(monthStats.incomeMinor, baseCurrency, { showSign: true })}
                  </Text>
                </View>
                <View style={styles.cashflowCol}>
                  <Text style={[styles.cashflowLabel, { color: palette.text.tertiary }]}>
                    {t('home.expenseLabel')}
                  </Text>
                  <Text
                    numberOfLines={1}
                    style={[
                      styles.cashflowVal,
                      TABULAR_NUMS_STYLE,
                      { color: palette.semantic.expense },
                    ]}
                  >
                    {formatMoney(monthStats.spentMinor, baseCurrency)}
                  </Text>
                </View>
                <View style={styles.cashflowCol}>
                  <Text style={[styles.cashflowLabel, { color: palette.text.tertiary }]}>
                    {t('home.netLabel')}
                  </Text>
                  <Text
                    numberOfLines={1}
                    style={[
                      styles.cashflowVal,
                      TABULAR_NUMS_STYLE,
                      { color: palette.text.primary },
                    ]}
                  >
                    {formatMoney(monthStats.netMinor, baseCurrency, { showSign: true })}
                  </Text>
                </View>
              </View>
            </View>

            {/* Amber Upcoming Bill / Free-Trial Strip */}
            {urgentAlertText ? (
              <TouchableOpacity
                onPress={() => router.push('/(tabs)/bills')}
                accessibilityRole="button"
                style={[
                  styles.alertStrip,
                  {
                    backgroundColor: palette.bg.warningSoft,
                    borderColor: palette.semantic.warning,
                  },
                ]}
              >
                <BellRing
                  size={16}
                  color={palette.semantic.warning}
                  strokeWidth={ICON_STROKE_WIDTH}
                />
                <Text
                  numberOfLines={1}
                  style={[styles.alertStripText, { color: palette.semantic.warning }]}
                >
                  {urgentAlertText}
                </Text>
                <ChevronRight
                  size={16}
                  color={palette.semantic.warning}
                  strokeWidth={ICON_STROKE_WIDTH}
                />
              </TouchableOpacity>
            ) : null}

            {/* Grouped Transaction Timeline */}
            {groupedByDate.length === 0 ? (
              <EmptyStateCard
                iconKey="receipt"
                title={t('home.emptyTitle')}
                subtitle={t('home.emptySubtitle')}
                ctaLabel={t('home.emptyCta')}
                onCtaPress={() => router.push('/quick-log')}
                palette={palette}
              />
            ) : (
              groupedByDate.map(([dateIso, items]) => (
                <View key={dateIso} style={styles.groupBlock}>
                  <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
                    {formatGroupTitle(dateIso)}
                  </Text>
                  <View
                    style={[
                      styles.groupCard,
                      {
                        backgroundColor: palette.bg.surface,
                        borderColor: palette.border.hairline,
                      },
                    ]}
                  >
                    {items.map((tx, idx) => {
                      const cat = tx.categoryId ? categoryMap.get(tx.categoryId) : undefined;
                      const catName = cat
                        ? locale === 'vi'
                          ? cat.nameVi
                          : cat.nameEn
                        : t('quickLog.transfer');
                      const isIncome = tx.type === 'income';
                      const signedAmount = isIncome ? tx.amountMinor : -tx.amountMinor;
                      const amountColor = isIncome
                        ? palette.semantic.income
                        : tx.type === 'transfer'
                          ? palette.text.secondary
                          : palette.semantic.expense;

                      return (
                        <View
                          key={tx.id}
                          style={[
                            styles.txRow,
                            idx > 0 && {
                              borderTopWidth: StyleSheet.hairlineWidth,
                              borderTopColor: palette.border.hairline,
                            },
                          ]}
                        >
                          <CategoryIconBadge
                            iconKey={cat?.iconKey ?? 'repeat'}
                            color={cat?.colorToken ?? palette.accent.primary}
                            backgroundColor={palette.bg.surfaceSubtle}
                          />
                          <View style={styles.txInfo}>
                            <Text
                              numberOfLines={1}
                              style={[TYPOGRAPHY.body, { color: palette.text.primary }]}
                            >
                              {catName}
                            </Text>
                            {tx.note ? (
                              <Text
                                numberOfLines={1}
                                style={[TYPOGRAPHY.caption, { color: palette.text.secondary }]}
                              >
                                {tx.note}
                              </Text>
                            ) : null}
                          </View>
                          <View style={styles.txRight}>
                            <Text style={[TYPOGRAPHY.amount, { color: amountColor }]}>
                              {formatMoney(signedAmount, tx.currencyCode, { showSign: isIncome })}
                            </Text>
                            <TouchableOpacity
                              onPress={() => confirmDelete(tx)}
                              accessibilityRole="button"
                              hitSlop={10}
                              style={styles.deleteBtn}
                            >
                              <Trash2
                                size={14}
                                color={palette.text.tertiary}
                                strokeWidth={ICON_STROKE_WIDTH}
                              />
                            </TouchableOpacity>
                          </View>
                        </View>
                      );
                    })}
                  </View>
                </View>
              ))
            )}
          </>
        )}
      </ScrollView>

      {/* Floating Primary Action (+) anchored cleanly above bottom banner/tab */}
      <TouchableOpacity
        onPress={() => {
          triggerHaptic('medium');
          router.push('/quick-log');
        }}
        accessibilityRole="button"
        accessibilityLabel="Quick log expense"
        style={[
          styles.fab,
          {
            backgroundColor: palette.accent.primary,
            bottom: showBanner ? 84 : 18,
          },
        ]}
      >
        <Plus size={26} color={palette.accent.onPrimary} strokeWidth={2.2} />
      </TouchableOpacity>

      {/* Policy-Compliant Separated Banner Slot (Hidden Day 0 & for Pro) */}
      <AnchoredBannerSlot
        visible={showBanner}
        adUnitId={adUnits.banner}
        isTestMode={adUnits.isUsingTestUnits}
        adLabel={t('common.adBadge')}
        palette={palette}
        onUpgradePress={() => router.push('/paywall')}
      />
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safe: {
    flex: 1,
  },
  topBar: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: SPACING.pageX,
    paddingVertical: SPACING.sm,
    gap: SPACING.sm,
  },
  monthPill: {
    flexDirection: 'row',
    alignItems: 'center',
    borderWidth: 1,
    borderRadius: RADIUS.pill,
    height: 38,
    paddingHorizontal: 4,
  },
  monthArrowBtn: {
    width: 32,
    height: 32,
    alignItems: 'center',
    justifyContent: 'center',
  },
  monthText: {
    fontSize: 13,
    fontWeight: '600',
    paddingHorizontal: 4,
  },
  walletPill: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    borderWidth: 1,
    borderRadius: RADIUS.pill,
    height: 38,
    paddingHorizontal: 12,
    maxWidth: 165,
  },
  walletText: {
    fontSize: 12,
    fontWeight: '600',
  },
  scrollContent: {
    paddingHorizontal: SPACING.pageX,
    paddingTop: SPACING.xs,
    paddingBottom: 112,
    gap: SPACING.sectionGap,
  },
  heroCard: {
    borderRadius: RADIUS.cardLg,
    borderWidth: 1,
    padding: SPACING.base,
  },
  heroTopRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  progressTrack: {
    height: 6,
    borderRadius: 3,
    marginTop: SPACING.md,
    overflow: 'hidden',
  },
  progressFill: {
    height: '100%',
    borderRadius: 3,
  },
  heroMetaRow: {
    marginTop: SPACING.sm,
  },
  dailyPaceText: {
    fontSize: 13,
    fontWeight: '600',
    marginTop: 4,
  },
  cashflowStrip: {
    flexDirection: 'row',
    borderTopWidth: StyleSheet.hairlineWidth,
    marginTop: SPACING.base,
    paddingTop: SPACING.md,
    gap: SPACING.sm,
  },
  cashflowCol: {
    flex: 1,
    gap: 2,
  },
  cashflowLabel: {
    fontSize: 11,
    fontWeight: '500',
  },
  cashflowVal: {
    fontSize: 13,
    fontWeight: '600',
  },
  alertStrip: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.sm,
    borderRadius: RADIUS.cardSm,
    borderWidth: StyleSheet.hairlineWidth,
    paddingHorizontal: SPACING.md,
    minHeight: MIN_TOUCH_TARGET,
  },
  alertStripText: {
    flex: 1,
    fontSize: 13,
    fontWeight: '600',
  },
  groupBlock: {
    gap: SPACING.sm,
  },
  groupCard: {
    borderRadius: RADIUS.cardLg,
    borderWidth: 1,
    overflow: 'hidden',
  },
  txRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: SPACING.base,
    paddingVertical: SPACING.md,
    gap: SPACING.md,
  },
  txInfo: {
    flex: 1,
    gap: 2,
  },
  txRight: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.sm,
  },
  deleteBtn: {
    padding: 4,
  },
  fab: {
    position: 'absolute',
    right: SPACING.pageX,
    width: 56,
    height: 56,
    borderRadius: 28,
    alignItems: 'center',
    justifyContent: 'center',
    shadowColor: '#000',
    shadowOpacity: 0.16,
    shadowOffset: { width: 0, height: 4 },
    shadowRadius: 10,
    elevation: 4,
  },
});
