/**
 * Ecosy Spend — Offline-First SQLite Repository
 *
 * Uses a minimal SqlExecutor abstraction so the exact same SQL queries and
 * schema run both on-device via `expo-sqlite` and in Node CI tests via `node:sqlite`.
 */

import {
  advanceBillDueDate,
  formatCalendarDate,
  type BillingCycle,
  type RecurringBill,
} from '../core/bills';
import {
  assertSafeMinorInteger,
  convertMinorUnits,
  isCurrencyCode,
  type CurrencyCode,
} from '../core/money';
import { CORE_INDEX_DDL, CORE_TABLE_DDL, SQLITE_PRAGMAS } from './schema';
import { BASELINE_USD_FX_RATES, DEFAULT_CATEGORIES } from './seed';

export type SqlParam = string | number | null;

export interface SqlExecutor {
  exec(sql: string): Promise<void>;
  run(sql: string, params?: readonly SqlParam[]): Promise<void>;
  getAll<T>(sql: string, params?: readonly SqlParam[]): Promise<T[]>;
  getFirst<T>(sql: string, params?: readonly SqlParam[]): Promise<T | null>;
}

export interface Wallet {
  readonly id: string;
  readonly name: string;
  readonly currencyCode: CurrencyCode;
  readonly initialBalanceMinor: number;
  readonly iconKey: string;
  readonly colorToken: string;
  readonly isArchived: boolean;
  readonly createdAt: string;
}

export interface Category {
  readonly id: string;
  readonly nameEn: string;
  readonly nameVi: string;
  readonly type: 'expense' | 'income';
  readonly iconKey: string;
  readonly colorToken: string;
  readonly monthlyBudgetMinor: number;
  readonly sortOrder: number;
}

export type TransactionType = 'expense' | 'income' | 'transfer';

export interface TransactionRecord {
  readonly id: string;
  readonly walletId: string;
  readonly categoryId: string | null;
  readonly type: TransactionType;
  readonly amountMinor: number;
  readonly currencyCode: CurrencyCode;
  readonly fxRateToBase: number;
  readonly note: string;
  readonly receiptLocalUri: string | null;
  readonly occurredAt: string;
  readonly localDate: string; // YYYY-MM-DD
  readonly recurringRuleId: string | null;
  readonly targetWalletId: string | null;
  readonly createdAt: string;
  readonly updatedAt: string;
}

export interface FxRateEntry {
  readonly baseCurrency: CurrencyCode;
  readonly targetCurrency: CurrencyCode;
  readonly rate: number;
  readonly fetchedAt: string;
}

export interface CreateTransactionInput {
  readonly id?: string;
  readonly walletId: string;
  readonly categoryId: string | null;
  readonly type: TransactionType;
  readonly amountMinor: number;
  readonly currencyCode: CurrencyCode;
  readonly fxRateToBase?: number;
  readonly note?: string;
  readonly receiptLocalUri?: string | null;
  readonly occurredAt?: string;
  readonly localDate?: string;
  readonly recurringRuleId?: string | null;
  readonly targetWalletId?: string | null;
}

export interface CreateBillInput {
  readonly id?: string;
  readonly catalogSlug?: string | null;
  readonly title: string;
  readonly amountMinor: number;
  readonly currencyCode: CurrencyCode;
  readonly billingCycle: BillingCycle;
  readonly isFreeTrial: boolean;
  readonly nextDueDate: string;
  readonly remindDaysBefore?: readonly number[];
  readonly autoLogExpense?: boolean;
  readonly iconKey?: string;
  readonly categoryId?: string | null;
}

export interface MonthlySummary {
  readonly monthKey: string; // YYYY-MM
  readonly baseCurrency: CurrencyCode;
  readonly totalExpenseMinor: number;
  readonly totalIncomeMinor: number;
  readonly netMinor: number;
  readonly transactionCount: number;
  readonly byCategoryMinor: Readonly<Record<string, number>>;
}

function makeId(prefix: string): string {
  const rand = Math.random().toString(36).slice(2, 10);
  return `${prefix}_${Date.now().toString(36)}_${rand}`;
}

interface WalletRow {
  id: string;
  name: string;
  currency_code: string;
  initial_balance_minor: number;
  icon_key: string;
  color_token: string;
  is_archived: number;
  created_at: string;
}

interface CategoryRow {
  id: string;
  name_en: string;
  name_vi: string;
  type: 'expense' | 'income';
  icon_key: string;
  color_token: string;
  monthly_budget_minor: number;
  sort_order: number;
}

interface TxRow {
  id: string;
  wallet_id: string;
  category_id: string | null;
  type: TransactionType;
  amount_minor: number;
  currency_code: string;
  fx_rate_to_base: number;
  note: string;
  receipt_local_uri: string | null;
  occurred_at: string;
  local_date: string;
  recurring_rule_id: string | null;
  target_wallet_id: string | null;
  created_at: string;
  updated_at: string;
}

interface BillRow {
  id: string;
  catalog_slug: string | null;
  title: string;
  amount_minor: number;
  currency_code: string;
  billing_cycle: BillingCycle;
  is_free_trial: number;
  next_due_date: string;
  remind_days_before: string;
  auto_log_expense: number;
  is_active: number;
  icon_key: string;
  category_id: string | null;
}

interface FxRow {
  base_currency: string;
  target_currency: string;
  rate: number;
  fetched_at: string;
}

export class SpendRepository {
  private readonly db: SqlExecutor;

  constructor(db: SqlExecutor) {
    this.db = db;
  }

  async initialize(defaultCurrency: CurrencyCode = 'VND'): Promise<void> {
    for (const pragma of SQLITE_PRAGMAS) {
      await this.db.exec(pragma);
    }
    for (const ddl of CORE_TABLE_DDL) {
      await this.db.exec(ddl);
    }
    for (const idx of CORE_INDEX_DDL) {
      await this.db.exec(idx);
    }
    await this.seedDefaultsIfEmpty(defaultCurrency);
  }

  private async seedDefaultsIfEmpty(defaultCurrency: CurrencyCode): Promise<void> {
    const now = new Date().toISOString();

    const existingWallets = await this.db.getFirst<{ cnt: number }>(
      'SELECT COUNT(*) as cnt FROM wallets;',
    );
    if (!existingWallets || existingWallets.cnt === 0) {
      await this.db.run(
        `INSERT INTO wallets (id, name, currency_code, initial_balance_minor, icon_key, color_token, is_archived, created_at)
         VALUES (?, ?, ?, ?, ?, ?, 0, ?);`,
        ['wallet_main', 'Main Wallet', defaultCurrency, 0, 'wallet', '#0F766E', now],
      );
      const secondaryCurrency: CurrencyCode = defaultCurrency === 'VND' ? 'USD' : 'EUR';
      await this.db.run(
        `INSERT INTO wallets (id, name, currency_code, initial_balance_minor, icon_key, color_token, is_archived, created_at)
         VALUES (?, ?, ?, ?, ?, ?, 0, ?);`,
        [
          'wallet_travel',
          secondaryCurrency === 'USD' ? 'USD Savings' : 'Travel Card',
          secondaryCurrency,
          0,
          'credit-card',
          '#1D4ED8',
          now,
        ],
      );
    }

    const existingCats = await this.db.getFirst<{ cnt: number }>(
      'SELECT COUNT(*) as cnt FROM categories;',
    );
    if (!existingCats || existingCats.cnt === 0) {
      for (const cat of DEFAULT_CATEGORIES) {
        const budget =
          defaultCurrency === 'VND' ? cat.defaultBudgetVnd : cat.defaultBudgetUsdCents;
        await this.db.run(
          `INSERT INTO categories (id, name_en, name_vi, type, icon_key, color_token, monthly_budget_minor, sort_order)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?);`,
          [
            cat.id,
            cat.nameEn,
            cat.nameVi,
            cat.type,
            cat.iconKey,
            cat.colorToken,
            budget,
            cat.sortOrder,
          ],
        );
      }
    }

    const existingFx = await this.db.getFirst<{ cnt: number }>(
      'SELECT COUNT(*) as cnt FROM fx_rates_cache;',
    );
    if (!existingFx || existingFx.cnt === 0) {
      for (const [target, rate] of Object.entries(BASELINE_USD_FX_RATES)) {
        await this.db.run(
          `INSERT OR REPLACE INTO fx_rates_cache (base_currency, target_currency, rate, fetched_at)
           VALUES ('USD', ?, ?, ?);`,
          [target, rate, now],
        );
      }
    }

    const firstInstall = await this.getSetting('first_install_date');
    if (!firstInstall) {
      await this.setSetting('first_install_date', formatCalendarDate(new Date()));
    }
  }

  // ===========================================================================
  // App Settings (Key-Value)
  // ===========================================================================

  async getSetting(key: string): Promise<string | null> {
    const row = await this.db.getFirst<{ value: string }>(
      'SELECT value FROM app_settings WHERE key = ?;',
      [key],
    );
    return row ? row.value : null;
  }

  async setSetting(key: string, value: string): Promise<void> {
    await this.db.run(
      `INSERT OR REPLACE INTO app_settings (key, value, updated_at) VALUES (?, ?, ?);`,
      [key, value, new Date().toISOString()],
    );
  }

  async getAllSettings(): Promise<Record<string, string>> {
    const rows = await this.db.getAll<{ key: string; value: string }>(
      'SELECT key, value FROM app_settings;',
    );
    const out: Record<string, string> = {};
    for (const r of rows) {
      out[r.key] = r.value;
    }
    return out;
  }

  // ===========================================================================
  // Wallets
  // ===========================================================================

  async listWallets(includeArchived = false): Promise<Wallet[]> {
    const sql = includeArchived
      ? 'SELECT * FROM wallets ORDER BY created_at ASC;'
      : 'SELECT * FROM wallets WHERE is_archived = 0 ORDER BY created_at ASC;';
    const rows = await this.db.getAll<WalletRow>(sql);
    return rows.map((r) => ({
      id: r.id,
      name: r.name,
      currencyCode: isCurrencyCode(r.currency_code) ? r.currency_code : 'USD',
      initialBalanceMinor: r.initial_balance_minor,
      iconKey: r.icon_key,
      colorToken: r.color_token,
      isArchived: r.is_archived === 1,
      createdAt: r.created_at,
    }));
  }

  async createWallet(input: {
    name: string;
    currencyCode: CurrencyCode;
    initialBalanceMinor?: number;
    iconKey?: string;
    colorToken?: string;
  }): Promise<Wallet> {
    const id = makeId('wal');
    const now = new Date().toISOString();
    const initial = assertSafeMinorInteger(input.initialBalanceMinor ?? 0, 'initialBalanceMinor');
    await this.db.run(
      `INSERT INTO wallets (id, name, currency_code, initial_balance_minor, icon_key, color_token, is_archived, created_at)
       VALUES (?, ?, ?, ?, ?, ?, 0, ?);`,
      [
        id,
        input.name.trim(),
        input.currencyCode,
        initial,
        input.iconKey ?? 'wallet',
        input.colorToken ?? '#0F766E',
        now,
      ],
    );
    return {
      id,
      name: input.name.trim(),
      currencyCode: input.currencyCode,
      initialBalanceMinor: initial,
      iconKey: input.iconKey ?? 'wallet',
      colorToken: input.colorToken ?? '#0F766E',
      isArchived: false,
      createdAt: now,
    };
  }

  async updateWalletCurrency(walletId: string, currencyCode: CurrencyCode): Promise<void> {
    await this.db.run('UPDATE wallets SET currency_code = ? WHERE id = ?;', [
      currencyCode,
      walletId,
    ]);
  }

  // ===========================================================================
  // Categories
  // ===========================================================================

  async listCategories(): Promise<Category[]> {
    const rows = await this.db.getAll<CategoryRow>(
      'SELECT * FROM categories ORDER BY sort_order ASC;',
    );
    return rows.map((r) => ({
      id: r.id,
      nameEn: r.name_en,
      nameVi: r.name_vi,
      type: r.type,
      iconKey: r.icon_key,
      colorToken: r.color_token,
      monthlyBudgetMinor: r.monthly_budget_minor,
      sortOrder: r.sort_order,
    }));
  }

  async updateCategoryBudget(categoryId: string, monthlyBudgetMinor: number): Promise<void> {
    const safe = assertSafeMinorInteger(monthlyBudgetMinor, 'monthlyBudgetMinor');
    if (safe < 0) throw new RangeError('Category budget cannot be negative');
    await this.db.run('UPDATE categories SET monthly_budget_minor = ? WHERE id = ?;', [
      safe,
      categoryId,
    ]);
  }

  // ===========================================================================
  // Transactions
  // ===========================================================================

  async createTransaction(input: CreateTransactionInput): Promise<TransactionRecord> {
    const amountMinor = assertSafeMinorInteger(input.amountMinor, 'amountMinor');
    if (amountMinor <= 0) {
      throw new RangeError('Transaction amountMinor must be greater than zero');
    }
    const id = input.id ?? makeId('tx');
    const now = new Date().toISOString();
    const occurredAt = input.occurredAt ?? now;
    const localDate = input.localDate ?? occurredAt.slice(0, 10);
    const fxRate = input.fxRateToBase ?? 1;

    await this.db.run(
      `INSERT INTO transactions (
        id, wallet_id, category_id, type, amount_minor, currency_code, fx_rate_to_base,
        note, receipt_local_uri, occurred_at, local_date, recurring_rule_id, target_wallet_id,
        created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);`,
      [
        id,
        input.walletId,
        input.categoryId,
        input.type,
        amountMinor,
        input.currencyCode,
        fxRate,
        (input.note ?? '').trim(),
        input.receiptLocalUri ?? null,
        occurredAt,
        localDate,
        input.recurringRuleId ?? null,
        input.targetWalletId ?? null,
        now,
        now,
      ],
    );

    return {
      id,
      walletId: input.walletId,
      categoryId: input.categoryId,
      type: input.type,
      amountMinor,
      currencyCode: input.currencyCode,
      fxRateToBase: fxRate,
      note: (input.note ?? '').trim(),
      receiptLocalUri: input.receiptLocalUri ?? null,
      occurredAt,
      localDate,
      recurringRuleId: input.recurringRuleId ?? null,
      targetWalletId: input.targetWalletId ?? null,
      createdAt: now,
      updatedAt: now,
    };
  }

  async deleteTransaction(id: string): Promise<void> {
    await this.db.run('DELETE FROM transactions WHERE id = ?;', [id]);
  }

  async listTransactions(filter?: {
    monthKey?: string; // YYYY-MM
    walletId?: string | null;
    limit?: number;
  }): Promise<TransactionRecord[]> {
    const clauses: string[] = [];
    const params: SqlParam[] = [];

    if (filter?.monthKey) {
      clauses.push('local_date LIKE ?');
      params.push(`${filter.monthKey}-%`);
    }
    if (filter?.walletId) {
      clauses.push('(wallet_id = ? OR target_wallet_id = ?)');
      params.push(filter.walletId, filter.walletId);
    }

    const where = clauses.length > 0 ? `WHERE ${clauses.join(' AND ')}` : '';
    const limitSql = filter?.limit ? `LIMIT ${Math.max(1, Math.trunc(filter.limit))}` : '';
    const rows = await this.db.getAll<TxRow>(
      `SELECT * FROM transactions ${where} ORDER BY local_date DESC, occurred_at DESC ${limitSql};`,
      params,
    );

    return rows.map((r) => ({
      id: r.id,
      walletId: r.wallet_id,
      categoryId: r.category_id,
      type: r.type,
      amountMinor: r.amount_minor,
      currencyCode: isCurrencyCode(r.currency_code) ? r.currency_code : 'USD',
      fxRateToBase: r.fx_rate_to_base,
      note: r.note,
      receiptLocalUri: r.receipt_local_uri,
      occurredAt: r.occurred_at,
      localDate: r.local_date,
      recurringRuleId: r.recurring_rule_id,
      targetWalletId: r.target_wallet_id,
      createdAt: r.created_at,
      updatedAt: r.updated_at,
    }));
  }

  async countAllTransactions(): Promise<number> {
    const row = await this.db.getFirst<{ cnt: number }>(
      'SELECT COUNT(*) as cnt FROM transactions;',
    );
    return row ? row.cnt : 0;
  }

  async hasTransactionOnDate(localDate: string): Promise<boolean> {
    const row = await this.db.getFirst<{ cnt: number }>(
      'SELECT COUNT(*) as cnt FROM transactions WHERE local_date = ?;',
      [localDate],
    );
    return (row?.cnt ?? 0) > 0;
  }

  async getMonthlySummary(
    monthKey: string,
    baseCurrency: CurrencyCode,
    getFxRate: (from: CurrencyCode, to: CurrencyCode) => number,
    walletId?: string | null,
  ): Promise<MonthlySummary> {
    const txs = await this.listTransactions({ monthKey, walletId });
    let totalExpenseMinor = 0;
    let totalIncomeMinor = 0;
    const byCategory: Record<string, number> = {};

    for (const tx of txs) {
      if (tx.type === 'transfer') continue;
      const rate = tx.currencyCode === baseCurrency ? 1 : getFxRate(tx.currencyCode, baseCurrency);
      const converted = convertMinorUnits(tx.amountMinor, tx.currencyCode, baseCurrency, rate);

      if (tx.type === 'expense') {
        totalExpenseMinor += converted;
        const key = tx.categoryId ?? 'uncategorized';
        byCategory[key] = (byCategory[key] ?? 0) + converted;
      } else if (tx.type === 'income') {
        totalIncomeMinor += converted;
      }
    }

    return {
      monthKey,
      baseCurrency,
      totalExpenseMinor,
      totalIncomeMinor,
      netMinor: totalIncomeMinor - totalExpenseMinor,
      transactionCount: txs.length,
      byCategoryMinor: byCategory,
    };
  }

  // ===========================================================================
  // Recurring Bills & Free Trials
  // ===========================================================================

  async listRecurringBills(includeInactive = false): Promise<RecurringBill[]> {
    const sql = includeInactive
      ? 'SELECT * FROM recurring_bills ORDER BY next_due_date ASC;'
      : 'SELECT * FROM recurring_bills WHERE is_active = 1 ORDER BY next_due_date ASC;';
    const rows = await this.db.getAll<BillRow>(sql);
    return rows.map((r) => {
      let remindDays: number[] = [3, 1];
      try {
        const parsed = JSON.parse(r.remind_days_before);
        if (Array.isArray(parsed)) {
          remindDays = parsed.filter((n): n is number => typeof n === 'number');
        }
      } catch {
        remindDays = [3, 1];
      }
      return {
        id: r.id,
        catalogSlug: r.catalog_slug,
        title: r.title,
        amountMinor: r.amount_minor,
        currencyCode: isCurrencyCode(r.currency_code) ? r.currency_code : 'USD',
        billingCycle: r.billing_cycle,
        isFreeTrial: r.is_free_trial === 1,
        nextDueDate: r.next_due_date,
        remindDaysBefore: remindDays,
        autoLogExpense: r.auto_log_expense === 1,
        isActive: r.is_active === 1,
        iconKey: r.icon_key,
        categoryId: r.category_id,
      };
    });
  }

  async createRecurringBill(input: CreateBillInput): Promise<RecurringBill> {
    const amountMinor = assertSafeMinorInteger(input.amountMinor, 'billAmountMinor');
    if (amountMinor < 0) throw new RangeError('Bill amount cannot be negative');
    const id = input.id ?? makeId('bill');
    const now = new Date().toISOString();
    const remindDays = input.remindDaysBefore ?? [3, 1];

    await this.db.run(
      `INSERT INTO recurring_bills (
        id, catalog_slug, title, amount_minor, currency_code, billing_cycle,
        is_free_trial, next_due_date, remind_days_before, auto_log_expense,
        is_active, icon_key, category_id, created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?, ?);`,
      [
        id,
        input.catalogSlug ?? null,
        input.title.trim(),
        amountMinor,
        input.currencyCode,
        input.billingCycle,
        input.isFreeTrial ? 1 : 0,
        input.nextDueDate,
        JSON.stringify(remindDays),
        input.autoLogExpense ? 1 : 0,
        input.iconKey ?? 'repeat',
        input.categoryId ?? 'cat_bills',
        now,
      ],
    );

    return {
      id,
      catalogSlug: input.catalogSlug ?? null,
      title: input.title.trim(),
      amountMinor,
      currencyCode: input.currencyCode,
      billingCycle: input.billingCycle,
      isFreeTrial: input.isFreeTrial,
      nextDueDate: input.nextDueDate,
      remindDaysBefore: remindDays,
      autoLogExpense: input.autoLogExpense ?? false,
      isActive: true,
      iconKey: input.iconKey ?? 'repeat',
      categoryId: input.categoryId ?? 'cat_bills',
    };
  }

  async deleteRecurringBill(id: string): Promise<void> {
    await this.db.run('DELETE FROM recurring_bills WHERE id = ?;', [id]);
  }

  async markBillPaidAndAdvance(billId: string, walletId: string): Promise<RecurringBill | null> {
    const bills = await this.listRecurringBills(true);
    const target = bills.find((b) => b.id === billId);
    if (!target) return null;

    if (target.amountMinor > 0) {
      await this.createTransaction({
        walletId,
        categoryId: target.categoryId ?? 'cat_bills',
        type: 'expense',
        amountMinor: target.amountMinor,
        currencyCode: target.currencyCode,
        note: target.title,
        recurringRuleId: target.id,
      });
    }

    const nextDue = advanceBillDueDate(target.nextDueDate, target.billingCycle);
    await this.db.run(
      'UPDATE recurring_bills SET next_due_date = ?, is_free_trial = 0 WHERE id = ?;',
      [nextDue, billId],
    );

    return {
      ...target,
      nextDueDate: nextDue,
      isFreeTrial: false,
    };
  }

  // ===========================================================================
  // FX Rates Cache
  // ===========================================================================

  async upsertFxRates(
    baseCurrency: CurrencyCode,
    rates: Readonly<Record<string, number>>,
    fetchedAt: string = new Date().toISOString(),
  ): Promise<number> {
    let count = 0;
    for (const [target, rate] of Object.entries(rates)) {
      if (!isCurrencyCode(target) || !Number.isFinite(rate) || rate <= 0) continue;
      await this.db.run(
        `INSERT OR REPLACE INTO fx_rates_cache (base_currency, target_currency, rate, fetched_at)
         VALUES (?, ?, ?, ?);`,
        [baseCurrency, target, rate, fetchedAt],
      );
      count += 1;
    }
    return count;
  }

  async listFxRates(): Promise<FxRateEntry[]> {
    const rows = await this.db.getAll<FxRow>('SELECT * FROM fx_rates_cache;');
    return rows
      .filter((r) => isCurrencyCode(r.base_currency) && isCurrencyCode(r.target_currency))
      .map((r) => ({
        baseCurrency: r.base_currency as CurrencyCode,
        targetCurrency: r.target_currency as CurrencyCode,
        rate: r.rate,
        fetchedAt: r.fetched_at,
      }));
  }
}

/**
 * Runtime adapter for `expo-sqlite` (loaded lazily so Node unit tests never require RN runtime).
 */
export async function openExpoSpendRepository(
  defaultCurrency: CurrencyCode = 'VND',
): Promise<SpendRepository> {
  const SQLite = await import('expo-sqlite');
  const nativeDb = await SQLite.openDatabaseAsync('ecosy_spend_v1.db');

  const executor: SqlExecutor = {
    async exec(sql: string): Promise<void> {
      await nativeDb.execAsync(sql);
    },
    async run(sql: string, params: readonly SqlParam[] = []): Promise<void> {
      await nativeDb.runAsync(sql, [...params]);
    },
    async getAll<T>(sql: string, params: readonly SqlParam[] = []): Promise<T[]> {
      return nativeDb.getAllAsync<T>(sql, [...params]);
    },
    async getFirst<T>(sql: string, params: readonly SqlParam[] = []): Promise<T | null> {
      return nativeDb.getFirstAsync<T>(sql, [...params]);
    },
  };

  const repo = new SpendRepository(executor);
  await repo.initialize(defaultCurrency);
  return repo;
}
