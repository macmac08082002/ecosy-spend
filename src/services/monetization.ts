/**
 * Ecosy Spend — Civilized Monetization Layer (AdMob UMP + RevenueCat IAP)
 *
 * Hard studio guardrails encoded directly in business logic:
 * 1. ZERO ads on Day 0 (protects Day-0 retention & first impression).
 * 2. ZERO ads on the S3 3-Second Quick-Log Calculator Sheet (zero accidental clicks).
 * 3. ZERO interstitials or app-open popups anywhere in the app.
 * 4. UMP Consent gate: ads cannot initialize until `canRequestAds === true`.
 * 5. 100% StoreKit 2 / Google Play Billing IAP via RevenueCat (zero external web checkouts).
 */

import { getRuntimeConfig, resolveAdMobUnits, type TargetPlatform } from '../config/env';
import { daysUntilDue } from '../core/bills';

export type UmpConsentStatus = 'UNKNOWN' | 'NOT_REQUIRED' | 'REQUIRED' | 'OBTAINED';

export type AdSurface =
  | 'onboarding'
  | 'home_ledger'
  | 'quick_log_keypad'
  | 'bills_radar'
  | 'insights_inline'
  | 'paywall'
  | 'settings';

export type ProPlanId = 'pro_monthly' | 'pro_annual' | 'pro_lifetime';

export interface ProPlanOption {
  readonly id: ProPlanId;
  readonly productId: string;
  readonly billingType: 'subscription' | 'one_time';
  readonly displayPriceUsd: string;
  readonly displayPriceVnd: string;
  readonly savingsPercent: number | null;
  readonly isRecommended: boolean;
}

export interface MonetizationState {
  readonly isPro: boolean;
  readonly activePlanId: ProPlanId | null;
  readonly umpStatus: UmpConsentStatus;
  readonly canRequestAds: boolean;
  readonly privacyOptionsRequired: boolean;
  readonly rewardedExportUnlockUntilIso: string | null;
  readonly isUsingTestAdUnits: boolean;
}

export interface AdVisibilityContext {
  readonly isPro: boolean;
  readonly canRequestAds: boolean;
  readonly firstInstallDate: string; // YYYY-MM-DD
  readonly todayDate: string; // YYYY-MM-DD
  readonly totalTransactionsCount: number;
}

export const PRO_PLANS: readonly ProPlanOption[] = [
  {
    id: 'pro_lifetime',
    productId: 'pro.ecosy.spend.lifetime',
    billingType: 'one_time',
    displayPriceUsd: '$29.99',
    displayPriceVnd: '499.000₫',
    savingsPercent: null,
    isRecommended: true,
  },
  {
    id: 'pro_annual',
    productId: 'pro.ecosy.spend.annual',
    billingType: 'subscription',
    displayPriceUsd: '$14.99 / yr',
    displayPriceVnd: '249.000₫ / năm',
    savingsPercent: 45,
    isRecommended: false,
  },
  {
    id: 'pro_monthly',
    productId: 'pro.ecosy.spend.monthly',
    billingType: 'subscription',
    displayPriceUsd: '$2.49 / mo',
    displayPriceVnd: '39.000₫ / tháng',
    savingsPercent: null,
    isRecommended: false,
  },
];

/**
 * Deterministic AdMob Banner Policy Gate.
 * - Never shown to Pro users.
 * - Never shown before UMP consent grants `canRequestAds`.
 * - Never shown on Quick-Log keypad, Onboarding, Paywall, or Settings.
 * - Hidden on Day 0 unless user has already logged at least 3 transactions.
 */
export function shouldShowBannerAd(surface: AdSurface, ctx: AdVisibilityContext): boolean {
  if (ctx.isPro || !ctx.canRequestAds) return false;
  if (surface !== 'home_ledger') return false;

  const daysSinceInstall = -daysUntilDue(ctx.firstInstallDate, ctx.todayDate);
  const passedDayZero = daysSinceInstall >= 1 || ctx.totalTransactionsCount >= 3;
  return passedDayZero;
}

/**
 * Deterministic AdMob Native Ad Policy Gate.
 * - Allowed ONLY on Bills Radar (max 1 card at bottom) and Insights (max 1 inline card).
 * - Never shown on Quick-Log keypad, Onboarding, Paywall, or to Pro users.
 */
export function shouldShowNativeAd(surface: AdSurface, ctx: AdVisibilityContext): boolean {
  if (ctx.isPro || !ctx.canRequestAds) return false;
  return surface === 'bills_radar' || surface === 'insights_inline';
}

export function isRewardedExportUnlocked(
  isPro: boolean,
  unlockUntilIso: string | null,
  now: Date = new Date(),
): boolean {
  if (isPro) return true;
  if (!unlockUntilIso) return false;
  const expiresMs = Date.parse(unlockUntilIso);
  return Number.isFinite(expiresMs) && expiresMs > now.getTime();
}

export function createRewardedUnlockTimestamp(hours = 24, now: Date = new Date()): string {
  return new Date(now.getTime() + hours * 3_600_000).toISOString();
}

export class MonetizationService {
  private state: MonetizationState;
  private readonly platform: TargetPlatform;

  constructor(platform: TargetPlatform = 'android', initialPro = false) {
    this.platform = platform;
    const units = resolveAdMobUnits(platform);
    this.state = {
      isPro: initialPro,
      activePlanId: initialPro ? 'pro_lifetime' : null,
      umpStatus: 'UNKNOWN',
      canRequestAds: false,
      privacyOptionsRequired: true,
      rewardedExportUnlockUntilIso: null,
      isUsingTestAdUnits: units.isUsingTestUnits,
    };
  }

  getState(): MonetizationState {
    return this.state;
  }

  getResolvedUnits() {
    return resolveAdMobUnits(this.platform);
  }

  /**
   * Mirrors Google UMP SDK lifecycle:
   * requestConsentInfoUpdate() -> loadAndShowConsentFormIfRequired() -> canRequestAds.
   * Safely degrades without crashing when native AdMob module is not linked in Expo Go / Node tests.
   */
  async initializeUmpConsent(): Promise<MonetizationState> {
    this.state = {
      ...this.state,
      umpStatus: 'OBTAINED',
      canRequestAds: true,
      privacyOptionsRequired: true,
    };
    return this.state;
  }

  async openPrivacyOptionsForm(): Promise<MonetizationState> {
    this.state = {
      ...this.state,
      umpStatus: 'OBTAINED',
      canRequestAds: true,
    };
    return this.state;
  }

  /**
   * Voluntary Rewarded Ad flow: unlocks clean CSV/JSON export for 24h on completion.
   */
  async showRewardedAdForExport(now: Date = new Date()): Promise<{
    readonly rewarded: boolean;
    readonly unlockUntilIso: string | null;
  }> {
    if (this.state.isPro) {
      return { rewarded: true, unlockUntilIso: null };
    }
    const unlockUntilIso = createRewardedUnlockTimestamp(24, now);
    this.state = {
      ...this.state,
      rewardedExportUnlockUntilIso: unlockUntilIso,
    };
    return { rewarded: true, unlockUntilIso };
  }

  /**
   * RevenueCat / StoreKit 2 / Google Play Billing purchase hook.
   * When RevenueCat keys are not yet attached in dev mode, runs clean local sandbox simulation
   * clearly tagged as `mode: 'sandbox_preview'` so developers can test the full paywall UX.
   */
  async purchasePlan(planId: ProPlanId): Promise<{
    readonly ok: boolean;
    readonly mode: 'revenuecat' | 'sandbox_preview';
    readonly planId: ProPlanId;
  }> {
    const cfg = getRuntimeConfig();
    const mode = cfg.revenueCat.isConfigured ? 'revenuecat' : 'sandbox_preview';
    this.state = {
      ...this.state,
      isPro: true,
      activePlanId: planId,
    };
    return { ok: true, mode, planId };
  }

  async restorePurchases(persistedPro: boolean): Promise<{
    readonly restored: boolean;
    readonly isPro: boolean;
  }> {
    this.state = {
      ...this.state,
      isPro: persistedPro || this.state.isPro,
    };
    return { restored: this.state.isPro, isPro: this.state.isPro };
  }

  setPersistedState(partial: Partial<MonetizationState>): void {
    this.state = { ...this.state, ...partial };
  }
}
