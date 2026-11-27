/**
 * Ecosy Spend — Financial Precision Money Engine
 *
 * Strict invariant: ALL currency amounts are represented as safe integer minor units
 * (e.g., VND: 1 = 1 VND; USD: 100 = $1.00). Floating-point arithmetic is never used
 * for storing, adding, subtracting, or formatting money.
 */

export type CurrencyCode =
  | 'VND'
  | 'USD'
  | 'EUR'
  | 'GBP'
  | 'JPY'
  | 'SGD'
  | 'AUD'
  | 'CAD'
  | 'KRW';

export interface CurrencyMeta {
  readonly code: CurrencyCode;
  readonly symbol: string;
  readonly nameEn: string;
  readonly nameVi: string;
  readonly decimals: 0 | 2;
  readonly symbolPosition: 'prefix' | 'suffix';
  readonly thousandsSep: ',' | '.';
  readonly decimalSep: '.' | ',';
}

export const CURRENCY_META: Readonly<Record<CurrencyCode, CurrencyMeta>> = {
  VND: {
    code: 'VND',
    symbol: '₫',
    nameEn: 'Vietnamese Dong',
    nameVi: 'Đồng Việt Nam',
    decimals: 0,
    symbolPosition: 'suffix',
    thousandsSep: '.',
    decimalSep: ',',
  },
  USD: {
    code: 'USD',
    symbol: '$',
    nameEn: 'US Dollar',
    nameVi: 'Đô la Mỹ',
    decimals: 2,
    symbolPosition: 'prefix',
    thousandsSep: ',',
    decimalSep: '.',
  },
  EUR: {
    code: 'EUR',
    symbol: '€',
    nameEn: 'Euro',
    nameVi: 'Euro',
    decimals: 2,
    symbolPosition: 'prefix',
    thousandsSep: ',',
    decimalSep: '.',
  },
  GBP: {
    code: 'GBP',
    symbol: '£',
    nameEn: 'British Pound',
    nameVi: 'Bảng Anh',
    decimals: 2,
    symbolPosition: 'prefix',
    thousandsSep: ',',
    decimalSep: '.',
  },
  JPY: {
    code: 'JPY',
    symbol: '¥',
    nameEn: 'Japanese Yen',
    nameVi: 'Yên Nhật',
    decimals: 0,
    symbolPosition: 'prefix',
    thousandsSep: ',',
    decimalSep: '.',
  },
  SGD: {
    code: 'SGD',
    symbol: 'S$',
    nameEn: 'Singapore Dollar',
    nameVi: 'Đô la Singapore',
    decimals: 2,
    symbolPosition: 'prefix',
    thousandsSep: ',',
    decimalSep: '.',
  },
  AUD: {
    code: 'AUD',
    symbol: 'A$',
    nameEn: 'Australian Dollar',
    nameVi: 'Đô la Úc',
    decimals: 2,
    symbolPosition: 'prefix',
    thousandsSep: ',',
    decimalSep: '.',
  },
  CAD: {
    code: 'CAD',
    symbol: 'C$',
    nameEn: 'Canadian Dollar',
    nameVi: 'Đô la Canada',
    decimals: 2,
    symbolPosition: 'prefix',
    thousandsSep: ',',
    decimalSep: '.',
  },
  KRW: {
    code: 'KRW',
    symbol: '₩',
    nameEn: 'South Korean Won',
    nameVi: 'Won Hàn Quốc',
    decimals: 0,
    symbolPosition: 'prefix',
    thousandsSep: ',',
    decimalSep: '.',
  },
};

export const SUPPORTED_CURRENCIES: readonly CurrencyCode[] = Object.keys(
  CURRENCY_META,
) as CurrencyCode[];

export const MAX_MINOR_AMOUNT = 999_999_999_999; // Safely below Number.MAX_SAFE_INTEGER

export function isCurrencyCode(value: string): value is CurrencyCode {
  return Object.prototype.hasOwnProperty.call(CURRENCY_META, value);
}

export function getCurrencyMeta(code: CurrencyCode): CurrencyMeta {
  return CURRENCY_META[code];
}

export function getMinorFactor(code: CurrencyCode): number {
  return CURRENCY_META[code].decimals === 0 ? 1 : 100;
}

export function assertSafeMinorInteger(value: number, label = 'amountMinor'): number {
  if (!Number.isSafeInteger(value)) {
    throw new RangeError(`${label} must be a safe integer, received: ${String(value)}`);
  }
  if (Math.abs(value) > MAX_MINOR_AMOUNT) {
    throw new RangeError(`${label} exceeds maximum safe currency magnitude: ${String(value)}`);
  }
  return value;
}

export function addMinor(a: number, b: number): number {
  return assertSafeMinorInteger(assertSafeMinorInteger(a, 'a') + assertSafeMinorInteger(b, 'b'), 'sum');
}

export function subtractMinor(a: number, b: number): number {
  return assertSafeMinorInteger(assertSafeMinorInteger(a, 'a') - assertSafeMinorInteger(b, 'b'), 'diff');
}

function addThousandsSeparator(digits: string, sep: string): string {
  if (digits.length <= 3) return digits;
  let out = '';
  let count = 0;
  for (let i = digits.length - 1; i >= 0; i -= 1) {
    if (count > 0 && count % 3 === 0) {
      out = sep + out;
    }
    out = digits[i] + out;
    count += 1;
  }
  return out;
}

export interface FormatMoneyOptions {
  readonly showSign?: boolean;
  readonly compact?: boolean;
  readonly omitSymbol?: boolean;
}

/**
 * Pure integer money formatter. Zero floating-point division.
 */
export function formatMoney(
  amountMinor: number,
  currency: CurrencyCode,
  options: FormatMoneyOptions = {},
): string {
  assertSafeMinorInteger(amountMinor, 'amountMinor');
  const meta = CURRENCY_META[currency];
  const isNegative = amountMinor < 0;
  const absMinor = Math.abs(amountMinor);

  const sign = isNegative ? '-' : options.showSign && absMinor > 0 ? '+' : '';

  if (options.compact) {
    const compactBody = formatCompactInteger(absMinor, meta.decimals);
    if (options.omitSymbol) return `${sign}${compactBody}`;
    return meta.symbolPosition === 'prefix'
      ? `${sign}${meta.symbol}${compactBody}`
      : `${sign}${compactBody}${meta.symbol}`;
  }

  let formattedNumber: string;
  if (meta.decimals === 0) {
    formattedNumber = addThousandsSeparator(String(absMinor), meta.thousandsSep);
  } else {
    const whole = Math.trunc(absMinor / 100);
    const frac = absMinor % 100;
    const wholeStr = addThousandsSeparator(String(whole), meta.thousandsSep);
    const fracStr = String(frac).padStart(2, '0');
    formattedNumber = `${wholeStr}${meta.decimalSep}${fracStr}`;
  }

  if (options.omitSymbol) {
    return `${sign}${formattedNumber}`;
  }

  return meta.symbolPosition === 'prefix'
    ? `${sign}${meta.symbol}${formattedNumber}`
    : `${sign}${formattedNumber}${meta.symbol}`;
}

function formatCompactInteger(absMinor: number, decimals: 0 | 2): string {
  const whole = decimals === 0 ? absMinor : Math.trunc(absMinor / 100);
  if (whole >= 1_000_000_000) {
    const tenths = Math.round((whole * 10) / 1_000_000_000);
    return `${Math.trunc(tenths / 10)}.${tenths % 10}B`;
  }
  if (whole >= 1_000_000) {
    const tenths = Math.round((whole * 10) / 1_000_000);
    return `${Math.trunc(tenths / 10)}.${tenths % 10}M`;
  }
  if (whole >= 10_000) {
    const tenths = Math.round((whole * 10) / 1_000);
    return `${Math.trunc(tenths / 10)}.${tenths % 10}k`;
  }
  return String(whole);
}

/**
 * Exact string-to-minor-units converter (no parseFloat multiplication drift).
 * Rounds half away from zero if the input has more decimal digits than currency supports.
 */
export function parseMajorToMinor(rawInput: string, currency: CurrencyCode): number {
  const meta = CURRENCY_META[currency];
  const trimmed = rawInput.trim().replace(/[\s_]/g, '');
  if (!trimmed) return 0;

  let sign = 1;
  let body = trimmed;
  if (body.startsWith('-')) {
    sign = -1;
    body = body.slice(1);
  } else if (body.startsWith('+')) {
    body = body.slice(1);
  }

  // Normalize grouping separators cleanly
  let normalized = body;
  if (meta.decimals === 0) {
    // Strip thousands separators ('.' or ',') for zero-decimal currencies when clearly grouped
    if (/^\d{1,3}([.,]\d{3})+$/.test(normalized)) {
      normalized = normalized.replace(/[.,]/g, '');
    } else {
      normalized = normalized.replace(/,/g, '.');
    }
  } else {
    normalized = normalized.replace(/,/g, '');
  }

  if (!/^\d+(\.\d+)?$/.test(normalized)) {
    throw new Error(`Invalid numeric money string: "${rawInput}"`);
  }

  const [wholePart = '0', fracPart = ''] = normalized.split('.');
  const wholeBig = BigInt(wholePart);
  const scale = meta.decimals === 0 ? 1n : 100n;

  let minorBig = wholeBig * scale;
  if (fracPart.length > 0) {
    if (meta.decimals === 0) {
      const firstFracDigit = Number(fracPart[0] ?? '0');
      if (firstFracDigit >= 5) {
        minorBig += 1n;
      }
    } else {
      const padded = fracPart.padEnd(3, '0');
      const kept = BigInt(padded.slice(0, 2));
      const roundDigit = Number(padded[2] ?? '0');
      minorBig += kept + (roundDigit >= 5 ? 1n : 0n);
    }
  }

  const signed = sign < 0 ? -minorBig : minorBig;
  if (signed > BigInt(MAX_MINOR_AMOUNT) || signed < BigInt(-MAX_MINOR_AMOUNT)) {
    throw new RangeError(`Parsed money amount out of range: "${rawInput}"`);
  }
  return Number(signed);
}

// =============================================================================
// Exact BigInt Rational Recursive-Descent Expression Evaluator
// =============================================================================

interface Rational {
  readonly n: bigint; // numerator
  readonly d: bigint; // denominator > 0
}

function gcdBigInt(a: bigint, b: bigint): bigint {
  let x = a < 0n ? -a : a;
  let y = b < 0n ? -b : b;
  while (y !== 0n) {
    const t = x % y;
    x = y;
    y = t;
  }
  return x === 0n ? 1n : x;
}

function makeRational(n: bigint, d: bigint): Rational {
  if (d === 0n) {
    throw new Error('DIV_BY_ZERO');
  }
  const sign = d < 0n ? -1n : 1n;
  const sn = n * sign;
  const sd = d * sign;
  const g = gcdBigInt(sn, sd);
  return { n: sn / g, d: sd / g };
}

function addRat(a: Rational, b: Rational): Rational {
  return makeRational(a.n * b.d + b.n * a.d, a.d * b.d);
}

function subRat(a: Rational, b: Rational): Rational {
  return makeRational(a.n * b.d - b.n * a.d, a.d * b.d);
}

function mulRat(a: Rational, b: Rational): Rational {
  return makeRational(a.n * b.n, a.d * b.d);
}

function divRat(a: Rational, b: Rational): Rational {
  if (b.n === 0n) {
    throw new Error('DIV_BY_ZERO');
  }
  return makeRational(a.n * b.d, a.d * b.n);
}

function decimalTokenToRational(token: string): Rational {
  const [whole = '0', frac = ''] = token.split('.');
  if (!frac) {
    return { n: BigInt(whole), d: 1n };
  }
  const denom = 10n ** BigInt(frac.length);
  const num = BigInt(whole) * denom + BigInt(frac);
  return makeRational(num, denom);
}

/**
 * Round rational value * 10^decimals to nearest integer (half away from zero).
 */
function rationalToMinorUnits(r: Rational, decimals: 0 | 2): number {
  const scale = decimals === 0 ? 1n : 100n;
  const scaledNum = r.n * scale;
  const isNeg = scaledNum < 0n;
  const absNum = isNeg ? -scaledNum : scaledNum;
  const q = absNum / r.d;
  const rem = absNum % r.d;
  const rounded = rem * 2n >= r.d ? q + 1n : q;
  const signed = isNeg ? -rounded : rounded;
  if (signed > BigInt(MAX_MINOR_AMOUNT) || signed < BigInt(-MAX_MINOR_AMOUNT)) {
    throw new Error('OVERFLOW');
  }
  return Number(signed);
}

type Token =
  | { readonly type: 'num'; readonly value: string }
  | { readonly type: 'op'; readonly value: '+' | '-' | '*' | '/' }
  | { readonly type: 'lparen' }
  | { readonly type: 'rparen' };

function tokenizeExpression(raw: string): Token[] {
  const normalized = raw
    .replace(/[×xX]/g, '*')
    .replace(/÷/g, '/')
    .replace(/[−–—]/g, '-')
    .replace(/,/g, '')
    .trim();

  const tokens: Token[] = [];
  let i = 0;

  while (i < normalized.length) {
    const ch = normalized[i]!;
    if (ch === ' ' || ch === '\t') {
      i += 1;
      continue;
    }
    if ((ch >= '0' && ch <= '9') || ch === '.') {
      let start = i;
      let dotCount = 0;
      while (i < normalized.length) {
        const c = normalized[i]!;
        if (c >= '0' && c <= '9') {
          i += 1;
        } else if (c === '.') {
          dotCount += 1;
          if (dotCount > 1) {
            throw new Error('INVALID_NUMBER');
          }
          i += 1;
        } else {
          break;
        }
      }
      const numStr = normalized.slice(start, i);
      if (numStr === '.') {
        throw new Error('INVALID_NUMBER');
      }
      tokens.push({ type: 'num', value: numStr.startsWith('.') ? `0${numStr}` : numStr });
      continue;
    }
    if (ch === '+' || ch === '-' || ch === '*' || ch === '/') {
      tokens.push({ type: 'op', value: ch });
      i += 1;
      continue;
    }
    if (ch === '(') {
      tokens.push({ type: 'lparen' });
      i += 1;
      continue;
    }
    if (ch === ')') {
      tokens.push({ type: 'rparen' });
      i += 1;
      continue;
    }
    throw new Error(`UNEXPECTED_CHAR:${ch}`);
  }

  return tokens;
}

class ExpressionParser {
  private pos = 0;
  private readonly tokens: readonly Token[];

  constructor(tokens: readonly Token[]) {
    this.tokens = tokens;
  }

  parse(): Rational {
    const result = this.parseAddSub();
    if (this.pos < this.tokens.length) {
      throw new Error('UNEXPECTED_TOKEN');
    }
    return result;
  }

  private peek(): Token | undefined {
    return this.tokens[this.pos];
  }

  private consume(): Token {
    const tok = this.tokens[this.pos];
    if (!tok) throw new Error('UNEXPECTED_EOF');
    this.pos += 1;
    return tok;
  }

  private parseAddSub(): Rational {
    let left = this.parseMulDiv();
    while (true) {
      const tok = this.peek();
      if (tok && tok.type === 'op' && (tok.value === '+' || tok.value === '-')) {
        this.consume();
        const right = this.parseMulDiv();
        left = tok.value === '+' ? addRat(left, right) : subRat(left, right);
      } else {
        break;
      }
    }
    return left;
  }

  private parseMulDiv(): Rational {
    let left = this.parseUnary();
    while (true) {
      const tok = this.peek();
      if (tok && tok.type === 'op' && (tok.value === '*' || tok.value === '/')) {
        this.consume();
        const right = this.parseUnary();
        left = tok.value === '*' ? mulRat(left, right) : divRat(left, right);
      } else {
        break;
      }
    }
    return left;
  }

  private parseUnary(): Rational {
    const tok = this.peek();
    if (tok && tok.type === 'op' && (tok.value === '+' || tok.value === '-')) {
      this.consume();
      const val = this.parseUnary();
      return tok.value === '-' ? { n: -val.n, d: val.d } : val;
    }
    return this.parsePrimary();
  }

  private parsePrimary(): Rational {
    const tok = this.peek();
    if (!tok) throw new Error('UNEXPECTED_EOF');
    if (tok.type === 'num') {
      this.consume();
      return decimalTokenToRational(tok.value);
    }
    if (tok.type === 'lparen') {
      this.consume();
      const val = this.parseAddSub();
      const close = this.peek();
      if (!close || close.type !== 'rparen') {
        throw new Error('MISSING_RPAREN');
      }
      this.consume();
      return val;
    }
    throw new Error('UNEXPECTED_TOKEN');
  }
}

export type ExpressionEvalResult =
  | { readonly ok: true; readonly amountMinor: number; readonly hasOperator: boolean }
  | { readonly ok: false; readonly error: 'EMPTY' | 'DIV_BY_ZERO' | 'OVERFLOW' | 'SYNTAX' };

/**
 * Safely evaluates a 3-second keypad expression (e.g. "45000 + 15000", "12.50 * 2")
 * into exact integer minor units without dynamic code execution or floating-point math.
 */
export function evaluateMoneyExpression(
  rawExpression: string,
  currency: CurrencyCode,
  options: { readonly allowTrailingOperator?: boolean } = {},
): ExpressionEvalResult {
  const trimmed = rawExpression.trim();
  if (!trimmed) {
    return { ok: false, error: 'EMPTY' };
  }

  try {
    let tokens = tokenizeExpression(trimmed);
    if (tokens.length === 0) {
      return { ok: false, error: 'EMPTY' };
    }

    if (options.allowTrailingOperator) {
      while (tokens.length > 0 && tokens[tokens.length - 1]?.type === 'op') {
        tokens = tokens.slice(0, -1);
      }
      if (tokens.length === 0) {
        return { ok: false, error: 'EMPTY' };
      }
    }

    const hasOperator = tokens.some((tok) => tok.type === 'op');
    const parser = new ExpressionParser(tokens);
    const rational = parser.parse();
    const amountMinor = rationalToMinorUnits(rational, CURRENCY_META[currency].decimals);
    return { ok: true, amountMinor, hasOperator };
  } catch (err) {
    const msg = err instanceof Error ? err.message : '';
    if (msg === 'DIV_BY_ZERO') return { ok: false, error: 'DIV_BY_ZERO' };
    if (msg === 'OVERFLOW') return { ok: false, error: 'OVERFLOW' };
    return { ok: false, error: 'SYNTAX' };
  }
}

/**
 * Convert minor units between two currencies using a positive FX rate
 * expressed as (1 unit of fromCurrency = rateFromTo units of toCurrency).
 * Uses high-precision integer scaling (1e8) with half-up rounding to avoid drift.
 */
export function convertMinorUnits(
  amountMinor: number,
  fromCurrency: CurrencyCode,
  toCurrency: CurrencyCode,
  rateFromTo: number,
): number {
  assertSafeMinorInteger(amountMinor, 'amountMinor');
  if (fromCurrency === toCurrency || amountMinor === 0) {
    return amountMinor;
  }
  if (!Number.isFinite(rateFromTo) || rateFromTo <= 0) {
    throw new RangeError(`FX rate must be positive and finite, received: ${String(rateFromTo)}`);
  }

  const fromScale = BigInt(getMinorFactor(fromCurrency));
  const toScale = BigInt(getMinorFactor(toCurrency));

  // Scale rate to 1e8 integer precision
  const RATE_PRECISION = 100_000_000n;
  const scaledRate = BigInt(Math.round(rateFromTo * 100_000_000));

  const isNeg = amountMinor < 0;
  const absAmount = BigInt(Math.abs(amountMinor));

  const numerator = absAmount * scaledRate * toScale;
  const denominator = fromScale * RATE_PRECISION;

  const q = numerator / denominator;
  const rem = numerator % denominator;
  const rounded = rem * 2n >= denominator ? q + 1n : q;
  const signed = isNeg ? -rounded : rounded;

  return assertSafeMinorInteger(Number(signed), 'convertedAmountMinor');
}

export interface DailySafePace {
  readonly remainingMinor: number;
  readonly daysRemainingInMonth: number;
  readonly dailySafeMinor: number;
  readonly percentUsed: number;
  readonly isOverBudget: boolean;
}

/**
 * Computes monthly budget remaining & daily safe-to-spend pace for the Home Hero Card.
 */
export function calculateDailySafePace(
  monthlyBudgetMinor: number,
  monthlySpentMinor: number,
  referenceDate: Date = new Date(),
): DailySafePace {
  assertSafeMinorInteger(monthlyBudgetMinor, 'monthlyBudgetMinor');
  assertSafeMinorInteger(monthlySpentMinor, 'monthlySpentMinor');

  const year = referenceDate.getFullYear();
  const month = referenceDate.getMonth();
  const daysInMonth = new Date(year, month + 1, 0).getDate();
  const currentDay = referenceDate.getDate();
  const daysRemainingInMonth = Math.max(1, daysInMonth - currentDay + 1);

  const remainingMinor = monthlyBudgetMinor - monthlySpentMinor;
  const isOverBudget = remainingMinor < 0;
  const dailySafeMinor = isOverBudget ? 0 : Math.trunc(remainingMinor / daysRemainingInMonth);

  const percentUsed =
    monthlyBudgetMinor <= 0
      ? monthlySpentMinor > 0
        ? 100
        : 0
      : Math.min(999, Math.round((monthlySpentMinor * 100) / monthlyBudgetMinor));

  return {
    remainingMinor,
    daysRemainingInMonth,
    dailySafeMinor,
    percentUsed,
    isOverBudget,
  };
}
