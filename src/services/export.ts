/**
 * Ecosy Spend — 100% Local Data Ownership Exporter (JSON Backup & RFC-4180 CSV)
 *
 * Includes CSV formula-injection protection (OWASP) and UTF-8 BOM for clean
 * Vietnamese diacritics in Microsoft Excel & Google Sheets.
 */

import type { RecurringBill } from '../core/bills';
import { formatMoney } from '../core/money';
import type { Category, TransactionRecord, Wallet } from '../db/repository';

export interface LedgerBackupPayload {
  readonly schemaVersion: 1;
  readonly appId: 'pro.ecosy.spend';
  readonly exportedAtIso: string;
  readonly wallets: readonly Wallet[];
  readonly categories: readonly Category[];
  readonly transactions: readonly TransactionRecord[];
  readonly recurringBills: readonly RecurringBill[];
}

function escapeCsvCell(raw: string): string {
  // Neutralize Excel formula injection prefixes (=, +, -, @, \t, \r)
  const neutralized = /^[=+\-@\t\r]/.test(raw) ? `'${raw}` : raw;
  if (/[",\r\n]/.test(neutralized)) {
    return `"${neutralized.replace(/"/g, '""')}"`;
  }
  return neutralized;
}

export function buildTransactionsCsv(params: {
  readonly transactions: readonly TransactionRecord[];
  readonly wallets: readonly Wallet[];
  readonly categories: readonly Category[];
  readonly locale: 'en' | 'vi';
}): string {
  const walletMap = new Map(params.wallets.map((w) => [w.id, w.name]));
  const catMap = new Map(
    params.categories.map((c) => [c.id, params.locale === 'vi' ? c.nameVi : c.nameEn]),
  );

  const header = [
    'Date',
    'Type',
    'Wallet',
    'Category',
    'AmountMinor',
    'Currency',
    'FormattedAmount',
    'Note',
    'OccurredAt',
  ].join(',');

  const rows = params.transactions.map((tx) => {
    const walletName = walletMap.get(tx.walletId) ?? tx.walletId;
    const catName = tx.categoryId ? (catMap.get(tx.categoryId) ?? tx.categoryId) : '';
    const formatted = formatMoney(
      tx.type === 'expense' ? -tx.amountMinor : tx.amountMinor,
      tx.currencyCode,
    );

    return [
      escapeCsvCell(tx.localDate),
      escapeCsvCell(tx.type),
      escapeCsvCell(walletName),
      escapeCsvCell(catName),
      String(tx.amountMinor),
      tx.currencyCode,
      escapeCsvCell(formatted),
      escapeCsvCell(tx.note),
      escapeCsvCell(tx.occurredAt),
    ].join(',');
  });

  // Prefix UTF-8 BOM so Excel displays Vietnamese text cleanly
  return `\uFEFF${[header, ...rows].join('\r\n')}\r\n`;
}

export function buildJsonBackup(params: {
  readonly wallets: readonly Wallet[];
  readonly categories: readonly Category[];
  readonly transactions: readonly TransactionRecord[];
  readonly recurringBills: readonly RecurringBill[];
  readonly exportedAtIso?: string;
}): string {
  const payload: LedgerBackupPayload = {
    schemaVersion: 1,
    appId: 'pro.ecosy.spend',
    exportedAtIso: params.exportedAtIso ?? new Date().toISOString(),
    wallets: params.wallets,
    categories: params.categories,
    transactions: params.transactions,
    recurringBills: params.recurringBills,
  };
  return JSON.stringify(payload, null, 2);
}

export function parseJsonBackup(rawJson: string): LedgerBackupPayload {
  const parsed: unknown = JSON.parse(rawJson);
  if (
    !parsed ||
    typeof parsed !== 'object' ||
    (parsed as Record<string, unknown>).appId !== 'pro.ecosy.spend' ||
    (parsed as Record<string, unknown>).schemaVersion !== 1 ||
    !Array.isArray((parsed as Record<string, unknown>).transactions)
  ) {
    throw new Error('Invalid Ecosy Spend backup payload');
  }
  return parsed as LedgerBackupPayload;
}
