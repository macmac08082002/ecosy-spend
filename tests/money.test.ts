import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import {
  addMinor,
  assertSafeMinorInteger,
  calculateDailySafePace,
  convertMinorUnits,
  evaluateMoneyExpression,
  formatMoney,
  parseMajorToMinor,
  subtractMinor,
} from '../src/core/money';

describe('money.ts — Integer Minor-Unit Financial Engine', () => {
  it('enforces safe integer minor units and rejects floats', () => {
    assert.equal(addMinor(45_000, 15_000), 60_000);
    assert.equal(subtractMinor(100_000, 35_500), 64_500);
    assert.throws(() => assertSafeMinorInteger(12.34), RangeError);
    assert.throws(() => assertSafeMinorInteger(Number.NaN), RangeError);
  });

  it('parses major strings without IEEE-754 floating-point drift', () => {
    assert.equal(parseMajorToMinor('19.99', 'USD'), 1999);
    assert.equal(parseMajorToMinor('12.505', 'USD'), 1251); // Half-up rounding
    assert.equal(parseMajorToMinor('45.000', 'VND'), 45_000);
    assert.equal(parseMajorToMinor('1,250,000', 'VND'), 1_250_000);
    assert.equal(parseMajorToMinor('999.9', 'JPY'), 1000);
    assert.equal(parseMajorToMinor('-18.50', 'EUR'), -1850);
  });

  it('evaluates 3-second keypad expressions with exact BigInt rational math (zero eval)', () => {
    const vndSum = evaluateMoneyExpression('45000 + 15000', 'VND');
    assert.equal(vndSum.ok, true);
    if (vndSum.ok) {
      assert.equal(vndSum.amountMinor, 60_000);
      assert.equal(vndSum.hasOperator, true);
    }

    const usdMul = evaluateMoneyExpression('12.50 * 2', 'USD');
    assert.equal(usdMul.ok, true);
    if (usdMul.ok) assert.equal(usdMul.amountMinor, 2500);

    // Famous IEEE-754 trap: 0.1 + 0.2 must be EXACTLY 30 cents
    const exactFloatTrap = evaluateMoneyExpression('0.1 + 0.2', 'USD');
    assert.equal(exactFloatTrap.ok, true);
    if (exactFloatTrap.ok) assert.equal(exactFloatTrap.amountMinor, 30);

    // Operator precedence & unicode symbols
    const precedence = evaluateMoneyExpression('10 + 5 × 2 − 4 ÷ 2', 'USD');
    assert.equal(precedence.ok, true);
    if (precedence.ok) assert.equal(precedence.amountMinor, 1800);

    // Rounding repeating decimals
    const third = evaluateMoneyExpression('100 / 3', 'USD');
    assert.equal(third.ok, true);
    if (third.ok) assert.equal(third.amountMinor, 3333);

    // Trailing operator preview while typing
    const trailing = evaluateMoneyExpression('45000 + ', 'VND', { allowTrailingOperator: true });
    assert.equal(trailing.ok, true);
    if (trailing.ok) assert.equal(trailing.amountMinor, 45_000);

    // Division by zero & injection safety
    const divZero = evaluateMoneyExpression('50 / 0', 'USD');
    assert.deepEqual(divZero, { ok: false, error: 'DIV_BY_ZERO' });

    const malicious = evaluateMoneyExpression('process.exit(1)', 'USD');
    assert.deepEqual(malicious, { ok: false, error: 'SYNTAX' });
  });

  it('formats zero-decimal (VND/JPY) and two-decimal (USD/EUR) currencies cleanly', () => {
    assert.equal(formatMoney(45_000, 'VND'), '45.000₫');
    assert.equal(formatMoney(-1_250_000, 'VND'), '-1.250.000₫');
    assert.equal(formatMoney(1850, 'USD'), '$18.50');
    assert.equal(formatMoney(-540, 'USD'), '-$5.40');
    assert.equal(formatMoney(120_000, 'USD', { showSign: true }), '+$1,200.00');
    assert.equal(formatMoney(1500, 'JPY'), '¥1,500');
    assert.equal(formatMoney(2_500_000, 'VND', { compact: true }), '2.5M₫');
  });

  it('converts minor units accurately across mixed decimal currencies', () => {
    // $10.00 (1000 cents) -> VND at 25,400 = 254,000 VND
    assert.equal(convertMinorUnits(1000, 'USD', 'VND', 25_400), 254_000);
    // 254,000 VND -> USD at 1/25,400 = 1000 cents ($10.00)
    assert.equal(convertMinorUnits(254_000, 'VND', 'USD', 1 / 25_400), 1000);
    // $15.00 -> JPY at 152 = ¥2,280
    assert.equal(convertMinorUnits(1500, 'USD', 'JPY', 152), 2280);
  });

  it('calculates daily safe-to-spend pace accurately', () => {
    // November has 30 days. On Nov 21, 10 days remain (21..30 inclusive).
    const pace = calculateDailySafePace(300_000, 150_000, new Date(2026, 10, 21));
    assert.equal(pace.remainingMinor, 150_000);
    assert.equal(pace.daysRemainingInMonth, 10);
    assert.equal(pace.dailySafeMinor, 15_000);
    assert.equal(pace.percentUsed, 50);
    assert.equal(pace.isOverBudget, false);

    const over = calculateDailySafePace(100_000, 125_000, new Date(2026, 10, 21));
    assert.equal(over.isOverBudget, true);
    assert.equal(over.dailySafeMinor, 0);
    assert.equal(over.percentUsed, 125);
  });
});
