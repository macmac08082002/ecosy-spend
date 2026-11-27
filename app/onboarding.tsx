/**
 * S1 — 20-Second Value Onboarding (Zero-Login, Instant Annual Fixed Burn Aha! Moment)
 */

import React, { useMemo, useState } from 'react';
import {
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  TouchableOpacity,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import { ArrowRight, BellRing, Check, Globe } from 'lucide-react-native';
import { CategoryIcon } from '../src/components/CategoryIcon';
import { normalizeToAnnualMinor, SUBSCRIPTION_CATALOG } from '../src/core/bills';
import {
  formatMoney,
  parseMajorToMinor,
  type CurrencyCode,
} from '../src/core/money';
import { useAppStore } from '../src/state/AppStoreContext';
import {
  ICON_STROKE_WIDTH,
  MIN_TOUCH_TARGET,
  RADIUS,
  SPACING,
  TABULAR_NUMS_STYLE,
  TYPOGRAPHY,
} from '../src/theme/tokens';

const ONBOARDING_CURRENCIES: readonly CurrencyCode[] = [
  'VND',
  'USD',
  'EUR',
  'GBP',
  'JPY',
  'SGD',
];

const QUICK_PICKS_SLUGS = [
  'netflix',
  'icloud-plus',
  'spotify',
  'chatgpt-plus',
  'youtube-premium',
  'internet-fiber',
  'rent-housing',
  'electricity-evn',
] as const;

export default function OnboardingScreen() {
  const router = useRouter();
  const { palette, locale, setLocale, t, completeOnboarding, triggerHaptic } = useAppStore();

  const [currency, setCurrency] = useState<CurrencyCode>(locale === 'vi' ? 'VND' : 'USD');
  const [budgetInput, setBudgetInput] = useState<string>(locale === 'vi' ? '12000000' : '2500');
  const [selectedSlugs, setSelectedSlugs] = useState<string[]>(['icloud-plus', 'netflix']);
  const [submitting, setSubmitting] = useState(false);

  const catalogOptions = useMemo(
    () => SUBSCRIPTION_CATALOG.filter((item) => (QUICK_PICKS_SLUGS as readonly string[]).includes(item.slug)),
    [],
  );

  const annualPreviewMinor = useMemo(() => {
    return selectedSlugs.reduce((sum, slug) => {
      const item = SUBSCRIPTION_CATALOG.find((c) => c.slug === slug);
      if (!item) return sum;
      const amt = currency === 'VND' ? item.defaultAmountVnd : item.defaultAmountUsdCents;
      return sum + normalizeToAnnualMinor(amt, item.defaultCycle);
    }, 0);
  }, [currency, selectedSlugs]);

  const handleCurrencySelect = (code: CurrencyCode) => {
    triggerHaptic('light');
    setCurrency(code);
    if (code === 'VND') setBudgetInput('12000000');
    else if (code === 'JPY') setBudgetInput('250000');
    else setBudgetInput('2500');
  };

  const toggleSlug = (slug: string) => {
    triggerHaptic('light');
    setSelectedSlugs((prev) =>
      prev.includes(slug) ? prev.filter((s) => s !== slug) : [...prev, slug],
    );
  };

  const handleFinish = async (skipBills = false) => {
    if (submitting) return;
    setSubmitting(true);
    try {
      let parsedBudget = currency === 'VND' ? 12_000_000 : 250_000;
      try {
        const candidate = parseMajorToMinor(budgetInput, currency);
        if (candidate > 0) parsedBudget = candidate;
      } catch {
        // Fallback safely to default monthly target
      }
      await completeOnboarding({
        currency,
        monthlyBudgetMinor: parsedBudget,
        selectedCatalogSlugs: skipBills ? [] : selectedSlugs,
      });
      router.replace('/(tabs)');
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <SafeAreaView style={[styles.safe, { backgroundColor: palette.bg.canvas }]}>
      <View style={styles.topRow}>
        <TouchableOpacity
          onPress={() => void setLocale(locale === 'vi' ? 'en' : 'vi')}
          accessibilityRole="button"
          style={[
            styles.langPill,
            { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
          ]}
        >
          <Globe size={14} color={palette.text.secondary} strokeWidth={ICON_STROKE_WIDTH} />
          <Text style={[styles.langText, { color: palette.text.primary }]}>
            {locale === 'vi' ? 'Tiếng Việt' : 'English'}
          </Text>
        </TouchableOpacity>

        <TouchableOpacity
          onPress={() => void handleFinish(true)}
          accessibilityRole="button"
          style={styles.skipBtn}
        >
          <Text style={[styles.skipText, { color: palette.text.secondary }]}>
            {t('onboarding.skip')}
          </Text>
        </TouchableOpacity>
      </View>

      <ScrollView
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
      >
        <View style={styles.headerBlock}>
          <Text style={[TYPOGRAPHY.microLabel, { color: palette.accent.primary }]}>
            {t('onboarding.eyebrow')}
          </Text>
          <Text style={[TYPOGRAPHY.screenTitle, { color: palette.text.primary, marginTop: 6 }]}>
            {t('onboarding.title')}
          </Text>
          <Text
            style={[
              TYPOGRAPHY.bodyRegular,
              { color: palette.text.secondary, marginTop: SPACING.sm },
            ]}
          >
            {t('onboarding.subtitle')}
          </Text>
        </View>

        {/* Step 1: Currency */}
        <View style={styles.section}>
          <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.secondary }]}>
            {t('onboarding.stepCurrency')}
          </Text>
          <View style={styles.chipWrap}>
            {ONBOARDING_CURRENCIES.map((code) => {
              const active = currency === code;
              return (
                <TouchableOpacity
                  key={code}
                  onPress={() => handleCurrencySelect(code)}
                  accessibilityRole="button"
                  style={[
                    styles.currencyChip,
                    {
                      backgroundColor: active ? palette.accent.primary : palette.bg.surface,
                      borderColor: active ? palette.accent.primary : palette.border.hairline,
                    },
                  ]}
                >
                  <Text
                    style={[
                      styles.currencyChipText,
                      { color: active ? palette.accent.onPrimary : palette.text.primary },
                    ]}
                  >
                    {code}
                  </Text>
                </TouchableOpacity>
              );
            })}
          </View>
        </View>

        {/* Step 2: Monthly Target Budget */}
        <View style={styles.section}>
          <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.secondary }]}>
            {t('onboarding.stepBudget')}
          </Text>
          <View
            style={[
              styles.inputRow,
              {
                backgroundColor: palette.bg.surface,
                borderColor: palette.border.hairline,
              },
            ]}
          >
            <Text style={[styles.inputPrefix, { color: palette.text.tertiary }]}>{currency}</Text>
            <TextInput
              value={budgetInput}
              onChangeText={setBudgetInput}
              keyboardType="numeric"
              style={[styles.budgetInput, TABULAR_NUMS_STYLE, { color: palette.text.primary }]}
              placeholder="0"
              placeholderTextColor={palette.text.tertiary}
            />
          </View>
        </View>

        {/* Step 3: Tap-to-pick Recurring Services */}
        <View style={styles.section}>
          <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.secondary }]}>
            {t('onboarding.stepRecurring')}
          </Text>
          <Text style={[TYPOGRAPHY.caption, { color: palette.text.tertiary, marginTop: 2 }]}>
            {t('onboarding.stepRecurringHint')}
          </Text>
          <View style={styles.catalogGrid}>
            {catalogOptions.map((item) => {
              const selected = selectedSlugs.includes(item.slug);
              const priceMinor =
                currency === 'VND' ? item.defaultAmountVnd : item.defaultAmountUsdCents;
              const priceCurr: CurrencyCode = currency === 'VND' ? 'VND' : 'USD';
              return (
                <TouchableOpacity
                  key={item.slug}
                  onPress={() => toggleSlug(item.slug)}
                  accessibilityRole="button"
                  style={[
                    styles.catalogTile,
                    {
                      backgroundColor: selected ? palette.accent.primarySoft : palette.bg.surface,
                      borderColor: selected ? palette.accent.primary : palette.border.hairline,
                    },
                  ]}
                >
                  <View style={styles.catalogTileTop}>
                    <CategoryIcon
                      iconKey={item.iconKey}
                      size={18}
                      color={selected ? palette.accent.primary : palette.text.secondary}
                    />
                    {selected ? (
                      <Check
                        size={15}
                        color={palette.accent.primary}
                        strokeWidth={2.2}
                      />
                    ) : null}
                  </View>
                  <Text
                    numberOfLines={1}
                    style={[styles.catalogTitle, { color: palette.text.primary }]}
                  >
                    {locale === 'vi' ? item.titleVi : item.title}
                  </Text>
                  <Text
                    style={[
                      styles.catalogPrice,
                      TABULAR_NUMS_STYLE,
                      { color: palette.text.secondary },
                    ]}
                  >
                    {formatMoney(priceMinor, priceCurr)}
                  </Text>
                </TouchableOpacity>
              );
            })}
          </View>
        </View>

        {/* Instant Aha! Moment Preview Card */}
        <View
          style={[
            styles.previewCard,
            {
              backgroundColor: palette.bg.surface,
              borderColor: palette.border.hairline,
            },
          ]}
        >
          <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
            {t('onboarding.previewTitle')}
          </Text>
          <Text
            style={[
              TYPOGRAPHY.heroBalance,
              { color: palette.text.primary, marginTop: 4 },
            ]}
          >
            {formatMoney(annualPreviewMinor, currency === 'VND' ? 'VND' : 'USD')}
          </Text>
          <View style={styles.previewAlertRow}>
            <BellRing size={14} color={palette.accent.primary} strokeWidth={ICON_STROKE_WIDTH} />
            <Text style={[styles.previewAlertText, { color: palette.text.secondary }]}>
              {t('onboarding.previewAlerts')}
            </Text>
          </View>
        </View>
      </ScrollView>

      <View
        style={[
          styles.footer,
          {
            backgroundColor: palette.bg.canvas,
            borderTopColor: palette.border.hairline,
          },
        ]}
      >
        <TouchableOpacity
          onPress={() => void handleFinish(false)}
          disabled={submitting}
          accessibilityRole="button"
          style={[styles.primaryCta, { backgroundColor: palette.accent.primary }]}
        >
          <Text style={[styles.primaryCtaText, { color: palette.accent.onPrimary }]}>
            {t('onboarding.ctaStart')}
          </Text>
          <ArrowRight size={18} color={palette.accent.onPrimary} strokeWidth={2} />
        </TouchableOpacity>
      </View>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safe: {
    flex: 1,
  },
  topRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: SPACING.pageX,
    paddingTop: SPACING.sm,
    paddingBottom: SPACING.xs,
  },
  langPill: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    borderWidth: 1,
    borderRadius: RADIUS.pill,
    paddingHorizontal: 12,
    minHeight: 36,
  },
  langText: {
    fontSize: 12,
    fontWeight: '600',
  },
  skipBtn: {
    minHeight: MIN_TOUCH_TARGET,
    justifyContent: 'center',
    paddingHorizontal: SPACING.sm,
  },
  skipText: {
    fontSize: 13,
    fontWeight: '600',
  },
  scrollContent: {
    paddingHorizontal: SPACING.pageX,
    paddingBottom: SPACING.xxl,
    gap: SPACING.sectionGap,
  },
  headerBlock: {
    paddingTop: SPACING.sm,
  },
  section: {
    gap: SPACING.sm,
  },
  chipWrap: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: SPACING.sm,
  },
  currencyChip: {
    minHeight: 40,
    paddingHorizontal: 16,
    borderRadius: RADIUS.pill,
    borderWidth: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  currencyChipText: {
    fontSize: 13,
    fontWeight: '700',
  },
  inputRow: {
    flexDirection: 'row',
    alignItems: 'center',
    borderWidth: 1,
    borderRadius: RADIUS.control,
    paddingHorizontal: SPACING.base,
    height: 52,
    gap: SPACING.md,
  },
  inputPrefix: {
    fontSize: 13,
    fontWeight: '700',
  },
  budgetInput: {
    flex: 1,
    fontSize: 20,
    fontWeight: '700',
  },
  catalogGrid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: SPACING.sm,
    marginTop: SPACING.xs,
  },
  catalogTile: {
    width: '48%',
    borderRadius: RADIUS.cardSm,
    borderWidth: 1,
    padding: SPACING.md,
    gap: 6,
  },
  catalogTileTop: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  catalogTitle: {
    fontSize: 14,
    fontWeight: '600',
  },
  catalogPrice: {
    fontSize: 12,
    fontWeight: '500',
  },
  previewCard: {
    borderRadius: RADIUS.cardLg,
    borderWidth: 1,
    padding: SPACING.base,
  },
  previewAlertRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.sm,
    marginTop: SPACING.sm,
  },
  previewAlertText: {
    fontSize: 12,
    flex: 1,
  },
  footer: {
    paddingHorizontal: SPACING.pageX,
    paddingVertical: SPACING.md,
    borderTopWidth: StyleSheet.hairlineWidth,
  },
  primaryCta: {
    minHeight: 52,
    borderRadius: RADIUS.cardSm,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: SPACING.sm,
  },
  primaryCtaText: {
    fontSize: 15,
    fontWeight: '700',
  },
});
