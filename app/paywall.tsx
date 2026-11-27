/**
 * S6 — Ecosy Pro Paywall (Editorial Obsidian Ink Showcase)
 *
 * 100% transparent, zero fake countdowns, Apple Guideline 3.1.2 compliant:
 * Restore Purchases · Terms of Service · Privacy Policy links in footer,
 * Lifetime (One-Time) + Annual + Monthly plans routed exclusively via StoreKit/Play Billing.
 */

import React, { useEffect, useState } from 'react';
import {
  Alert,
  Linking,
  ScrollView,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import {
  Ban,
  BellRing,
  Check,
  FileSpreadsheet,
  Globe,
  ShieldCheck,
  SlidersHorizontal,
  X,
} from 'lucide-react-native';
import { getRuntimeConfig } from '../src/config/env';
import { PRO_PLANS, type ProPlanId } from '../src/services/monetization';
import { telemetry } from '../src/services/notifications';
import { useAppStore } from '../src/state/AppStoreContext';
import {
  DARK_PALETTE,
  ICON_STROKE_WIDTH,
  MIN_TOUCH_TARGET,
  RADIUS,
  SPACING,
  TABULAR_NUMS_STYLE,
  TYPOGRAPHY,
} from '../src/theme/tokens';

export default function PaywallScreen() {
  const router = useRouter();
  const { locale, baseCurrency, monetization, purchasePro, restorePro, triggerHaptic, t } =
    useAppStore();
  const [selectedPlan, setSelectedPlan] = useState<ProPlanId>('pro_lifetime');
  const [busy, setBusy] = useState(false);

  // Paywall intentionally showcases Obsidian Ink dark surface for calm editorial contrast
  const p = DARK_PALETTE;
  const cfg = getRuntimeConfig();

  useEffect(() => {
    telemetry.track('paywall_viewed', { is_pro: monetization.isPro });
  }, [monetization.isPro]);

  const benefits = [
    {
      icon: Ban,
      title: t('paywall.benefit1Title'),
      sub: t('paywall.benefit1Sub'),
    },
    {
      icon: Globe,
      title: t('paywall.benefit2Title'),
      sub: t('paywall.benefit2Sub'),
    },
    {
      icon: FileSpreadsheet,
      title: t('paywall.benefit3Title'),
      sub: t('paywall.benefit3Sub'),
    },
    {
      icon: BellRing,
      title: t('paywall.benefit4Title'),
      sub: t('paywall.benefit4Sub'),
    },
    {
      icon: SlidersHorizontal,
      title: t('paywall.benefit5Title'),
      sub: t('paywall.benefit5Sub'),
    },
  ];

  const handlePurchase = async () => {
    if (busy) return;
    setBusy(true);
    try {
      await purchasePro(selectedPlan);
      router.back();
    } finally {
      setBusy(false);
    }
  };

  const handleRestore = async () => {
    const ok = await restorePro();
    Alert.alert(
      t('paywall.restore'),
      ok
        ? t('paywall.activeBanner')
        : locale === 'vi'
          ? 'Không tìm thấy giao dịch Ecosy Pro trước đó trên tài khoản này.'
          : 'No prior Ecosy Pro purchase found for this store account.',
    );
  };

  const getPlanCopy = (id: ProPlanId) => {
    if (id === 'pro_lifetime') {
      return {
        title: t('paywall.planLifetime'),
        badge: t('paywall.planLifetimeBadge'),
        sub: t('paywall.planLifetimeSub'),
      };
    }
    if (id === 'pro_annual') {
      return {
        title: t('paywall.planAnnual'),
        badge: t('paywall.planAnnualBadge'),
        sub: t('paywall.planAnnualSub'),
      };
    }
    return {
      title: t('paywall.planMonthly'),
      badge: null,
      sub: t('paywall.planMonthlySub'),
    };
  };

  return (
    <SafeAreaView style={[styles.safe, { backgroundColor: p.bg.canvas }]}>
      <View style={styles.topBar}>
        <View style={[styles.emblem, { backgroundColor: p.accent.primarySoft }]}>
          <ShieldCheck size={20} color={p.accent.primary} strokeWidth={ICON_STROKE_WIDTH} />
        </View>
        <TouchableOpacity
          onPress={() => router.back()}
          accessibilityRole="button"
          accessibilityLabel={t('common.close')}
          style={[styles.closeBtn, { backgroundColor: p.bg.surfaceSubtle }]}
        >
          <X size={18} color={p.text.primary} strokeWidth={ICON_STROKE_WIDTH} />
        </TouchableOpacity>
      </View>

      <ScrollView
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
      >
        <View style={styles.headerBlock}>
          <Text style={[TYPOGRAPHY.screenTitle, { color: p.text.primary, fontSize: 28, lineHeight: 34 }]}>
            {t('paywall.title')}
          </Text>
          <Text style={[TYPOGRAPHY.bodyRegular, { color: p.text.secondary, marginTop: 8 }]}>
            {t('paywall.subtitle')}
          </Text>
        </View>

        {monetization.isPro ? (
          <View
            style={[
              styles.activeProBox,
              { backgroundColor: p.accent.primarySoft, borderColor: p.accent.primary },
            ]}
          >
            <Check size={18} color={p.accent.primary} strokeWidth={2.2} />
            <Text style={[styles.activeProText, { color: p.accent.primary }]}>
              {t('paywall.activeBanner')}
            </Text>
          </View>
        ) : null}

        {/* 5 Crisp Benefit Rows */}
        <View
          style={[
            styles.benefitsCard,
            { backgroundColor: p.bg.surface, borderColor: p.border.hairline },
          ]}
        >
          {benefits.map((b, idx) => {
            const IconComp = b.icon;
            return (
              <View
                key={b.title}
                style={[
                  styles.benefitRow,
                  idx > 0 && {
                    borderTopWidth: StyleSheet.hairlineWidth,
                    borderTopColor: p.border.hairline,
                  },
                ]}
              >
                <IconComp size={18} color={p.accent.primary} strokeWidth={ICON_STROKE_WIDTH} />
                <View style={styles.benefitTextCol}>
                  <Text style={[TYPOGRAPHY.body, { color: p.text.primary }]}>{b.title}</Text>
                  <Text style={[TYPOGRAPHY.caption, { color: p.text.secondary }]}>{b.sub}</Text>
                </View>
              </View>
            );
          })}
        </View>

        {/* 3 Transparent Plan Cards (Lifetime, Annual, Monthly) */}
        <View style={styles.plansStack}>
          {PRO_PLANS.map((plan) => {
            const active = selectedPlan === plan.id;
            const copy = getPlanCopy(plan.id);
            const displayPrice =
              baseCurrency === 'VND' ? plan.displayPriceVnd : plan.displayPriceUsd;

            return (
              <TouchableOpacity
                key={plan.id}
                onPress={() => {
                  triggerHaptic('light');
                  setSelectedPlan(plan.id);
                }}
                accessibilityRole="button"
                style={[
                  styles.planCard,
                  {
                    backgroundColor: active ? p.bg.surfaceSubtle : p.bg.surface,
                    borderColor: active ? p.accent.primary : p.border.hairline,
                    borderWidth: active ? 1.5 : 1,
                  },
                ]}
              >
                {copy.badge ? (
                  <View style={[styles.planBadge, { backgroundColor: p.accent.primarySoft }]}>
                    <Text style={[styles.planBadgeText, { color: p.accent.primary }]}>
                      {copy.badge}
                    </Text>
                  </View>
                ) : null}

                <View style={styles.planTopRow}>
                  <Text style={[TYPOGRAPHY.sectionTitle, { color: p.text.primary }]}>
                    {copy.title}
                  </Text>
                  <Text
                    style={[
                      styles.planPrice,
                      TABULAR_NUMS_STYLE,
                      { color: active ? p.accent.primary : p.text.primary },
                    ]}
                  >
                    {displayPrice}
                  </Text>
                </View>
                <Text style={[TYPOGRAPHY.caption, { color: p.text.secondary }]}>{copy.sub}</Text>
              </TouchableOpacity>
            );
          })}
        </View>

        {/* Primary CTA */}
        <TouchableOpacity
          onPress={() => void handlePurchase()}
          disabled={busy || monetization.isPro}
          accessibilityRole="button"
          style={[
            styles.continueCta,
            { backgroundColor: p.accent.primary, opacity: monetization.isPro ? 0.5 : 1 },
          ]}
        >
          <Text style={[styles.continueCtaText, { color: p.accent.onPrimary }]}>
            {t('paywall.ctaContinue')}
          </Text>
        </TouchableOpacity>

        {/* Mandatory Apple 3.1.2 / Google Play Footer Links */}
        <View style={styles.footerLinks}>
          <TouchableOpacity onPress={() => void handleRestore()} accessibilityRole="button">
            <Text style={[styles.footerLinkText, { color: p.text.secondary }]}>
              {t('paywall.restore')}
            </Text>
          </TouchableOpacity>
          <Text style={{ color: p.text.tertiary }}>·</Text>
          <TouchableOpacity
            onPress={() => void Linking.openURL(cfg.termsUrl)}
            accessibilityRole="button"
          >
            <Text style={[styles.footerLinkText, { color: p.text.secondary }]}>
              {t('paywall.terms')}
            </Text>
          </TouchableOpacity>
          <Text style={{ color: p.text.tertiary }}>·</Text>
          <TouchableOpacity
            onPress={() => void Linking.openURL(cfg.privacyUrl)}
            accessibilityRole="button"
          >
            <Text style={[styles.footerLinkText, { color: p.text.secondary }]}>
              {t('paywall.privacy')}
            </Text>
          </TouchableOpacity>
        </View>

        <Text style={[styles.legalNote, { color: p.text.tertiary }]}>
          {t('paywall.legalNote')}
        </Text>
      </ScrollView>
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
    paddingTop: SPACING.md,
  },
  emblem: {
    width: 40,
    height: 40,
    borderRadius: 12,
    alignItems: 'center',
    justifyContent: 'center',
  },
  closeBtn: {
    width: MIN_TOUCH_TARGET,
    height: MIN_TOUCH_TARGET,
    borderRadius: MIN_TOUCH_TARGET / 2,
    alignItems: 'center',
    justifyContent: 'center',
  },
  scrollContent: {
    paddingHorizontal: SPACING.pageX,
    paddingTop: SPACING.md,
    paddingBottom: SPACING.xxl,
    gap: SPACING.sectionGap,
  },
  headerBlock: {},
  activeProBox: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.sm,
    borderWidth: 1,
    borderRadius: RADIUS.cardSm,
    padding: SPACING.md,
  },
  activeProText: {
    fontSize: 13,
    fontWeight: '600',
    flex: 1,
  },
  benefitsCard: {
    borderRadius: RADIUS.cardLg,
    borderWidth: 1,
    overflow: 'hidden',
  },
  benefitRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.md,
    paddingHorizontal: SPACING.base,
    paddingVertical: SPACING.md,
  },
  benefitTextCol: {
    flex: 1,
    gap: 2,
  },
  plansStack: {
    gap: SPACING.md,
  },
  planCard: {
    borderRadius: RADIUS.cardLg,
    padding: SPACING.base,
    gap: 6,
  },
  planBadge: {
    alignSelf: 'flex-start',
    borderRadius: RADIUS.pill,
    paddingHorizontal: 10,
    paddingVertical: 3,
    marginBottom: 2,
  },
  planBadgeText: {
    fontSize: 10,
    fontWeight: '700',
    letterSpacing: 0.4,
  },
  planTopRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  planPrice: {
    fontSize: 17,
    fontWeight: '700',
  },
  continueCta: {
    minHeight: 54,
    borderRadius: RADIUS.cardSm,
    alignItems: 'center',
    justifyContent: 'center',
  },
  continueCtaText: {
    fontSize: 16,
    fontWeight: '700',
  },
  footerLinks: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    flexWrap: 'wrap',
    gap: SPACING.sm,
  },
  footerLinkText: {
    fontSize: 12,
    fontWeight: '600',
  },
  legalNote: {
    fontSize: 11,
    lineHeight: 16,
    textAlign: 'center',
  },
});
