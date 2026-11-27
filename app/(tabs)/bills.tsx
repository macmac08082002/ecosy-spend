/**
 * S4 — Recurring Bills & Free-Trial Radar
 *
 * Monthly Fixed + Annual Burn summary cards, Free Trials Ending Soon amber priority section,
 * Upcoming & Recurring list, 20-service VN/Global catalog picker modal, and 1 Native Ad card.
 */

import React, { useMemo, useState } from 'react';
import {
  Alert,
  Modal,
  ScrollView,
  StyleSheet,
  Switch,
  Text,
  TextInput,
  TouchableOpacity,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import {
  CheckCircle2,
  Hourglass,
  Plus,
  Trash2,
  X,
} from 'lucide-react-native';
import { NativeAdCard } from '../../src/components/AdSlot';
import { CategoryIcon, CategoryIconBadge } from '../../src/components/CategoryIcon';
import { EmptyStateCard } from '../../src/components/States';
import {
  addDaysToCalendarDate,
  computeBillsBurnSummary,
  evaluateAndSortBills,
  formatCalendarDate,
  SUBSCRIPTION_CATALOG,
  type BillingCycle,
  type SubscriptionCatalogItem,
} from '../../src/core/bills';
import { formatMoney, parseMajorToMinor } from '../../src/core/money';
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

const CYCLES: readonly BillingCycle[] = ['weekly', 'monthly', 'quarterly', 'yearly'];

export default function BillsRadarScreen() {
  const router = useRouter();
  const {
    palette,
    locale,
    baseCurrency,
    firstInstallDate,
    allTransactionsCount,
    recurringBills,
    fxLookup,
    monetization,
    adUnits,
    addRecurringBill,
    removeRecurringBill,
    markBillPaid,
    triggerHaptic,
    t,
  } = useAppStore();

  const todayIso = useMemo(() => formatCalendarDate(new Date()), []);
  const [modalOpen, setModalOpen] = useState(false);

  // Add Bill form state
  const [title, setTitle] = useState('');
  const [amountInput, setAmountInput] = useState('');
  const [cycle, setCycle] = useState<BillingCycle>('monthly');
  const [dueDate, setDueDate] = useState(addDaysToCalendarDate(todayIso, 3));
  const [isFreeTrial, setIsFreeTrial] = useState(false);
  const [remindEnabled, setRemindEnabled] = useState(true);
  const [selectedIconKey, setSelectedIconKey] = useState('repeat');
  const [selectedSlug, setSelectedSlug] = useState<string | null>(null);

  const sortedBills = useMemo(
    () => evaluateAndSortBills(recurringBills, todayIso),
    [recurringBills, todayIso],
  );

  const burnSummary = useMemo(
    () => computeBillsBurnSummary(recurringBills, baseCurrency, fxLookup.getRate, todayIso),
    [baseCurrency, fxLookup.getRate, recurringBills, todayIso],
  );

  const freeTrials = useMemo(
    () => sortedBills.filter((s) => s.bill.isFreeTrial),
    [sortedBills],
  );
  const regularBills = useMemo(
    () => sortedBills.filter((s) => !s.bill.isFreeTrial),
    [sortedBills],
  );

  const showNative = shouldShowNativeAd('bills_radar', {
    isPro: monetization.isPro,
    canRequestAds: monetization.canRequestAds,
    firstInstallDate,
    todayDate: todayIso,
    totalTransactionsCount: allTransactionsCount,
  });

  const applyCatalogItem = (item: SubscriptionCatalogItem) => {
    triggerHaptic('light');
    setSelectedSlug(item.slug);
    setSelectedIconKey(item.iconKey);
    setTitle(locale === 'vi' ? item.titleVi : item.title);
    setCycle(item.defaultCycle);
    setIsFreeTrial(Boolean(item.popularTrial));
    const defaultAmt =
      baseCurrency === 'VND'
        ? String(item.defaultAmountVnd)
        : (item.defaultAmountUsdCents / 100).toFixed(2);
    setAmountInput(defaultAmt);
    setDueDate(addDaysToCalendarDate(todayIso, item.popularTrial ? 2 : 7));
  };

  const handleSaveBill = async () => {
    const cleanTitle = title.trim();
    if (!cleanTitle) return;
    let amountMinor = 0;
    try {
      amountMinor = parseMajorToMinor(amountInput || '0', baseCurrency);
    } catch {
      return;
    }
    if (!/^\d{4}-\d{2}-\d{2}$/.test(dueDate.trim())) {
      return;
    }

    await addRecurringBill({
      catalogSlug: selectedSlug,
      title: cleanTitle,
      amountMinor,
      currencyCode: baseCurrency,
      billingCycle: cycle,
      isFreeTrial,
      nextDueDate: dueDate.trim(),
      remindDaysBefore: remindEnabled ? [3, 1] : [],
      iconKey: selectedIconKey,
    });

    setModalOpen(false);
    setTitle('');
    setAmountInput('');
    setSelectedSlug(null);
    setSelectedIconKey('repeat');
    setIsFreeTrial(false);
  };

  const confirmDelete = (id: string, billTitle: string) => {
    Alert.alert(t('common.delete'), billTitle, [
      { text: t('common.cancel'), style: 'cancel' },
      {
        text: t('common.delete'),
        style: 'destructive',
        onPress: () => void removeRecurringBill(id),
      },
    ]);
  };

  return (
    <SafeAreaView style={[styles.safe, { backgroundColor: palette.bg.canvas }]} edges={['top']}>
      {/* Header */}
      <View style={styles.header}>
        <Text style={[TYPOGRAPHY.screenTitle, { color: palette.text.primary }]}>
          {t('bills.title')}
        </Text>
        <TouchableOpacity
          onPress={() => {
            triggerHaptic('light');
            setModalOpen(true);
          }}
          accessibilityRole="button"
          style={[
            styles.addPill,
            { backgroundColor: palette.accent.primarySoft, borderColor: palette.accent.primary },
          ]}
        >
          <Plus size={15} color={palette.accent.primary} strokeWidth={2.2} />
          <Text style={[styles.addPillText, { color: palette.accent.primary }]}>
            {t('bills.addBill')}
          </Text>
        </TouchableOpacity>
      </View>

      <ScrollView
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
      >
        {/* Summary Pair: Monthly Fixed & Annual Burn */}
        <View style={styles.summaryPair}>
          <View
            style={[
              styles.summaryCard,
              { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
            ]}
          >
            <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
              {t('bills.monthlyFixed')}
            </Text>
            <Text
              numberOfLines={1}
              adjustsFontSizeToFit
              style={[styles.summaryAmount, TABULAR_NUMS_STYLE, { color: palette.text.primary }]}
            >
              {formatMoney(burnSummary.monthlyFixedMinor, baseCurrency)}
            </Text>
          </View>

          <View
            style={[
              styles.summaryCard,
              { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
            ]}
          >
            <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
              {t('bills.annualBurn')}
            </Text>
            <Text
              numberOfLines={1}
              adjustsFontSizeToFit
              style={[
                styles.summaryAmount,
                TABULAR_NUMS_STYLE,
                { color: palette.semantic.expense },
              ]}
            >
              {formatMoney(burnSummary.annualBurnMinor, baseCurrency)}
            </Text>
          </View>
        </View>

        {sortedBills.length === 0 ? (
          <EmptyStateCard
            iconKey="bell-ring"
            title={t('bills.emptyTitle')}
            subtitle={t('bills.emptySubtitle')}
            ctaLabel={t('bills.emptyCta')}
            onCtaPress={() => setModalOpen(true)}
            palette={palette}
          />
        ) : (
          <>
            {/* Section 1: Free Trials Ending Soon */}
            {freeTrials.length > 0 ? (
              <View style={styles.section}>
                <Text style={[TYPOGRAPHY.microLabel, { color: palette.semantic.warning }]}>
                  {t('bills.freeTrialsSection')}
                </Text>
                {freeTrials.map((item) => {
                  const formatted = formatMoney(item.bill.amountMinor, item.bill.currencyCode);
                  const subtitle =
                    item.daysLeft <= 0
                      ? t('bills.autoChargesToday', { amount: formatted })
                      : t('bills.autoChargesIn', { amount: formatted, days: item.daysLeft });
                  const pillBg =
                    item.daysLeft <= 1 ? palette.bg.dangerSoft : palette.bg.warningSoft;
                  const pillColor =
                    item.daysLeft <= 1 ? palette.semantic.danger : palette.semantic.warning;

                  return (
                    <View
                      key={item.bill.id}
                      style={[
                        styles.trialCard,
                        {
                          backgroundColor: palette.bg.surface,
                          borderColor: palette.border.hairline,
                          borderLeftColor: pillColor,
                        },
                      ]}
                    >
                      <View style={styles.trialTopRow}>
                        <View style={styles.trialIconTitle}>
                          <Hourglass
                            size={16}
                            color={pillColor}
                            strokeWidth={ICON_STROKE_WIDTH}
                          />
                          <Text
                            numberOfLines={1}
                            style={[TYPOGRAPHY.sectionTitle, { color: palette.text.primary }]}
                          >
                            {item.bill.title}
                          </Text>
                        </View>
                        <View style={[styles.daysPill, { backgroundColor: pillBg }]}>
                          <Text
                            style={[
                              styles.daysPillText,
                              TABULAR_NUMS_STYLE,
                              { color: pillColor },
                            ]}
                          >
                            {item.daysLeft <= 0
                              ? t('bills.dueToday')
                              : t('bills.daysLeftPill', { days: item.daysLeft })}
                          </Text>
                        </View>
                      </View>

                      <Text style={[TYPOGRAPHY.caption, { color: palette.text.secondary }]}>
                        {subtitle} · {item.bill.nextDueDate}
                      </Text>

                      <View style={styles.trialActions}>
                        <TouchableOpacity
                          onPress={() => void markBillPaid(item.bill.id)}
                          accessibilityRole="button"
                          style={[
                            styles.smallActionBtn,
                            { backgroundColor: palette.accent.primarySoft },
                          ]}
                        >
                          <CheckCircle2
                            size={14}
                            color={palette.accent.primary}
                            strokeWidth={ICON_STROKE_WIDTH}
                          />
                          <Text
                            style={[styles.smallActionText, { color: palette.accent.primary }]}
                          >
                            {t('bills.markPaid')}
                          </Text>
                        </TouchableOpacity>

                        <TouchableOpacity
                          onPress={() => confirmDelete(item.bill.id, item.bill.title)}
                          accessibilityRole="button"
                          style={styles.iconActionBtn}
                        >
                          <Trash2
                            size={15}
                            color={palette.text.tertiary}
                            strokeWidth={ICON_STROKE_WIDTH}
                          />
                        </TouchableOpacity>
                      </View>
                    </View>
                  );
                })}
              </View>
            ) : null}

            {/* Section 2: Upcoming & Recurring */}
            {regularBills.length > 0 ? (
              <View style={styles.section}>
                <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
                  {t('bills.upcomingSection')}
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
                  {regularBills.map((item, idx) => {
                    const dueLabel =
                      item.daysLeft < 0
                        ? t('bills.overdueDays', { days: Math.abs(item.daysLeft) })
                        : item.daysLeft === 0
                          ? t('bills.dueToday')
                          : t('bills.dueInDays', { days: item.daysLeft });
                    const cycleLabel = t(`bills.cycle.${item.bill.billingCycle}`);

                    return (
                      <View
                        key={item.bill.id}
                        style={[
                          styles.billRow,
                          idx > 0 && {
                            borderTopWidth: StyleSheet.hairlineWidth,
                            borderTopColor: palette.border.hairline,
                          },
                        ]}
                      >
                        <CategoryIconBadge
                          iconKey={item.bill.iconKey}
                          color={palette.accent.primary}
                          backgroundColor={palette.bg.surfaceSubtle}
                        />
                        <View style={styles.billInfo}>
                          <Text
                            numberOfLines={1}
                            style={[TYPOGRAPHY.body, { color: palette.text.primary }]}
                          >
                            {item.bill.title}
                          </Text>
                          <Text
                            style={[
                              TYPOGRAPHY.caption,
                              {
                                color:
                                  item.daysLeft <= 3
                                    ? palette.semantic.warning
                                    : palette.text.secondary,
                              },
                            ]}
                          >
                            {dueLabel} · {cycleLabel}
                          </Text>
                        </View>
                        <View style={styles.billRight}>
                          <Text style={[TYPOGRAPHY.amount, { color: palette.text.primary }]}>
                            {formatMoney(item.bill.amountMinor, item.bill.currencyCode)}
                          </Text>
                          <View style={styles.billMiniBtns}>
                            <TouchableOpacity
                              onPress={() => void markBillPaid(item.bill.id)}
                              accessibilityRole="button"
                              hitSlop={8}
                            >
                              <CheckCircle2
                                size={16}
                                color={palette.accent.primary}
                                strokeWidth={ICON_STROKE_WIDTH}
                              />
                            </TouchableOpacity>
                            <TouchableOpacity
                              onPress={() => confirmDelete(item.bill.id, item.bill.title)}
                              accessibilityRole="button"
                              hitSlop={8}
                            >
                              <Trash2
                                size={15}
                                color={palette.text.tertiary}
                                strokeWidth={ICON_STROKE_WIDTH}
                              />
                            </TouchableOpacity>
                          </View>
                        </View>
                      </View>
                    );
                  })}
                </View>
              </View>
            ) : null}
          </>
        )}

        {/* Max 1 Tasteful Native Ad Card at Bottom of List */}
        <NativeAdCard
          visible={showNative}
          adUnitId={adUnits.native}
          isTestMode={adUnits.isUsingTestUnits}
          adLabel={t('common.adBadge')}
          palette={palette}
          onRemoveAdsPress={() => router.push('/paywall')}
        />
      </ScrollView>

      {/* Add Bill / Free-Trial Modal with Curated VN + Global Catalog */}
      <Modal
        visible={modalOpen}
        animationType="slide"
        presentationStyle="pageSheet"
        onRequestClose={() => setModalOpen(false)}
      >
        <SafeAreaView style={[styles.safe, { backgroundColor: palette.bg.canvas }]}>
          <View style={styles.modalHeader}>
            <Text style={[TYPOGRAPHY.sectionTitle, { color: palette.text.primary }]}>
              {t('bills.modalTitle')}
            </Text>
            <TouchableOpacity
              onPress={() => setModalOpen(false)}
              accessibilityRole="button"
              style={[styles.closeBtn, { backgroundColor: palette.bg.surfaceSubtle }]}
            >
              <X size={18} color={palette.text.primary} strokeWidth={ICON_STROKE_WIDTH} />
            </TouchableOpacity>
          </View>

          <ScrollView contentContainerStyle={styles.modalScroll}>
            <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
              {t('bills.catalogHeader')}
            </Text>
            <ScrollView
              horizontal
              showsHorizontalScrollIndicator={false}
              contentContainerStyle={styles.catalogRow}
            >
              {SUBSCRIPTION_CATALOG.map((item) => {
                const selected = selectedSlug === item.slug;
                return (
                  <TouchableOpacity
                    key={item.slug}
                    onPress={() => applyCatalogItem(item)}
                    accessibilityRole="button"
                    style={[
                      styles.catalogChip,
                      {
                        backgroundColor: selected
                          ? palette.accent.primarySoft
                          : palette.bg.surface,
                        borderColor: selected ? palette.accent.primary : palette.border.hairline,
                      },
                    ]}
                  >
                    <CategoryIcon
                      iconKey={item.iconKey}
                      size={14}
                      color={selected ? palette.accent.primary : palette.text.secondary}
                    />
                    <Text
                      style={[
                        styles.catalogChipText,
                        { color: selected ? palette.accent.primary : palette.text.primary },
                      ]}
                    >
                      {locale === 'vi' ? item.titleVi : item.title}
                    </Text>
                  </TouchableOpacity>
                );
              })}
            </ScrollView>

            <View style={styles.fieldGroup}>
              <Text style={[TYPOGRAPHY.caption, { color: palette.text.secondary }]}>
                {t('bills.fieldTitle')}
              </Text>
              <TextInput
                value={title}
                onChangeText={setTitle}
                placeholder="Netflix, iCloud+, Rent..."
                placeholderTextColor={palette.text.tertiary}
                style={[
                  styles.input,
                  {
                    backgroundColor: palette.bg.surface,
                    borderColor: palette.border.hairline,
                    color: palette.text.primary,
                  },
                ]}
              />
            </View>

            <View style={styles.fieldGroup}>
              <Text style={[TYPOGRAPHY.caption, { color: palette.text.secondary }]}>
                {t('bills.fieldAmount')} ({baseCurrency})
              </Text>
              <TextInput
                value={amountInput}
                onChangeText={setAmountInput}
                keyboardType="numeric"
                placeholder="0"
                placeholderTextColor={palette.text.tertiary}
                style={[
                  styles.input,
                  TABULAR_NUMS_STYLE,
                  {
                    backgroundColor: palette.bg.surface,
                    borderColor: palette.border.hairline,
                    color: palette.text.primary,
                  },
                ]}
              />
            </View>

            <View style={styles.fieldGroup}>
              <Text style={[TYPOGRAPHY.caption, { color: palette.text.secondary }]}>
                {t('bills.fieldCycle')}
              </Text>
              <View style={styles.cycleRow}>
                {CYCLES.map((c) => {
                  const active = cycle === c;
                  return (
                    <TouchableOpacity
                      key={c}
                      onPress={() => setCycle(c)}
                      accessibilityRole="button"
                      style={[
                        styles.cycleChip,
                        {
                          backgroundColor: active ? palette.accent.primary : palette.bg.surface,
                          borderColor: active ? palette.accent.primary : palette.border.hairline,
                        },
                      ]}
                    >
                      <Text
                        style={[
                          styles.cycleChipText,
                          { color: active ? palette.accent.onPrimary : palette.text.primary },
                        ]}
                      >
                        {t(`bills.cycle.${c}`)}
                      </Text>
                    </TouchableOpacity>
                  );
                })}
              </View>
            </View>

            <View style={styles.fieldGroup}>
              <Text style={[TYPOGRAPHY.caption, { color: palette.text.secondary }]}>
                {t('bills.fieldDueDate')}
              </Text>
              <TextInput
                value={dueDate}
                onChangeText={setDueDate}
                placeholder="2026-12-01"
                placeholderTextColor={palette.text.tertiary}
                style={[
                  styles.input,
                  TABULAR_NUMS_STYLE,
                  {
                    backgroundColor: palette.bg.surface,
                    borderColor: palette.border.hairline,
                    color: palette.text.primary,
                  },
                ]}
              />
            </View>

            <View
              style={[
                styles.switchCard,
                { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
              ]}
            >
              <View style={styles.switchRow}>
                <Text style={[TYPOGRAPHY.body, { color: palette.text.primary, flex: 1 }]}>
                  {t('bills.fieldFreeTrial')}
                </Text>
                <Switch
                  value={isFreeTrial}
                  onValueChange={setIsFreeTrial}
                  trackColor={{ false: palette.border.strong, true: palette.semantic.warning }}
                />
              </View>
              <View
                style={[
                  styles.switchRow,
                  {
                    borderTopWidth: StyleSheet.hairlineWidth,
                    borderTopColor: palette.border.hairline,
                    paddingTop: SPACING.md,
                  },
                ]}
              >
                <Text style={[TYPOGRAPHY.body, { color: palette.text.primary, flex: 1 }]}>
                  {t('bills.fieldRemind')}
                </Text>
                <Switch
                  value={remindEnabled}
                  onValueChange={setRemindEnabled}
                  trackColor={{ false: palette.border.strong, true: palette.accent.primary }}
                />
              </View>
            </View>

            <TouchableOpacity
              onPress={() => void handleSaveBill()}
              accessibilityRole="button"
              style={[styles.saveModalBtn, { backgroundColor: palette.accent.primary }]}
            >
              <Text style={[styles.saveModalBtnText, { color: palette.accent.onPrimary }]}>
                {t('common.save')}
              </Text>
            </TouchableOpacity>
          </ScrollView>
        </SafeAreaView>
      </Modal>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safe: {
    flex: 1,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: SPACING.pageX,
    paddingVertical: SPACING.md,
  },
  addPill: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    borderWidth: 1,
    borderRadius: RADIUS.pill,
    paddingHorizontal: 14,
    minHeight: 38,
  },
  addPillText: {
    fontSize: 13,
    fontWeight: '700',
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
  summaryAmount: {
    fontSize: 20,
    fontWeight: '700',
  },
  section: {
    gap: SPACING.sm,
  },
  trialCard: {
    borderRadius: RADIUS.cardLg,
    borderWidth: 1,
    borderLeftWidth: 4,
    padding: SPACING.base,
    gap: SPACING.sm,
  },
  trialTopRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: SPACING.sm,
  },
  trialIconTitle: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.sm,
    flex: 1,
  },
  daysPill: {
    borderRadius: RADIUS.pill,
    paddingHorizontal: 10,
    paddingVertical: 4,
  },
  daysPillText: {
    fontSize: 11,
    fontWeight: '700',
  },
  trialActions: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginTop: 4,
  },
  smallActionBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    borderRadius: RADIUS.pill,
    paddingHorizontal: 12,
    minHeight: 34,
  },
  smallActionText: {
    fontSize: 12,
    fontWeight: '600',
  },
  iconActionBtn: {
    minWidth: MIN_TOUCH_TARGET,
    minHeight: 34,
    alignItems: 'flex-end',
    justifyContent: 'center',
  },
  groupCard: {
    borderRadius: RADIUS.cardLg,
    borderWidth: 1,
    overflow: 'hidden',
  },
  billRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: SPACING.base,
    paddingVertical: SPACING.md,
    gap: SPACING.md,
  },
  billInfo: {
    flex: 1,
    gap: 2,
  },
  billRight: {
    alignItems: 'flex-end',
    gap: 4,
  },
  billMiniBtns: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.md,
  },
  modalHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: SPACING.pageX,
    paddingVertical: SPACING.md,
  },
  closeBtn: {
    width: MIN_TOUCH_TARGET,
    height: MIN_TOUCH_TARGET,
    borderRadius: MIN_TOUCH_TARGET / 2,
    alignItems: 'center',
    justifyContent: 'center',
  },
  modalScroll: {
    paddingHorizontal: SPACING.pageX,
    paddingBottom: SPACING.xxl,
    gap: SPACING.base,
  },
  catalogRow: {
    gap: SPACING.sm,
    paddingVertical: SPACING.xs,
  },
  catalogChip: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    borderWidth: 1,
    borderRadius: RADIUS.pill,
    paddingHorizontal: 12,
    minHeight: 36,
  },
  catalogChipText: {
    fontSize: 12,
    fontWeight: '600',
  },
  fieldGroup: {
    gap: 6,
  },
  input: {
    borderWidth: 1,
    borderRadius: RADIUS.control,
    paddingHorizontal: SPACING.base,
    height: 48,
    fontSize: 15,
    fontWeight: '500',
  },
  cycleRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: SPACING.sm,
  },
  cycleChip: {
    borderWidth: 1,
    borderRadius: RADIUS.pill,
    paddingHorizontal: 14,
    minHeight: 38,
    alignItems: 'center',
    justifyContent: 'center',
  },
  cycleChipText: {
    fontSize: 13,
    fontWeight: '600',
  },
  switchCard: {
    borderWidth: 1,
    borderRadius: RADIUS.cardLg,
    padding: SPACING.base,
    gap: SPACING.md,
  },
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: SPACING.md,
  },
  saveModalBtn: {
    minHeight: 52,
    borderRadius: RADIUS.cardSm,
    alignItems: 'center',
    justifyContent: 'center',
    marginTop: SPACING.sm,
  },
  saveModalBtnText: {
    fontSize: 15,
    fontWeight: '700',
  },
});
