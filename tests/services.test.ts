import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { GOOGLE_OFFICIAL_TEST_AD_UNITS, resolveAdMobUnits } from '../src/config/env';
import type { RecurringBill } from '../src/core/bills';
import { buildJsonBackup, buildTransactionsCsv, parseJsonBackup } from '../src/services/export';
import {
  isRewardedExportUnlocked,
  MonetizationService,
  shouldShowBannerAd,
  shouldShowNativeAd,
} from '../src/services/monetization';
import {
  buildSmartNotificationPlan,
  enforceQuietHours,
  evaluateBudgetThresholdAlert,
  getWeeklyDigestFcmTopic,
  isWithinQuietHours,
} from '../src/services/notifications';

describe('Services — AdMob Policy, Quiet Hours Notifications & Local Export', () => {
  it('defaults strictly to Google Official Test Ad Units unless production keys are configured', () => {
    const devAndroid = resolveAdMobUnits('android', { env: 'development' });
    assert.equal(devAndroid.isUsingTestUnits, true);
    assert.equal(devAndroid.banner, GOOGLE_OFFICIAL_TEST_AD_UNITS.android.banner);

    const prodMissingKeys = resolveAdMobUnits('ios', { env: 'production' });
    assert.equal(prodMissingKeys.isUsingTestUnits, true);
    assert.equal(prodMissingKeys.banner, GOOGLE_OFFICIAL_TEST_AD_UNITS.ios.banner);

    const prodLive = resolveAdMobUnits('ios', {
      env: 'production',
      bannerProdId: 'ca-app-pub-1234567890123456/1111111111',
      nativeProdId: 'ca-app-pub-1234567890123456/2222222222',
      rewardedProdId: 'ca-app-pub-1234567890123456/3333333333',
    });
    assert.equal(prodLive.isUsingTestUnits, false);
    assert.equal(prodLive.banner, 'ca-app-pub-1234567890123456/1111111111');
  });

  it('enforces Day-0 suppression, ZERO ads on Quick-Log keypad, and UMP consent gate', async () => {
    // Hidden before UMP consent
    assert.equal(
      shouldShowBannerAd('home_ledger', {
        isPro: false,
        canRequestAds: false,
        firstInstallDate: '2026-11-20',
        todayDate: '2026-11-28',
        totalTransactionsCount: 10,
      }),
      false,
    );

    // Hidden on Day 0 with < 3 transactions
    assert.equal(
      shouldShowBannerAd('home_ledger', {
        isPro: false,
        canRequestAds: true,
        firstInstallDate: '2026-11-28',
        todayDate: '2026-11-28',
        totalTransactionsCount: 2,
      }),
      false,
    );

    // Visible on Day 2+ after UMP consent
    assert.equal(
      shouldShowBannerAd('home_ledger', {
        isPro: false,
        canRequestAds: true,
        firstInstallDate: '2026-11-27',
        todayDate: '2026-11-28',
        totalTransactionsCount: 1,
      }),
      true,
    );

    // NEVER visible on S3 Quick-Log keypad
    assert.equal(
      shouldShowBannerAd('quick_log_keypad', {
        isPro: false,
        canRequestAds: true,
        firstInstallDate: '2026-11-01',
        todayDate: '2026-11-28',
        totalTransactionsCount: 100,
      }),
      false,
    );
    assert.equal(
      shouldShowNativeAd('quick_log_keypad', {
        isPro: false,
        canRequestAds: true,
        firstInstallDate: '2026-11-01',
        todayDate: '2026-11-28',
        totalTransactionsCount: 100,
      }),
      false,
    );

    // Rewarded Ad 24h export unlock & Pro removal
    const svc = new MonetizationService('android', false);
    await svc.initializeUmpConsent();
    const reward = await svc.showRewardedAdForExport(new Date('2026-11-28T10:00:00.000Z'));
    assert.equal(reward.rewarded, true);
    assert.equal(
      isRewardedExportUnlocked(false, reward.unlockUntilIso, new Date('2026-11-28T12:00:00.000Z')),
      true,
    );
    assert.equal(
      isRewardedExportUnlocked(false, reward.unlockUntilIso, new Date('2026-11-29T11:00:00.000Z')),
      false,
    );
  });

  it('enforces Quiet Hours (22:00 - 07:30) and suppresses evening check-in if logged today', () => {
    const lateNight = new Date(2026, 10, 28, 23, 15, 0);
    assert.equal(isWithinQuietHours(lateNight), true);
    const shifted = enforceQuietHours(lateNight);
    assert.equal(shifted.getDate(), 29);
    assert.equal(shifted.getHours(), 7);
    assert.equal(shifted.getMinutes(), 30);

    const earlyMorning = new Date(2026, 10, 28, 6, 45, 0);
    assert.equal(isWithinQuietHours(earlyMorning), true);
    const shiftedMorning = enforceQuietHours(earlyMorning);
    assert.equal(shiftedMorning.getDate(), 28);
    assert.equal(shiftedMorning.getHours(), 7);
    assert.equal(shiftedMorning.getMinutes(), 30);

    const sampleBill: RecurringBill = {
      id: 'b1',
      catalogSlug: 'icloud-plus',
      title: 'iCloud+',
      amountMinor: 79_000,
      currencyCode: 'VND',
      billingCycle: 'monthly',
      isFreeTrial: false,
      nextDueDate: '2026-11-29',
      remindDaysBefore: [3, 1],
      autoLogExpense: false,
      isActive: true,
      iconKey: 'cloud',
      categoryId: 'cat_bills',
    };

    const whenNotLogged = buildSmartNotificationPlan({
      locale: 'vi',
      bills: [sampleBill],
      referenceDate: new Date(2026, 10, 28, 12, 0, 0),
      hasLoggedToday: false,
      eveningReminderEnabled: true,
    });
    assert.equal(whenNotLogged.some((n) => n.kind === 'bill_trial_alert'), true);
    assert.equal(whenNotLogged.some((n) => n.kind === 'evening_checkin'), true);

    const whenAlreadyLogged = buildSmartNotificationPlan({
      locale: 'vi',
      bills: [sampleBill],
      referenceDate: new Date(2026, 10, 28, 12, 0, 0),
      hasLoggedToday: true,
      eveningReminderEnabled: true,
    });
    assert.equal(whenAlreadyLogged.some((n) => n.kind === 'evening_checkin'), false);

    const budgetAlert = evaluateBudgetThresholdAlert({
      locale: 'en',
      categoryName: 'Dining',
      spentMinor: 85_000,
      budgetMinor: 100_000,
      currency: 'USD',
      now: new Date(2026, 10, 28, 14, 0, 0),
    });
    assert.ok(budgetAlert);
    assert.equal(budgetAlert.kind, 'budget_threshold');
    assert.equal(getWeeklyDigestFcmTopic('vi'), 'weekly_digest_vi');
    assert.equal(getWeeklyDigestFcmTopic('en'), 'weekly_digest_en');
  });

  it('exports RFC-4180 CSV with UTF-8 BOM + formula-injection guard and valid JSON backup', () => {
    const csv = buildTransactionsCsv({
      locale: 'vi',
      wallets: [
        {
          id: 'w1',
          name: 'Main',
          currencyCode: 'VND',
          initialBalanceMinor: 0,
          iconKey: 'wallet',
          colorToken: '#0F766E',
          isArchived: false,
          createdAt: '2026-11-28T00:00:00Z',
        },
      ],
      categories: [
        {
          id: 'cat_coffee',
          nameEn: 'Coffee',
          nameVi: 'Cà phê',
          type: 'expense',
          iconKey: 'coffee',
          colorToken: '#B45309',
          monthlyBudgetMinor: 1_000_000,
          sortOrder: 1,
        },
      ],
      transactions: [
        {
          id: 'tx1',
          walletId: 'w1',
          categoryId: 'cat_coffee',
          type: 'expense',
          amountMinor: 45_000,
          currencyCode: 'VND',
          fxRateToBase: 1,
          note: '=SUM(A1:A5)',
          receiptLocalUri: null,
          occurredAt: '2026-11-28T08:00:00Z',
          localDate: '2026-11-28',
          recurringRuleId: null,
          targetWalletId: null,
          createdAt: '2026-11-28T08:00:00Z',
          updatedAt: '2026-11-28T08:00:00Z',
        },
      ],
    });

    assert.equal(csv.startsWith('\uFEFF'), true);
    assert.equal(csv.includes("'=SUM(A1:A5)"), true);

    const backup = buildJsonBackup({
      wallets: [],
      categories: [],
      transactions: [],
      recurringBills: [],
    });
    const parsed = parseJsonBackup(backup);
    assert.equal(parsed.appId, 'pro.ecosy.spend');
    assert.equal(parsed.schemaVersion, 1);
  });
});
