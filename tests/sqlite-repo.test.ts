import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { DatabaseSync } from 'node:sqlite';
import { SpendRepository, type SqlExecutor, type SqlParam } from '../src/db/repository';
import { buildFxRateLookup, syncLiveFxRates } from '../src/services/fx';

function createNodeSqliteExecutor(): SqlExecutor {
  const db = new DatabaseSync(':memory:');
  return {
    async exec(sql: string): Promise<void> {
      db.exec(sql);
    },
    async run(sql: string, params: readonly SqlParam[] = []): Promise<void> {
      const stmt = db.prepare(sql);
      stmt.run(...params);
    },
    async getAll<T>(sql: string, params: readonly SqlParam[] = []): Promise<T[]> {
      const stmt = db.prepare(sql);
      return stmt.all(...params) as T[];
    },
    async getFirst<T>(sql: string, params: readonly SqlParam[] = []): Promise<T | null> {
      const stmt = db.prepare(sql);
      const row = stmt.get(...params) as T | undefined;
      return row ?? null;
    },
  };
}

describe('SQLite Repository & FX Cache (Real node:sqlite Execution)', () => {
  it('initializes all 5 core tables + settings, seeds defaults, and enforces INTEGER minor units', async () => {
    const repo = new SpendRepository(createNodeSqliteExecutor());
    await repo.initialize('VND');

    const wallets = await repo.listWallets();
    const categories = await repo.listCategories();
    const fxRates = await repo.listFxRates();

    assert.equal(wallets.length, 2);
    assert.equal(wallets[0]?.currencyCode, 'VND');
    assert.equal(categories.length, 14);
    assert.ok(fxRates.length >= 9);

    // Reject non-integer money amount
    await assert.rejects(
      () =>
        repo.createTransaction({
          walletId: 'wallet_main',
          categoryId: 'cat_coffee',
          type: 'expense',
          amountMinor: 12.5,
          currencyCode: 'USD',
        }),
      RangeError,
    );
  });

  it('persists multi-currency transactions and aggregates monthly summary with FX', async () => {
    const repo = new SpendRepository(createNodeSqliteExecutor());
    await repo.initialize('VND');
    await repo.upsertFxRates('USD', { USD: 1, VND: 25_000 });
    const fxLookup = buildFxRateLookup(await repo.listFxRates());

    await repo.createTransaction({
      walletId: 'wallet_main',
      categoryId: 'cat_coffee',
      type: 'expense',
      amountMinor: 55_000,
      currencyCode: 'VND',
      note: 'Highlands',
      localDate: '2026-11-28',
    });

    await repo.createTransaction({
      walletId: 'wallet_travel',
      categoryId: 'cat_dining',
      type: 'expense',
      amountMinor: 1000, // $10.00 -> 250,000 VND
      currencyCode: 'USD',
      note: 'Lunch',
      localDate: '2026-11-28',
    });

    await repo.createTransaction({
      walletId: 'wallet_main',
      categoryId: 'cat_salary',
      type: 'income',
      amountMinor: 20_000_000,
      currencyCode: 'VND',
      localDate: '2026-11-25',
    });

    const summary = await repo.getMonthlySummary('2026-11', 'VND', fxLookup.getRate);
    assert.equal(summary.totalExpenseMinor, 305_000);
    assert.equal(summary.totalIncomeMinor, 20_000_000);
    assert.equal(summary.netMinor, 19_695_000);
    assert.equal(summary.byCategoryMinor.cat_coffee, 55_000);
    assert.equal(summary.byCategoryMinor.cat_dining, 250_000);
    assert.equal(await repo.hasTransactionOnDate('2026-11-28'), true);
    assert.equal(await repo.hasTransactionOnDate('2026-11-01'), false);
  });

  it('creates recurring bills, marks them paid, logs expense, and advances due date', async () => {
    const repo = new SpendRepository(createNodeSqliteExecutor());
    await repo.initialize('VND');

    const bill = await repo.createRecurringBill({
      catalogSlug: 'icloud-plus',
      title: 'iCloud+ 200GB',
      amountMinor: 79_000,
      currencyCode: 'VND',
      billingCycle: 'monthly',
      isFreeTrial: true,
      nextDueDate: '2026-01-31',
      remindDaysBefore: [3, 1],
      iconKey: 'cloud',
    });

    const advanced = await repo.markBillPaidAndAdvance(bill.id, 'wallet_main');
    assert.ok(advanced);
    assert.equal(advanced.nextDueDate, '2026-02-28');
    assert.equal(advanced.isFreeTrial, false);

    const txs = await repo.listTransactions();
    assert.equal(txs.length, 1);
    assert.equal(txs[0]?.amountMinor, 79_000);
    assert.equal(txs[0]?.recurringRuleId, bill.id);
  });

  it('syncs live FX rates into SQLite cache and degrades cleanly offline', async () => {
    const repo = new SpendRepository(createNodeSqliteExecutor());
    await repo.initialize('USD');

    const mockFetchOk = (async () =>
      ({
        ok: true,
        json: async () => ({
          base: 'USD',
          rates: { USD: 1, VND: 25_600, EUR: 0.91 },
          updated_at: '2026-11-28T01:00:00.000Z',
        }),
      }) as Response) as typeof fetch;

    const synced = await syncLiveFxRates(repo, mockFetchOk);
    assert.equal(synced.ok, true);
    assert.equal(synced.offlineFallback, false);

    const lookup = buildFxRateLookup(await repo.listFxRates());
    assert.equal(lookup.getRate('USD', 'VND'), 25_600);

    const mockFetchOffline = (async () => {
      throw new Error('Network unreachable');
    }) as typeof fetch;
    const offline = await syncLiveFxRates(repo, mockFetchOffline);
    assert.equal(offline.ok, false);
    assert.equal(offline.offlineFallback, true);
  });
});
