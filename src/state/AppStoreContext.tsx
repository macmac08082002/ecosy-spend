/**
 * Ecosy Spend — Reactive Offline-First App Store Context
 *
 * Bridges expo-sqlite repository, FX cache, AdMob UMP + RevenueCat monetization,
 * bilingual i18n, theme tokens, and haptic feedback into a clean zero-flicker state tree.
 */

import React, { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { Platform, useColorScheme } from 'react-native';
import * as Haptics from 'expo-haptics';
import {
  addDaysToCalendarDate,
  formatCalendarDate,
  SUBSCRIPTION_CATALOG,
  type RecurringBill,
} from '../core/bills';
import { t as translate, type AppLocale, type TranslationKey } from '../core/i18n';
import { isCurrencyCode, type CurrencyCode } from '../core/money';
import {
  openExpoSpendRepository,
  type Category,
  type CreateBillInput,
  type CreateTransactionInput,
  type SpendRepository,
  type TransactionRecord,
  type Wallet,
} from '../db/repository';
import { buildJsonBackup, buildTransactionsCsv } from '../services/export';
import { buildFxRateLookup, syncLiveFxRates, type FxRateLookup } from '../services/fx';
import {
  isRewardedExportUnlocked,
  MonetizationService,
  type MonetizationState,
  type ProPlanId,
} from '../services/monetization';
import { telemetry } from '../services/notifications';
import {
  getPalette,
  type ColorPalette,
  type ResolvedThemeMode,
  type ThemePreference,
} from '../theme/tokens';

export interface AppStoreValue {
  readonly isReady: boolean;
  readonly isOffline: boolean;
  readonly onboardingCompleted: boolean;
  readonly locale: AppLocale;
  readonly themePreference: ThemePreference;
  readonly resolvedTheme: ResolvedThemeMode;
  readonly palette: ColorPalette;
  readonly baseCurrency: CurrencyCode;
  readonly monthlyBudgetMinor: number;
  readonly selectedMonthKey: string; // YYYY-MM
  readonly activeWalletId: string | null; // null = All Wallets
  readonly firstInstallDate: string;
  readonly biometricLockEnabled: boolean;
  readonly eveningReminderEnabled: boolean;
  readonly wallets: readonly Wallet[];
  readonly categories: readonly Category[];
  readonly transactions: readonly TransactionRecord[];
  readonly allTransactionsCount: number;
  readonly recurringBills: readonly RecurringBill[];
  readonly fxLookup: FxRateLookup;
  readonly monetization: MonetizationState;
  readonly adUnits: {
    readonly banner: string;
    readonly native: string;
    readonly rewarded: string;
    readonly isUsingTestUnits: boolean;
  };
  readonly canExportNow: boolean;

  t: (key: TranslationKey, params?: Readonly<Record<string, string | number>>) => string;
  setLocale: (next: AppLocale) => Promise<void>;
  setThemePreference: (next: ThemePreference) => Promise<void>;
  setBaseCurrency: (next: CurrencyCode) => Promise<void>;
  setSelectedMonthKey: (monthKey: string) => void;
  setActiveWalletId: (walletId: string | null) => void;
  setBiometricLockEnabled: (enabled: boolean) => Promise<void>;
  setEveningReminderEnabled: (enabled: boolean) => Promise<void>;
  completeOnboarding: (params: {
    currency: CurrencyCode;
    monthlyBudgetMinor: number;
    selectedCatalogSlugs: readonly string[];
  }) => Promise<void>;
  addTransaction: (input: CreateTransactionInput) => Promise<TransactionRecord>;
  removeTransaction: (id: string) => Promise<void>;
  addRecurringBill: (input: CreateBillInput) => Promise<RecurringBill>;
  removeRecurringBill: (id: string) => Promise<void>;
  markBillPaid: (billId: string) => Promise<void>;
  refreshFxRates: () => Promise<boolean>;
  purchasePro: (planId: ProPlanId) => Promise<void>;
  restorePro: () => Promise<boolean>;
  unlockExportViaRewardedAd: () => Promise<boolean>;
  openUmpPrivacyOptions: () => Promise<void>;
  generateCsvExport: () => string;
  generateJsonBackup: () => string;
  triggerHaptic: (kind?: 'light' | 'medium' | 'success') => void;
}

const AppStoreContext = createContext<AppStoreValue | null>(null);

function currentMonthKey(): string {
  return formatCalendarDate(new Date()).slice(0, 7);
}

export function AppStoreProvider({ children }: { readonly children: React.ReactNode }) {
  const systemScheme = useColorScheme();
  const repoRef = useRef<SpendRepository | null>(null);
  const monetizationRef = useRef<MonetizationService>(
    new MonetizationService(Platform.OS === 'ios' ? 'ios' : 'android', false),
  );

  const [isReady, setIsReady] = useState(false);
  const [isOffline, setIsOffline] = useState(false);
  const [onboardingCompleted, setOnboardingCompleted] = useState(false);
  const [locale, setLocaleState] = useState<AppLocale>('vi');
  const [themePreference, setThemePreferenceState] = useState<ThemePreference>('system');
  const [baseCurrency, setBaseCurrencyState] = useState<CurrencyCode>('VND');
  const [monthlyBudgetMinor, setMonthlyBudgetMinorState] = useState<number>(12_000_000);
  const [selectedMonthKey, setSelectedMonthKey] = useState<string>(currentMonthKey());
  const [activeWalletId, setActiveWalletId] = useState<string | null>(null);
  const [firstInstallDate, setFirstInstallDate] = useState<string>(formatCalendarDate(new Date()));
  const [biometricLockEnabled, setBiometricLockState] = useState(false);
  const [eveningReminderEnabled, setEveningReminderState] = useState(true);

  const [wallets, setWallets] = useState<Wallet[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [transactions, setTransactions] = useState<TransactionRecord[]>([]);
  const [allTransactionsCount, setAllTransactionsCount] = useState(0);
  const [recurringBills, setRecurringBills] = useState<RecurringBill[]>([]);
  const [fxLookup, setFxLookup] = useState<FxRateLookup>(() => buildFxRateLookup([]));
  const [monetization, setMonetization] = useState<MonetizationState>(() =>
    monetizationRef.current.getState(),
  );

  const triggerHaptic = useCallback((kind: 'light' | 'medium' | 'success' = 'light') => {
    if (Platform.OS === 'web') return;
    if (kind === 'success') {
      void Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success).catch(() => {});
    } else if (kind === 'medium') {
      void Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium).catch(() => {});
    } else {
      void Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light).catch(() => {});
    }
  }, []);

  const hydrateFromRepo = useCallback(async (repo: SpendRepository) => {
    const [allSettings, wList, cList, txList, bList, fxEntries] = await Promise.all([
      repo.getAllSettings(),
      repo.listWallets(),
      repo.listCategories(),
      repo.listTransactions(),
      repo.listRecurringBills(),
      repo.listFxRates(),
    ]);

    setOnboardingCompleted(allSettings.onboarding_completed === '1');
    if (allSettings.locale === 'en' || allSettings.locale === 'vi') {
      setLocaleState(allSettings.locale);
    }
    if (
      allSettings.theme === 'light' ||
      allSettings.theme === 'dark' ||
      allSettings.theme === 'system'
    ) {
      setThemePreferenceState(allSettings.theme);
    }
    if (allSettings.base_currency && isCurrencyCode(allSettings.base_currency)) {
      setBaseCurrencyState(allSettings.base_currency);
    }
    if (allSettings.monthly_budget_minor) {
      const parsed = Number.parseInt(allSettings.monthly_budget_minor, 10);
      if (Number.isSafeInteger(parsed) && parsed > 0) {
        setMonthlyBudgetMinorState(parsed);
      }
    }
    if (allSettings.first_install_date) {
      setFirstInstallDate(allSettings.first_install_date);
    }
    setBiometricLockState(allSettings.biometric_lock === '1');
    setEveningReminderState(allSettings.evening_reminder !== '0');

    const persistedPro = allSettings.is_pro === '1';
    const unlockUntil = allSettings.rewarded_export_until ?? null;
    monetizationRef.current.setPersistedState({
      isPro: persistedPro,
      rewardedExportUnlockUntilIso: unlockUntil,
    });
    const umpState = await monetizationRef.current.initializeUmpConsent();
    setMonetization(umpState);

    setWallets(wList);
    setCategories(cList);
    setTransactions(txList);
    setAllTransactionsCount(txList.length);
    setRecurringBills(bList);
    setFxLookup(buildFxRateLookup(fxEntries));
  }, []);

  useEffect(() => {
    let mounted = true;
    (async () => {
      try {
        const repo = await openExpoSpendRepository('VND');
        if (!mounted) return;
        repoRef.current = repo;
        await hydrateFromRepo(repo);
        setIsReady(true);

        // Background non-blocking FX sync; silently keeps offline SQLite cache on failure
        const fxRes = await syncLiveFxRates(repo);
        if (!mounted) return;
        setIsOffline(fxRes.offlineFallback);
        if (fxRes.ok) {
          const updatedFx = await repo.listFxRates();
          if (mounted) setFxLookup(buildFxRateLookup(updatedFx));
        }
      } catch (err) {
        telemetry.recordNonFatalError('AppStoreProvider.init', err);
        if (mounted) setIsReady(true);
      }
    })();

    return () => {
      mounted = false;
    };
  }, [hydrateFromRepo]);

  const resolvedTheme: ResolvedThemeMode =
    themePreference === 'system' ? (systemScheme === 'dark' ? 'dark' : 'light') : themePreference;

  const palette = useMemo(() => getPalette(resolvedTheme), [resolvedTheme]);

  const t = useCallback(
    (key: TranslationKey, params?: Readonly<Record<string, string | number>>) =>
      translate(locale, key, params),
    [locale],
  );

  const setLocale = useCallback(async (next: AppLocale) => {
    setLocaleState(next);
    await repoRef.current?.setSetting('locale', next);
  }, []);

  const setThemePreference = useCallback(async (next: ThemePreference) => {
    setThemePreferenceState(next);
    await repoRef.current?.setSetting('theme', next);
  }, []);

  const setBaseCurrency = useCallback(async (next: CurrencyCode) => {
    setBaseCurrencyState(next);
    const repo = repoRef.current;
    if (repo) {
      await repo.setSetting('base_currency', next);
      await repo.updateWalletCurrency('wallet_main', next);
      setWallets(await repo.listWallets());
    }
  }, []);

  const setBiometricLockEnabled = useCallback(async (enabled: boolean) => {
    setBiometricLockState(enabled);
    await repoRef.current?.setSetting('biometric_lock', enabled ? '1' : '0');
  }, []);

  const setEveningReminderEnabled = useCallback(async (enabled: boolean) => {
    setEveningReminderState(enabled);
    await repoRef.current?.setSetting('evening_reminder', enabled ? '1' : '0');
  }, []);

  const completeOnboarding = useCallback(
    async (params: {
      currency: CurrencyCode;
      monthlyBudgetMinor: number;
      selectedCatalogSlugs: readonly string[];
    }) => {
      const repo = repoRef.current;
      setBaseCurrencyState(params.currency);
      setMonthlyBudgetMinorState(params.monthlyBudgetMinor);
      setOnboardingCompleted(true);

      if (repo) {
        await repo.setSetting('base_currency', params.currency);
        await repo.setSetting('monthly_budget_minor', String(params.monthlyBudgetMinor));
        await repo.setSetting('onboarding_completed', '1');
        await repo.updateWalletCurrency('wallet_main', params.currency);

        const todayIso = formatCalendarDate(new Date());
        for (let idx = 0; idx < params.selectedCatalogSlugs.length; idx += 1) {
          const slug = params.selectedCatalogSlugs[idx];
          const item = SUBSCRIPTION_CATALOG.find((c) => c.slug === slug);
          if (!item) continue;
          const dueInDays = item.popularTrial ? 2 + idx : 5 + idx * 3;
          const amountMinor =
            params.currency === 'VND' ? item.defaultAmountVnd : item.defaultAmountUsdCents;
          await repo.createRecurringBill({
            catalogSlug: item.slug,
            title: locale === 'vi' ? item.titleVi : item.title,
            amountMinor,
            currencyCode: params.currency === 'VND' ? 'VND' : 'USD',
            billingCycle: item.defaultCycle,
            isFreeTrial: Boolean(item.popularTrial && idx === 0),
            nextDueDate: addDaysToCalendarDate(todayIso, dueInDays),
            remindDaysBefore: [3, 1],
            iconKey: item.iconKey,
          });
        }
        setWallets(await repo.listWallets());
        setRecurringBills(await repo.listRecurringBills());
      }

      telemetry.track('onboarding_completed', {
        currency: params.currency,
        bills_count: params.selectedCatalogSlugs.length,
      });
      triggerHaptic('success');
    },
    [locale, triggerHaptic],
  );

  const addTransaction = useCallback(
    async (input: CreateTransactionInput): Promise<TransactionRecord> => {
      const repo = repoRef.current;
      if (!repo) {
        throw new Error('Database is still initializing');
      }
      const created = await repo.createTransaction(input);
      const updated = await repo.listTransactions();
      setTransactions(updated);
      setAllTransactionsCount(updated.length);
      if (updated.length === 1) {
        telemetry.track('first_expense_logged', { currency: input.currencyCode });
      }
      triggerHaptic('success');
      return created;
    },
    [triggerHaptic],
  );

  const removeTransaction = useCallback(
    async (id: string) => {
      const repo = repoRef.current;
      if (!repo) return;
      await repo.deleteTransaction(id);
      const updated = await repo.listTransactions();
      setTransactions(updated);
      setAllTransactionsCount(updated.length);
      triggerHaptic('light');
    },
    [triggerHaptic],
  );

  const addRecurringBill = useCallback(
    async (input: CreateBillInput): Promise<RecurringBill> => {
      const repo = repoRef.current;
      if (!repo) throw new Error('Database is still initializing');
      const created = await repo.createRecurringBill(input);
      const updated = await repo.listRecurringBills();
      setRecurringBills(updated);
      if (updated.length === 1) {
        telemetry.track('first_bill_added', { is_trial: input.isFreeTrial });
      }
      triggerHaptic('success');
      return created;
    },
    [triggerHaptic],
  );

  const removeRecurringBill = useCallback(
    async (id: string) => {
      const repo = repoRef.current;
      if (!repo) return;
      await repo.deleteRecurringBill(id);
      setRecurringBills(await repo.listRecurringBills());
      triggerHaptic('light');
    },
    [triggerHaptic],
  );

  const markBillPaid = useCallback(
    async (billId: string) => {
      const repo = repoRef.current;
      if (!repo) return;
      const defaultWalletId = activeWalletId ?? wallets[0]?.id ?? 'wallet_main';
      await repo.markBillPaidAndAdvance(billId, defaultWalletId);
      const [nextBills, nextTxs] = await Promise.all([
        repo.listRecurringBills(),
        repo.listTransactions(),
      ]);
      setRecurringBills(nextBills);
      setTransactions(nextTxs);
      setAllTransactionsCount(nextTxs.length);
      triggerHaptic('success');
    },
    [activeWalletId, triggerHaptic, wallets],
  );

  const refreshFxRates = useCallback(async (): Promise<boolean> => {
    const repo = repoRef.current;
    if (!repo) return false;
    const res = await syncLiveFxRates(repo);
    setIsOffline(res.offlineFallback);
    if (res.ok) {
      setFxLookup(buildFxRateLookup(await repo.listFxRates()));
    }
    return res.ok;
  }, []);

  const purchasePro = useCallback(
    async (planId: ProPlanId) => {
      const res = await monetizationRef.current.purchasePlan(planId);
      if (res.ok) {
        setMonetization(monetizationRef.current.getState());
        await repoRef.current?.setSetting('is_pro', '1');
        telemetry.track('iap_purchased', { plan_id: planId, mode: res.mode });
        triggerHaptic('success');
      }
    },
    [triggerHaptic],
  );

  const restorePro = useCallback(async (): Promise<boolean> => {
    const persisted = (await repoRef.current?.getSetting('is_pro')) === '1';
    const res = await monetizationRef.current.restorePurchases(persisted);
    setMonetization(monetizationRef.current.getState());
    return res.restored;
  }, []);

  const unlockExportViaRewardedAd = useCallback(async (): Promise<boolean> => {
    const res = await monetizationRef.current.showRewardedAdForExport();
    if (res.rewarded) {
      setMonetization(monetizationRef.current.getState());
      if (res.unlockUntilIso) {
        await repoRef.current?.setSetting('rewarded_export_until', res.unlockUntilIso);
      }
      telemetry.track('ad_rewarded_completed', { reward: 'export_24h' });
      triggerHaptic('success');
    }
    return res.rewarded;
  }, [triggerHaptic]);

  const openUmpPrivacyOptions = useCallback(async () => {
    const updated = await monetizationRef.current.openPrivacyOptionsForm();
    setMonetization(updated);
  }, []);

  const generateCsvExport = useCallback(
    () => buildTransactionsCsv({ transactions, wallets, categories, locale }),
    [categories, locale, transactions, wallets],
  );

  const generateJsonBackup = useCallback(
    () => buildJsonBackup({ wallets, categories, transactions, recurringBills }),
    [categories, recurringBills, transactions, wallets],
  );

  const adUnits = useMemo(() => monetizationRef.current.getResolvedUnits(), []);
  const canExportNow = isRewardedExportUnlocked(
    monetization.isPro,
    monetization.rewardedExportUnlockUntilIso,
  );

  const value: AppStoreValue = useMemo(
    () => ({
      isReady,
      isOffline,
      onboardingCompleted,
      locale,
      themePreference,
      resolvedTheme,
      palette,
      baseCurrency,
      monthlyBudgetMinor,
      selectedMonthKey,
      activeWalletId,
      firstInstallDate,
      biometricLockEnabled,
      eveningReminderEnabled,
      wallets,
      categories,
      transactions,
      allTransactionsCount,
      recurringBills,
      fxLookup,
      monetization,
      adUnits,
      canExportNow,
      t,
      setLocale,
      setThemePreference,
      setBaseCurrency,
      setSelectedMonthKey,
      setActiveWalletId,
      setBiometricLockEnabled,
      setEveningReminderEnabled,
      completeOnboarding,
      addTransaction,
      removeTransaction,
      addRecurringBill,
      removeRecurringBill,
      markBillPaid,
      refreshFxRates,
      purchasePro,
      restorePro,
      unlockExportViaRewardedAd,
      openUmpPrivacyOptions,
      generateCsvExport,
      generateJsonBackup,
      triggerHaptic,
    }),
    [
      activeWalletId,
      adUnits,
      addRecurringBill,
      addTransaction,
      allTransactionsCount,
      baseCurrency,
      biometricLockEnabled,
      canExportNow,
      categories,
      completeOnboarding,
      eveningReminderEnabled,
      firstInstallDate,
      fxLookup,
      generateCsvExport,
      generateJsonBackup,
      isOffline,
      isReady,
      locale,
      markBillPaid,
      monetization,
      monthlyBudgetMinor,
      onboardingCompleted,
      openUmpPrivacyOptions,
      palette,
      purchasePro,
      recurringBills,
      refreshFxRates,
      removeRecurringBill,
      removeTransaction,
      resolvedTheme,
      restorePro,
      selectedMonthKey,
      setBaseCurrency,
      setBiometricLockEnabled,
      setEveningReminderEnabled,
      setLocale,
      setThemePreference,
      t,
      themePreference,
      transactions,
      triggerHaptic,
      unlockExportViaRewardedAd,
      wallets,
    ],
  );

  return <AppStoreContext.Provider value={value}>{children}</AppStoreContext.Provider>;
}

export function useAppStore(): AppStoreValue {
  const ctx = useContext(AppStoreContext);
  if (!ctx) {
    throw new Error('useAppStore must be used inside AppStoreProvider');
  }
  return ctx;
}
