import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import {
  advanceBillDueDate,
  classifyBillAlert,
  computeBillsBurnSummary,
  daysUntilDue,
  evaluateAndSortBills,
  normalizeToAnnualMinor,
  normalizeToMonthlyMinor,
  SUBSCRIPTION_CATALOG,
  type RecurringBill,
} from '../src/core/bills';

const SAMPLE_BILLS: RecurringBill[] = [
  {
    id: 'bill_netflix',
    catalogSlug: 'netflix',
    title: 'Netflix',
    amountMinor: 108_000,
    currencyCode: 'VND',
    billingCycle: 'monthly',
    isFreeTrial: false,
    nextDueDate: '2026-12-01', // 3 days from 2026-11-28 (T-3)
    remindDaysBefore: [3, 1],
    autoLogExpense: false,
    isActive: true,
    iconKey: 'tv',
    categoryId: 'cat_bills',
  },
  {
    id: 'bill_notion_trial',
    catalogSlug: 'notion-plus',
    title: 'Notion Plus Trial',
    amountMinor: 1000, // $10.00
    currencyCode: 'USD',
    billingCycle: 'monthly',
    isFreeTrial: true,
    nextDueDate: '2026-11-29', // 1 day from 2026-11-28 (T-1)
    remindDaysBefore: [3, 1],
    autoLogExpense: false,
    isActive: true,
    iconKey: 'file-text',
    categoryId: 'cat_bills',
  },
  {
    id: 'bill_domain',
    catalogSlug: 'domain-hosting',
    title: 'Domain Annual',
    amountMinor: 1200, // $12.00 / yr -> $1.00 / mo
    currencyCode: 'USD',
    billingCycle: 'yearly',
    isFreeTrial: false,
    nextDueDate: '2027-03-15',
    remindDaysBefore: [3, 1],
    autoLogExpense: false,
    isActive: true,
    iconKey: 'server',
    categoryId: 'cat_bills',
  },
  {
    id: 'bill_inactive',
    catalogSlug: null,
    title: 'Canceled Gym',
    amountMinor: 500_000,
    currencyCode: 'VND',
    billingCycle: 'monthly',
    isFreeTrial: false,
    nextDueDate: '2026-11-28',
    remindDaysBefore: [3, 1],
    autoLogExpense: false,
    isActive: false,
    iconKey: 'dumbbell',
    categoryId: 'cat_health',
  },
];

describe('bills.ts — Recurring Bills & Free-Trial Radar Engine', () => {
  it('normalizes weekly, monthly, quarterly, and yearly cycles accurately', () => {
    assert.equal(normalizeToAnnualMinor(1000, 'monthly'), 12_000);
    assert.equal(normalizeToAnnualMinor(1000, 'quarterly'), 4_000);
    assert.equal(normalizeToAnnualMinor(1000, 'weekly'), 52_000);
    assert.equal(normalizeToAnnualMinor(12_000, 'yearly'), 12_000);

    assert.equal(normalizeToMonthlyMinor(12_000, 'yearly'), 1_000);
    assert.equal(normalizeToMonthlyMinor(3_000, 'quarterly'), 1_000);
    assert.equal(normalizeToMonthlyMinor(1_000, 'monthly'), 1_000);
  });

  it('computes calendar countdowns and T-3 / T-1 reminder classifications', () => {
    assert.equal(daysUntilDue('2026-12-01', '2026-11-28'), 3);
    assert.equal(daysUntilDue('2026-11-29', '2026-11-28'), 1);
    assert.equal(daysUntilDue('2026-11-28', '2026-11-28'), 0);
    assert.equal(daysUntilDue('2026-11-26', '2026-11-28'), -2);

    assert.deepEqual(classifyBillAlert(3, [3, 1], false), {
      severity: 'remind_t3',
      shouldTriggerReminder: true,
    });
    assert.deepEqual(classifyBillAlert(1, [3, 1], true), {
      severity: 'urgent_t1',
      shouldTriggerReminder: true,
    });
    assert.deepEqual(classifyBillAlert(10, [3, 1], false), {
      severity: 'scheduled',
      shouldTriggerReminder: false,
    });
  });

  it('prioritizes Free Trials Ending Soon ahead of standard renewals', () => {
    const sorted = evaluateAndSortBills(SAMPLE_BILLS, '2026-11-28');
    assert.equal(sorted.length, 3); // Inactive excluded
    assert.equal(sorted[0]?.bill.id, 'bill_notion_trial');
    assert.equal(sorted[0]?.daysLeft, 1);
    assert.equal(sorted[1]?.bill.id, 'bill_netflix');
    assert.equal(sorted[1]?.daysLeft, 3);
    assert.equal(sorted[2]?.bill.id, 'bill_domain');
  });

  it('computes multi-currency Monthly Fixed & Annual Burn in base currency', () => {
    const fx = (from: string, to: string) => {
      if (from === to) return 1;
      if (from === 'USD' && to === 'VND') return 25_000;
      if (from === 'VND' && to === 'USD') return 1 / 25_000;
      return 1;
    };

    const summary = computeBillsBurnSummary(SAMPLE_BILLS, 'VND', fx, '2026-11-28');
    // Netflix: 108,000/mo -> 1,296,000/yr
    // Notion ($10/mo -> 250,000/mo -> 3,000,000/yr)
    // Domain ($12/yr -> $1/mo -> 25,000/mo -> 300,000/yr)
    assert.equal(summary.monthlyFixedMinor, 108_000 + 250_000 + 25_000);
    assert.equal(summary.annualBurnMinor, 1_296_000 + 3_000_000 + 300_000);
    assert.equal(summary.freeTrialCount, 1);
    assert.equal(summary.dueWithin5DaysCount, 2);
    assert.equal(summary.topUrgentBill?.bill.id, 'bill_notion_trial');
  });

  it('advances billing cycles with month-end & leap-year clamping', () => {
    assert.equal(advanceBillDueDate('2026-01-31', 'monthly'), '2026-02-28');
    assert.equal(advanceBillDueDate('2028-01-31', 'monthly'), '2028-02-29'); // Leap year
    assert.equal(advanceBillDueDate('2026-11-28', 'weekly'), '2026-12-05');
    assert.equal(advanceBillDueDate('2026-11-30', 'quarterly'), '2027-02-28');
    assert.equal(advanceBillDueDate('2028-02-29', 'yearly'), '2029-02-28');
  });

  it('provides curated VN & Global catalog entries with strictly Lucide icon keys', () => {
    assert.ok(SUBSCRIPTION_CATALOG.length >= 15);
    const slugs = new Set(SUBSCRIPTION_CATALOG.map((c) => c.slug));
    assert.ok(slugs.has('netflix'));
    assert.ok(slugs.has('icloud-plus'));
    assert.ok(slugs.has('chatgpt-plus'));
    assert.ok(slugs.has('internet-fiber'));
    assert.ok(slugs.has('rent-housing'));
    for (const item of SUBSCRIPTION_CATALOG) {
      assert.match(item.iconKey, /^[a-z0-9-]+$/);
    }
  });
});
