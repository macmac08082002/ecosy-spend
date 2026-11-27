/**
 * Ecosy Spend — Offline-First Multi-Currency FX Service
 *
 * Reads cached USD-anchored rates from SQLite immediately (0ms latency offline)
 * and triangulates any pair (from -> USD -> to). Optionally refreshes from
 * https://api.ecosy.pro/v1/spend/fx with graceful offline degradation.
 */

import { getRuntimeConfig } from '../config/env';
import { isCurrencyCode, type CurrencyCode } from '../core/money';
import type { FxRateEntry, SpendRepository } from '../db/repository';
import { BASELINE_USD_FX_RATES } from '../db/seed';

export interface FxRateLookup {
  readonly ratesFromUsd: Readonly<Record<CurrencyCode, number>>;
  readonly lastSyncedIso: string | null;
  getRate(from: CurrencyCode, to: CurrencyCode): number;
}

export function buildFxRateLookup(entries: readonly FxRateEntry[]): FxRateLookup {
  const map: Record<CurrencyCode, number> = { ...BASELINE_USD_FX_RATES };
  let latestSync: string | null = null;

  for (const e of entries) {
    if (e.baseCurrency === 'USD' && Number.isFinite(e.rate) && e.rate > 0) {
      map[e.targetCurrency] = e.rate;
      if (!latestSync || e.fetchedAt > latestSync) {
        latestSync = e.fetchedAt;
      }
    }
  }

  return {
    ratesFromUsd: map,
    lastSyncedIso: latestSync,
    getRate(from: CurrencyCode, to: CurrencyCode): number {
      if (from === to) return 1;
      const fromPerUsd = map[from] ?? 1;
      const toPerUsd = map[to] ?? 1;
      return toPerUsd / fromPerUsd;
    },
  };
}

export interface FxSyncResult {
  readonly ok: boolean;
  readonly updatedCount: number;
  readonly syncedAtIso: string | null;
  readonly offlineFallback: boolean;
}

export async function syncLiveFxRates(
  repo: SpendRepository,
  fetchImpl: typeof fetch = fetch,
): Promise<FxSyncResult> {
  const { apiBaseUrl } = getRuntimeConfig();
  const url = `${apiBaseUrl.replace(/\/$/, '')}/fx`;
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 5000);

  try {
    const resp = await fetchImpl(url, {
      method: 'GET',
      headers: { Accept: 'application/json' },
      signal: controller.signal,
    });
    if (!resp.ok) {
      return { ok: false, updatedCount: 0, syncedAtIso: null, offlineFallback: true };
    }
    const data = (await resp.json()) as {
      base?: string;
      rates?: Record<string, number>;
      updated_at?: string;
    };
    if (!data.rates || typeof data.rates !== 'object') {
      return { ok: false, updatedCount: 0, syncedAtIso: null, offlineFallback: true };
    }

    const filtered: Record<string, number> = {};
    for (const [k, v] of Object.entries(data.rates)) {
      if (isCurrencyCode(k) && typeof v === 'number' && Number.isFinite(v) && v > 0) {
        filtered[k] = v;
      }
    }

    const syncedAt = data.updated_at ?? new Date().toISOString();
    const updatedCount = await repo.upsertFxRates('USD', filtered, syncedAt);
    return { ok: updatedCount > 0, updatedCount, syncedAtIso: syncedAt, offlineFallback: false };
  } catch {
    return { ok: false, updatedCount: 0, syncedAtIso: null, offlineFallback: true };
  } finally {
    clearTimeout(timer);
  }
}
