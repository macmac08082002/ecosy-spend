import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { ALL_TRANSLATION_KEYS, t, TRANSLATIONS } from '../src/core/i18n';

describe('i18n.ts — Bilingual EN & VI Completeness', () => {
  it('maintains 100% key parity and non-empty strings across EN and VI', () => {
    const enKeys = Object.keys(TRANSLATIONS.en).sort();
    const viKeys = Object.keys(TRANSLATIONS.vi).sort();
    assert.deepEqual(viKeys, enKeys);
    assert.ok(ALL_TRANSLATION_KEYS.length >= 90);

    for (const key of ALL_TRANSLATION_KEYS) {
      assert.ok(TRANSLATIONS.en[key].trim().length > 0, `Empty EN string for ${key}`);
      assert.ok(TRANSLATIONS.vi[key].trim().length > 0, `Empty VI string for ${key}`);
    }
  });

  it('interpolates runtime parameters accurately in both locales', () => {
    assert.equal(
      t('en', 'home.upcomingTrialDays', { title: 'Notion Plus', days: 2, amount: '$10.00' }),
      'Free Trial: Notion Plus auto-charges in 2d · $10.00',
    );
    assert.equal(
      t('vi', 'home.upcomingTrialDays', { title: 'Notion Plus', days: 2, amount: '250.000₫' }),
      'Gói dùng thử: Notion Plus trừ tiền sau 2 ngày · 250.000₫',
    );
  });
});
