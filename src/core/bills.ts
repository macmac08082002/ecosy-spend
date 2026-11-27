/**
 * Ecosy Spend — Recurring Bills & Free-Trial Radar Engine
 *
 * Computes exact monthly/annual fixed burn in integer minor units,
 * calendar-day countdowns immune to DST drift, T-3/T-1 alert windows,
 * and prioritizes Free Trials Ending Soon above standard renewals.
 */

import {
  assertSafeMinorInteger,
  convertMinorUnits,
  type CurrencyCode,
} from './money';

export type BillingCycle = 'weekly' | 'monthly' | 'quarterly' | 'yearly';

export interface RecurringBill {
  readonly id: string;
  readonly catalogSlug: string | null;
  readonly title: string;
  readonly amountMinor: number;
  readonly currencyCode: CurrencyCode;
  readonly billingCycle: BillingCycle;
  readonly isFreeTrial: boolean;
  readonly nextDueDate: string; // YYYY-MM-DD
  readonly remindDaysBefore: readonly number[]; // e.g., [3, 1]
  readonly autoLogExpense: boolean;
  readonly isActive: boolean;
  readonly iconKey: string;
  readonly categoryId: string | null;
}

export type BillAlertSeverity =
  | 'overdue'
  | 'due_today'
  | 'urgent_t1'
  | 'remind_t3'
  | 'upcoming_7d'
  | 'scheduled';

export interface BillStatusSummary {
  readonly bill: RecurringBill;
  readonly daysLeft: number;
  readonly severity: BillAlertSeverity;
  readonly shouldTriggerReminder: boolean;
  readonly monthlyEquivalentMinor: number;
  readonly annualEquivalentMinor: number;
}

export interface BillsBurnSummary {
  readonly baseCurrency: CurrencyCode;
  readonly monthlyFixedMinor: number;
  readonly annualBurnMinor: number;
  readonly activeCount: number;
  readonly freeTrialCount: number;
  readonly dueWithin5DaysCount: number;
  readonly dueWithin7DaysCount: number;
  readonly topUrgentBill: BillStatusSummary | null;
}

/**
 * Normalize a single bill's amount to monthly minor units (integer rounded).
 */
export function normalizeToMonthlyMinor(amountMinor: number, cycle: BillingCycle): number {
  assertSafeMinorInteger(amountMinor, 'billAmountMinor');
  switch (cycle) {
    case 'weekly':
      return Math.round((amountMinor * 52) / 12);
    case 'monthly':
      return amountMinor;
    case 'quarterly':
      return Math.round(amountMinor / 3);
    case 'yearly':
      return Math.round(amountMinor / 12);
  }
}

/**
 * Normalize a single bill's amount to annual minor units (exact integer).
 */
export function normalizeToAnnualMinor(amountMinor: number, cycle: BillingCycle): number {
  assertSafeMinorInteger(amountMinor, 'billAmountMinor');
  switch (cycle) {
    case 'weekly':
      return amountMinor * 52;
    case 'monthly':
      return amountMinor * 12;
    case 'quarterly':
      return amountMinor * 4;
    case 'yearly':
      return amountMinor;
  }
}

/**
 * Parse YYYY-MM-DD into UTC midnight epoch days to guarantee DST-safe calendar day math.
 */
function toUtcDayNumber(isoDate: string): number {
  const match = /^(\d{4})-(\d{2})-(\d{2})/.exec(isoDate.trim());
  if (!match) {
    throw new Error(`Invalid ISO calendar date (expected YYYY-MM-DD): "${isoDate}"`);
  }
  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);
  return Math.floor(Date.UTC(year, month - 1, day) / 86_400_000);
}

export function formatCalendarDate(date: Date): string {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

export function addDaysToCalendarDate(isoDate: string, deltaDays: number): string {
  const dayNum = toUtcDayNumber(isoDate) + deltaDays;
  const d = new Date(dayNum * 86_400_000);
  const y = d.getUTCFullYear();
  const m = String(d.getUTCMonth() + 1).padStart(2, '0');
  const day = String(d.getUTCDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

/**
 * Signed integer calendar days until a bill's next due date.
 * 0 = due today, 1 = tomorrow (T-1), 3 = in 3 days (T-3), negative = overdue.
 */
export function daysUntilDue(
  nextDueDateIso: string,
  referenceDate: Date | string = new Date(),
): number {
  const refIso = typeof referenceDate === 'string' ? referenceDate : formatCalendarDate(referenceDate);
  return toUtcDayNumber(nextDueDateIso) - toUtcDayNumber(refIso);
}

/**
 * Classify a bill's urgency for Radar badges, Home Alert Strip, and Notification Scheduler.
 */
export function classifyBillAlert(
  daysLeft: number,
  remindDaysBefore: readonly number[],
  isFreeTrial: boolean,
): { readonly severity: BillAlertSeverity; readonly shouldTriggerReminder: boolean } {
  const matchesConfiguredWindow = remindDaysBefore.includes(daysLeft);

  if (daysLeft < 0) {
    return { severity: 'overdue', shouldTriggerReminder: true };
  }
  if (daysLeft === 0) {
    return { severity: 'due_today', shouldTriggerReminder: true };
  }
  if (daysLeft === 1) {
    return { severity: 'urgent_t1', shouldTriggerReminder: matchesConfiguredWindow || isFreeTrial };
  }
  if (daysLeft <= 3) {
    return { severity: 'remind_t3', shouldTriggerReminder: matchesConfiguredWindow || (isFreeTrial && daysLeft <= 3) };
  }
  if (daysLeft <= 7) {
    return { severity: 'upcoming_7d', shouldTriggerReminder: matchesConfiguredWindow };
  }
  return { severity: 'scheduled', shouldTriggerReminder: matchesConfiguredWindow };
}

/**
 * Build enriched status summaries and sort by Studio Radar priority:
 * 1. Free Trials ending soonest (isFreeTrial === true) always surface first.
 * 2. Overdue & due-soon bills ordered ascending by daysLeft.
 * 3. Tie-breaker: higher annual burn first.
 */
export function evaluateAndSortBills(
  bills: readonly RecurringBill[],
  referenceDate: Date | string = new Date(),
): BillStatusSummary[] {
  const active = bills.filter((b) => b.isActive);
  const enriched: BillStatusSummary[] = active.map((bill) => {
    const dLeft = daysUntilDue(bill.nextDueDate, referenceDate);
    const { severity, shouldTriggerReminder } = classifyBillAlert(
      dLeft,
      bill.remindDaysBefore,
      bill.isFreeTrial,
    );
    return {
      bill,
      daysLeft: dLeft,
      severity,
      shouldTriggerReminder,
      monthlyEquivalentMinor: normalizeToMonthlyMinor(bill.amountMinor, bill.billingCycle),
      annualEquivalentMinor: normalizeToAnnualMinor(bill.amountMinor, bill.billingCycle),
    };
  });

  enriched.sort((a, b) => {
    // Priority 1: Free trials always rank above standard bills so users never get trap-charged
    if (a.bill.isFreeTrial !== b.bill.isFreeTrial) {
      return a.bill.isFreeTrial ? -1 : 1;
    }
    // Priority 2: Soonest due date first
    if (a.daysLeft !== b.daysLeft) {
      return a.daysLeft - b.daysLeft;
    }
    // Priority 3: Higher annual burn first
    return b.annualEquivalentMinor - a.annualEquivalentMinor;
  });

  return enriched;
}

/**
 * Compute aggregate monthly & annual fixed burn converted into the user's base currency.
 */
export function computeBillsBurnSummary(
  bills: readonly RecurringBill[],
  baseCurrency: CurrencyCode,
  getFxRate: (from: CurrencyCode, to: CurrencyCode) => number,
  referenceDate: Date | string = new Date(),
): BillsBurnSummary {
  const sorted = evaluateAndSortBills(bills, referenceDate);

  let monthlyFixedMinor = 0;
  let annualBurnMinor = 0;
  let freeTrialCount = 0;
  let dueWithin5DaysCount = 0;
  let dueWithin7DaysCount = 0;

  for (const item of sorted) {
    const rate = item.bill.currencyCode === baseCurrency ? 1 : getFxRate(item.bill.currencyCode, baseCurrency);
    const convertedMonthly = convertMinorUnits(
      item.monthlyEquivalentMinor,
      item.bill.currencyCode,
      baseCurrency,
      rate,
    );
    const convertedAnnual = convertMinorUnits(
      item.annualEquivalentMinor,
      item.bill.currencyCode,
      baseCurrency,
      rate,
    );
    monthlyFixedMinor += convertedMonthly;
    annualBurnMinor += convertedAnnual;

    if (item.bill.isFreeTrial) freeTrialCount += 1;
    if (item.daysLeft <= 5) dueWithin5DaysCount += 1;
    if (item.daysLeft <= 7) dueWithin7DaysCount += 1;
  }

  const urgentCandidate = sorted.find((s) => s.daysLeft <= 5) ?? null;

  return {
    baseCurrency,
    monthlyFixedMinor,
    annualBurnMinor,
    activeCount: sorted.length,
    freeTrialCount,
    dueWithin5DaysCount,
    dueWithin7DaysCount,
    topUrgentBill: urgentCandidate,
  };
}

/**
 * Advance a bill's due date to the next cycle with proper month-end clamping
 * (e.g., 2026-01-31 monthly -> 2026-02-28).
 */
export function advanceBillDueDate(currentDueIso: string, cycle: BillingCycle): string {
  const match = /^(\d{4})-(\d{2})-(\d{2})/.exec(currentDueIso.trim());
  if (!match) {
    throw new Error(`Invalid due date: "${currentDueIso}"`);
  }
  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);

  if (cycle === 'weekly') {
    return addDaysToCalendarDate(currentDueIso, 7);
  }

  const addMonths = cycle === 'monthly' ? 1 : cycle === 'quarterly' ? 3 : 12;
  const targetZeroMonth = month - 1 + addMonths;
  const nextYear = year + Math.floor(targetZeroMonth / 12);
  const nextMonthZero = ((targetZeroMonth % 12) + 12) % 12;
  const maxDayInTargetMonth = new Date(Date.UTC(nextYear, nextMonthZero + 1, 0)).getUTCDate();
  const clampedDay = Math.min(day, maxDayInTargetMonth);

  return `${nextYear}-${String(nextMonthZero + 1).padStart(2, '0')}-${String(clampedDay).padStart(2, '0')}`;
}

// =============================================================================
// Curated VN + Global Recurring Services Catalog (Strictly Lucide Icon Keys)
// =============================================================================

export interface SubscriptionCatalogItem {
  readonly slug: string;
  readonly title: string;
  readonly titleVi: string;
  readonly iconKey: string;
  readonly defaultCycle: BillingCycle;
  readonly defaultAmountVnd: number;
  readonly defaultAmountUsdCents: number;
  readonly popularTrial?: boolean;
  readonly region: 'global' | 'vn';
}

export const SUBSCRIPTION_CATALOG: readonly SubscriptionCatalogItem[] = [
  {
    slug: 'netflix',
    title: 'Netflix',
    titleVi: 'Netflix',
    iconKey: 'tv',
    defaultCycle: 'monthly',
    defaultAmountVnd: 108_000,
    defaultAmountUsdCents: 1549,
    region: 'global',
  },
  {
    slug: 'icloud-plus',
    title: 'iCloud+',
    titleVi: 'iCloud+',
    iconKey: 'cloud',
    defaultCycle: 'monthly',
    defaultAmountVnd: 79_000,
    defaultAmountUsdCents: 299,
    region: 'global',
  },
  {
    slug: 'spotify',
    title: 'Spotify Premium',
    titleVi: 'Spotify Premium',
    iconKey: 'music',
    defaultCycle: 'monthly',
    defaultAmountVnd: 59_000,
    defaultAmountUsdCents: 1199,
    popularTrial: true,
    region: 'global',
  },
  {
    slug: 'chatgpt-plus',
    title: 'ChatGPT Plus',
    titleVi: 'ChatGPT Plus',
    iconKey: 'cpu',
    defaultCycle: 'monthly',
    defaultAmountVnd: 520_000,
    defaultAmountUsdCents: 2000,
    region: 'global',
  },
  {
    slug: 'youtube-premium',
    title: 'YouTube Premium',
    titleVi: 'YouTube Premium',
    iconKey: 'play-circle',
    defaultCycle: 'monthly',
    defaultAmountVnd: 79_000,
    defaultAmountUsdCents: 1399,
    popularTrial: true,
    region: 'global',
  },
  {
    slug: 'notion-plus',
    title: 'Notion Plus',
    titleVi: 'Notion Plus',
    iconKey: 'file-text',
    defaultCycle: 'monthly',
    defaultAmountVnd: 250_000,
    defaultAmountUsdCents: 1000,
    popularTrial: true,
    region: 'global',
  },
  {
    slug: 'claude-pro',
    title: 'Claude Pro',
    titleVi: 'Claude Pro',
    iconKey: 'terminal',
    defaultCycle: 'monthly',
    defaultAmountVnd: 520_000,
    defaultAmountUsdCents: 2000,
    region: 'global',
  },
  {
    slug: 'google-one',
    title: 'Google One',
    titleVi: 'Google One',
    iconKey: 'hard-drive',
    defaultCycle: 'monthly',
    defaultAmountVnd: 45_000,
    defaultAmountUsdCents: 199,
    popularTrial: true,
    region: 'global',
  },
  {
    slug: 'adobe-cc',
    title: 'Adobe Creative Cloud',
    titleVi: 'Adobe Creative Cloud',
    iconKey: 'layers',
    defaultCycle: 'monthly',
    defaultAmountVnd: 1_350_000,
    defaultAmountUsdCents: 5999,
    popularTrial: true,
    region: 'global',
  },
  {
    slug: 'microsoft-365',
    title: 'Microsoft 365',
    titleVi: 'Microsoft 365',
    iconKey: 'briefcase',
    defaultCycle: 'yearly',
    defaultAmountVnd: 1_699_000,
    defaultAmountUsdCents: 6999,
    popularTrial: true,
    region: 'global',
  },
  {
    slug: 'github-copilot',
    title: 'GitHub Copilot',
    titleVi: 'GitHub Copilot',
    iconKey: 'code-2',
    defaultCycle: 'monthly',
    defaultAmountVnd: 255_000,
    defaultAmountUsdCents: 1000,
    popularTrial: true,
    region: 'global',
  },
  {
    slug: 'apple-one',
    title: 'Apple One',
    titleVi: 'Apple One',
    iconKey: 'smartphone',
    defaultCycle: 'monthly',
    defaultAmountVnd: 239_000,
    defaultAmountUsdCents: 1995,
    popularTrial: true,
    region: 'global',
  },
  {
    slug: 'internet-fiber',
    title: 'Home Internet / Fiber',
    titleVi: 'Internet FPT / Viettel',
    iconKey: 'wifi',
    defaultCycle: 'monthly',
    defaultAmountVnd: 220_000,
    defaultAmountUsdCents: 6500,
    region: 'vn',
  },
  {
    slug: 'rent-housing',
    title: 'Rent / Housing',
    titleVi: 'Tiền thuê nhà / Chung cư',
    iconKey: 'home',
    defaultCycle: 'monthly',
    defaultAmountVnd: 6_500_000,
    defaultAmountUsdCents: 150000,
    region: 'vn',
  },
  {
    slug: 'electricity-evn',
    title: 'Electricity Bill',
    titleVi: 'Tiền điện EVN',
    iconKey: 'zap',
    defaultCycle: 'monthly',
    defaultAmountVnd: 650_000,
    defaultAmountUsdCents: 9500,
    region: 'vn',
  },
  {
    slug: 'water-utility',
    title: 'Water Utility',
    titleVi: 'Tiền nước sinh hoạt',
    iconKey: 'droplets',
    defaultCycle: 'monthly',
    defaultAmountVnd: 150_000,
    defaultAmountUsdCents: 3500,
    region: 'vn',
  },
  {
    slug: 'mobile-plan',
    title: 'Mobile Data Plan',
    titleVi: 'Gói cước 4G/5G di động',
    iconKey: 'phone',
    defaultCycle: 'monthly',
    defaultAmountVnd: 120_000,
    defaultAmountUsdCents: 4500,
    region: 'vn',
  },
  {
    slug: 'gym-membership',
    title: 'Gym & Fitness',
    titleVi: 'Phòng tập Gym / Fitness',
    iconKey: 'dumbbell',
    defaultCycle: 'monthly',
    defaultAmountVnd: 500_000,
    defaultAmountUsdCents: 4900,
    region: 'global',
  },
  {
    slug: 'health-insurance',
    title: 'Health Insurance',
    titleVi: 'Bảo hiểm sức khỏe',
    iconKey: 'shield-check',
    defaultCycle: 'yearly',
    defaultAmountVnd: 4_200_000,
    defaultAmountUsdCents: 180000,
    region: 'global',
  },
  {
    slug: 'domain-hosting',
    title: 'Domain & Cloud VPS',
    titleVi: 'Tên miền & Máy chủ Cloud',
    iconKey: 'server',
    defaultCycle: 'yearly',
    defaultAmountVnd: 350_000,
    defaultAmountUsdCents: 1500,
    region: 'global',
  },
];
