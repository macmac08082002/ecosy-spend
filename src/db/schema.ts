/**
 * Ecosy Spend — Offline-First SQLite Schema (WAL Mode)
 *
 * Strictly enforces INTEGER minor units for every monetary column.
 * Zero FLOAT/REAL columns for money.
 */

export const SCHEMA_VERSION = 1;

export const SQLITE_PRAGMAS: readonly string[] = [
  'PRAGMA journal_mode = WAL;',
  'PRAGMA foreign_keys = ON;',
];

export const CORE_TABLE_DDL: readonly string[] = [
  `CREATE TABLE IF NOT EXISTS wallets (
    id TEXT PRIMARY KEY NOT NULL,
    name TEXT NOT NULL,
    currency_code TEXT NOT NULL,
    initial_balance_minor INTEGER NOT NULL DEFAULT 0,
    icon_key TEXT NOT NULL DEFAULT 'wallet',
    color_token TEXT NOT NULL DEFAULT 'accent.primary',
    is_archived INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL
  );`,

  `CREATE TABLE IF NOT EXISTS categories (
    id TEXT PRIMARY KEY NOT NULL,
    name_en TEXT NOT NULL,
    name_vi TEXT NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('expense', 'income')),
    icon_key TEXT NOT NULL,
    color_token TEXT NOT NULL,
    monthly_budget_minor INTEGER NOT NULL DEFAULT 0,
    sort_order INTEGER NOT NULL DEFAULT 0
  );`,

  `CREATE TABLE IF NOT EXISTS transactions (
    id TEXT PRIMARY KEY NOT NULL,
    wallet_id TEXT NOT NULL,
    category_id TEXT,
    type TEXT NOT NULL CHECK (type IN ('expense', 'income', 'transfer')),
    amount_minor INTEGER NOT NULL CHECK (amount_minor >= 0),
    currency_code TEXT NOT NULL,
    fx_rate_to_base REAL NOT NULL DEFAULT 1,
    note TEXT NOT NULL DEFAULT '',
    receipt_local_uri TEXT,
    occurred_at TEXT NOT NULL,
    local_date TEXT NOT NULL,
    recurring_rule_id TEXT,
    target_wallet_id TEXT,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE CASCADE,
    FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
    FOREIGN KEY (recurring_rule_id) REFERENCES recurring_bills(id) ON DELETE SET NULL
  );`,

  `CREATE TABLE IF NOT EXISTS recurring_bills (
    id TEXT PRIMARY KEY NOT NULL,
    catalog_slug TEXT,
    title TEXT NOT NULL,
    amount_minor INTEGER NOT NULL CHECK (amount_minor >= 0),
    currency_code TEXT NOT NULL,
    billing_cycle TEXT NOT NULL CHECK (billing_cycle IN ('weekly', 'monthly', 'quarterly', 'yearly')),
    is_free_trial INTEGER NOT NULL DEFAULT 0,
    next_due_date TEXT NOT NULL,
    remind_days_before TEXT NOT NULL DEFAULT '[3,1]',
    auto_log_expense INTEGER NOT NULL DEFAULT 0,
    is_active INTEGER NOT NULL DEFAULT 1,
    icon_key TEXT NOT NULL DEFAULT 'repeat',
    category_id TEXT,
    created_at TEXT NOT NULL
  );`,

  `CREATE TABLE IF NOT EXISTS fx_rates_cache (
    base_currency TEXT NOT NULL,
    target_currency TEXT NOT NULL,
    rate REAL NOT NULL CHECK (rate > 0),
    fetched_at TEXT NOT NULL,
    PRIMARY KEY (base_currency, target_currency)
  );`,

  `CREATE TABLE IF NOT EXISTS app_settings (
    key TEXT PRIMARY KEY NOT NULL,
    value TEXT NOT NULL,
    updated_at TEXT NOT NULL
  );`,
];

export const CORE_INDEX_DDL: readonly string[] = [
  'CREATE INDEX IF NOT EXISTS idx_tx_local_date ON transactions(local_date DESC, occurred_at DESC);',
  'CREATE INDEX IF NOT EXISTS idx_tx_wallet ON transactions(wallet_id);',
  'CREATE INDEX IF NOT EXISTS idx_tx_category ON transactions(category_id);',
  'CREATE INDEX IF NOT EXISTS idx_bills_due ON recurring_bills(is_active, next_due_date ASC);',
];
