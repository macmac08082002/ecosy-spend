/**
 * S5 — Insights & Category Budgets
 *
 * Week/Month/Year switcher, flat SVG Donut chart, 6-Month trend bars,
 * Category Budget Envelopes (80%/100% states), 1 Inline Native Ad, and
 * Voluntary Rewarded Ad (24h Export Unlock) or instant Pro CSV/JSON Export.
 */

import React, { useMemo, useState } from 'react';
import {
  ScrollView,
  Share,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import { Download, PlayCircle } from 'lucide-react-native';
import { NativeAdCard } from '../../src/components/AdSlot';
import { CategoryIcon } from '../../src/components/CategoryIcon';
import {
  CategoryDonutChart,
  SixMonthTrendChart,
  type DonutSlice,
  type MonthlyTrendPoint,
} from '../../src/components/Charts';
import { EmptyStateCard } from '../../src/components/States';
import { addDaysToCalendarDate, formatCalendarDate } from '../../src/core/bills';
import { convertMinorUnits, formatMoney } from '../../src/core/money';
import { shouldShowNativeAd } from '../../src/services/monetization';
import { useAppStore } from '../../src/state/AppStoreContext';
import {
  ICON_STROKE_WIDTH,
  MIN_TOUCH_TARGET,
  RADIUS,
  SPACING,
  TABULAR_NUMS_STYLE,
  TYPOGRAPHY,
} from '../../src/theme/tokens';

type InsightsPeriod = 'week' | 'month' | 'year';

export default function InsightsScreen() {
  const router = useRouter();
  const {
    palette,
    locale,
    baseCurrency,
    selectedMonthKey,
    firstInstallDate,
    allTransactionsCount,
    categories,
    transactions,
    fxLookup,
    monetization,
    adUnits,
    canExportNow,
    unlockExportViaRewardedAd,
    generateCsvExport,
    triggerHaptic,
    t,
  } = useAppStore();

  const [period, setPeriod] = useState<InsightsPeriod>('month');
  const todayIso = useMemo(() => formatCalendarDate(new Date()), []);
  const weekStartIso = useMemo(() => addDaysToCalendarDate(todayIso, -6), [todayIso]);
  const currentYearPrefix = selectedMonthKey.slice(0, 4);

  const filteredTx = useMemo(() => {
    return transactions.filter((tx) => {
      if (tx.type === 'transfer') return false;
      if (period === 'week') return tx.localDate >= weekStartIso && tx.localDate <= todayIso;
      if (period === 'month') return tx.localDate.startsWith(selectedMonthKey);
      return tx.localDate.startsWith(currentYearPrefix);
    });
  }, [currentYearPrefix, period, selectedMonthKey, todayIso, transactions, weekStartIso]);

  const { totalSpentMinor, totalIncomeMinor, byCategoryMinor } = useMemo(() => {
    let spent = 0;
    let income = 0;
    const map: Record<string, number> = {};
    for (const tx of filteredTx) {
      const rate = tx.currencyCode === baseCurrency ? 1 : fxLookup.getRate(tx.currencyCode, baseCurrency);
      const converted = convertMinorUnits(tx.amountMinor, tx.currencyCode, baseCurrency, rate);
      if (tx.type === 'expense') {
        spent += converted;
        const key = tx.categoryId ?? 'uncategorized';
        map[key] = (map[key] ?? 0) + converted;
      } else if (tx.type === 'income') {
        income += converted;
      }
    }
    return { totalSpentMinor: spent, totalIncomeMinor: income, byCategoryMinor: map };
  }, [baseCurrency, filteredTx, fxLookup]);

  const donutSlices: DonutSlice[] = useMemo(() => {
    const catMap = new Map(categories.map((c) => [c.id, c]));
    return Object.entries(byCategoryMinor)
      .filter(([, amt]) => amt > 0)
      .sort((a, b) => b[1] - a[1])
      .map(([catId, amountMinor]) => {
        const cat = catMap.get(catId);
        const percent = totalSpentMinor > 0 ? Math.round((amountMinor * 100) / totalSpentMinor) : 0;
        return {
          id: catId,
          label: cat ? (locale === 'vi' ? cat.nameVi : cat.nameEn) : catId,
          amountMinor,
          formattedAmount: formatMoney(amountMinor, baseCurrency),
          color: cat?.colorToken ?? palette.accent.primary,
          percent,
        };
      });
  }, [baseCurrency, byCategoryMinor, categories, locale, palette.accent.primary, totalSpentMinor]);

  const sixMonthPoints: MonthlyTrendPoint[] = useMemo(() => {
    const now = new Date();
    const pts: MonthlyTrendPoint[] = [];
    for (let offset = 5; offset >= 0; offset -= 1) {
      const d = new Date(now.getFullYear(), now.getMonth() - offset, 1);
      const mKey = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
      let monthSum = 0;
      for (const tx of transactions) {
        if (tx.type === 'expense' && tx.localDate.startsWith(mKey)) {
          const rate =
            tx.currencyCode === baseCurrency ? 1 : fxLookup.getRate(tx.currencyCode, baseCurrency);
          monthSum += convertMinorUnits(tx.amountMinor, tx.currencyCode, baseCurrency, rate);
        }
      }
      pts.push({
        monthKey: mKey,
        label: `T${d.getMonth() + 1}`,
        amountMinor: monthSum,
        isCurrent: offset === 0,
      });
    }
    return pts;
  }, [baseCurrency, fxLookup, transactions]);

  const budgetedCategories = useMemo(
    () => categories.filter((c) => c.type === 'expense' && c.monthlyBudgetMinor > 0),
    [categories],
  );

  const showNative = shouldShowNativeAd('insights_inline', {
    isPro: monetization.isPro,
    canRequestAds: monetization.canRequestAds,
    firstInstallDate,
    todayDate: todayIso,
    totalTransactionsCount: allTransactionsCount,
  });

  const handleExportPress = async () => {
    if (!canExportNow) {
      const unlocked = await unlockExportViaRewardedAd();
      if (!unlocked) return;
    }
    const csv = generateCsvExport();
    await Share.share({
      title: 'Ecosy Spend Export (CSV)',
      message: csv,
    });
  };

  return (
    <SafeAreaView style={[styles.safe, { backgroundColor: palette.bg.canvas }]} edges={['top']}>
      <View style={styles.header}>
        <Text style={[TYPOGRAPHY.screenTitle, { color: palette.text.primary }]}>
          {t('insights.title')}
        </Text>

        <View
          style={[
            styles.periodBar,
            { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
          ]}
        >
          {(['week', 'month', 'year'] as const).map((p) => {
            const active = period === p;
            return (
              <TouchableOpacity
                key={p}
                onPress={() => {
                  triggerHaptic('light');
                  setPeriod(p);
                }}
                accessibilityRole="button"
                style={[
                  styles.periodItem,
                  active && { backgroundColor: palette.accent.primary },
                ]}
              >
                <Text
                  style={[
                    styles.periodLabel,
                    { color: active ? palette.accent.onPrimary : palette.text.secondary },
                  ]}
                >
                  {t(`insights.period.${p}`)}
                </Text>
              </TouchableOpacity>
            );
          })}
        </View>
      </View>

      <ScrollView
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
      >
        {/* Summary Pair */}
        <View style={styles.summaryPair}>
          <View
            style={[
              styles.summaryCard,
              { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
            ]}
          >
            <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
              {t('insights.totalSpent')}
            </Text>
            <Text
              numberOfLines={1}
              adjustsFontSizeToFit
              style={[
                styles.summaryVal,
                TABULAR_NUMS_STYLE,
                { color: palette.semantic.expense },
              ]}
            >
              {formatMoney(totalSpentMinor, baseCurrency)}
            </Text>
          </View>
          <View
            style={[
              styles.summaryCard,
              { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
            ]}
          >
            <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
              {t('insights.totalIncome')}
            </Text>
            <Text
              numberOfLines={1}
              adjustsFontSizeToFit
              style={[
                styles.summaryVal,
                TABULAR_NUMS_STYLE,
                { color: palette.semantic.income },
              ]}
            >
              {formatMoney(totalIncomeMinor, baseCurrency)}
            </Text>
          </View>
        </View>

        {donutSlices.length === 0 ? (
          <EmptyStateCard
            iconKey="trending-up"
            title={t('insights.emptyTitle')}
            subtitle={t('insights.emptySubtitle')}
            palette={palette}
          />
        ) : (
          <View
            style={[
              styles.card,
              { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
            ]}
          >
            <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
              {t('insights.categoryBreakdown')}
            </Text>
            <CategoryDonutChart
              slices={donutSlices}
              centerLabel={t('home.expenseLabel')}
              centerValue={formatMoney(totalSpentMinor, baseCurrency, { compact: true })}
              palette={palette}
            />
          </View>
        )}

        {/* 6-Month Trend Card */}
        <View
          style={[
            styles.card,
            { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
          ]}
        >
          <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
            {t('insights.sixMonthTrend')}
          </Text>
          <SixMonthTrendChart points={sixMonthPoints} palette={palette} />
        </View>

        {/* 1 Inline Native Ad between Charts & Category Budgets */}
        <NativeAdCard
          visible={showNative}
          adUnitId={adUnits.native}
          isTestMode={adUnits.isUsingTestUnits}
          adLabel={t('common.adBadge')}
          palette={palette}
          onRemoveAdsPress={() => router.push('/paywall')}
        />

        {/* Category Budget Envelopes */}
        <View
          style={[
            styles.card,
            { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
          ]}
        >
          <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
            {t('insights.budgetEnvelopes')}
          </Text>
          <View style={styles.envelopesList}>
            {budgetedCategories.slice(0, 6).map((cat) => {
              const spent = byCategoryMinor[cat.id] ?? 0;
              const pct =
                cat.monthlyBudgetMinor > 0
                  ? Math.round((spent * 100) / cat.monthlyBudgetMinor)
                  : 0;
              const barColor =
                pct >= 100
                  ? palette.semantic.danger
                  : pct >= 80
                    ? palette.semantic.warning
                    : palette.accent.primary;

              return (
                <View key={cat.id} style={styles.envelopeRow}>
                  <View style={styles.envelopeTop}>
                    <View style={styles.envelopeLeft}>
                      <CategoryIcon iconKey={cat.iconKey} size={15} color={cat.colorToken} />
                      <Text style={[TYPOGRAPHY.body, { color: palette.text.primary }]}>
                        {locale === 'vi' ? cat.nameVi : cat.nameEn}
                      </Text>
                    </View>
                    <Text
                      style={[
                        TYPOGRAPHY.caption,
                        TABULAR_NUMS_STYLE,
                        { color: pct >= 80 ? barColor : palette.text.secondary },
                      ]}
                    >
                      {formatMoney(spent, baseCurrency)} /{' '}
                      {formatMoney(cat.monthlyBudgetMinor, baseCurrency)}
                    </Text>
                  </View>
                  <View style={[styles.envTrack, { backgroundColor: palette.bg.surfaceSubtle }]}>
                    <View
                      style={[
                        styles.envFill,
                        { width: `${Math.min(100, pct)}%`, backgroundColor: barColor },
                      ]}
                    />
                  </View>
                </View>
              );
            })}
          </View>
        </View>

        {/* Export CSV / JSON Card (Pro Instant or Voluntary Rewarded Ad 24h Pass) */}
        <View
          style={[
            styles.card,
            { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
          ]}
        >
          <Text style={[TYPOGRAPHY.sectionTitle, { color: palette.text.primary }]}>
            {t('insights.exportTitle')}
          </Text>
          <Text style={[TYPOGRAPHY.caption, { color: palette.text.secondary }]}>
            {t('insights.exportSubtitle')}
          </Text>
          <TouchableOpacity
            onPress={() => void handleExportPress()}
            accessibilityRole="button"
            style={[styles.exportBtn, { backgroundColor: palette.accent.primary }]}
          >
            {canExportNow ? (
              <Download size={16} color={palette.accent.onPrimary} strokeWidth={ICON_STROKE_WIDTH} />
            ) : (
              <PlayCircle
                size={16}
                color={palette.accent.onPrimary}
                strokeWidth={ICON_STROKE_WIDTH}
              />
            )}
            <Text style={[styles.exportBtnText, { color: palette.accent.onPrimary }]}>
              {monetization.isPro
                ? t('insights.exportProCta')
                : canExportNow
                  ? t('insights.exportUnlocked')
                  : t('insights.exportRewardedCta')}
            </Text>
          </TouchableOpacity>
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safe: {
    flex: 1,
  },
  header: {
    paddingHorizontal: SPACING.pageX,
    paddingVertical: SPACING.md,
    gap: SPACING.md,
  },
  periodBar: {
    flexDirection: 'row',
    borderWidth: 1,
    borderRadius: RADIUS.pill,
    padding: 3,
  },
  periodItem: {
    flex: 1,
    minHeight: 36,
    borderRadius: RADIUS.pill,
    alignItems: 'center',
    justifyContent: 'center',
  },
  periodLabel: {
    fontSize: 13,
    fontWeight: '600',
  },
  scrollContent: {
    paddingHorizontal: SPACING.pageX,
    paddingBottom: SPACING.xxl,
    gap: SPACING.sectionGap,
  },
  summaryPair: {
    flexDirection: 'row',
    gap: SPACING.md,
  },
  summaryCard: {
    flex: 1,
    borderRadius: RADIUS.cardLg,
    borderWidth: 1,
    padding: SPACING.base,
    gap: 6,
  },
  summaryVal: {
    fontSize: 19,
    fontWeight: '700',
  },
  card: {
    borderRadius: RADIUS.cardLg,
    borderWidth: 1,
    padding: SPACING.base,
    gap: SPACING.md,
  },
  envelopesList: {
    gap: SPACING.md,
  },
  envelopeRow: {
    gap: 6,
  },
  envelopeTop: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: SPACING.sm,
  },
  envelopeLeft: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.sm,
    flex: 1,
  },
  envTrack: {
    height: 6,
    borderRadius: 3,
    overflow: 'hidden',
  },
  envFill: {
    height: '100%',
    borderRadius: 3,
  },
  exportBtn: {
    minHeight: MIN_TOUCH_TARGET + 4,
    borderRadius: RADIUS.control,
    paddingHorizontal: SPACING.base,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: SPACING.sm,
  },
  exportBtnText: {
    fontSize: 13,
    fontWeight: '700',
  },
});
