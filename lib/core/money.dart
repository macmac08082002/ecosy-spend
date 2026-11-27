/// Integer minor-unit currency formatting, parsing, and safe recursive-descent
/// expression evaluation for Ecosy Spend.
///
/// Strict financial invariant: monetary values are ALWAYS stored and computed
/// using integer minor units (`int` / `BigInt`) — never IEEE-754 `double`.
library;

class CurrencySpec {
  const CurrencySpec({
    required this.code,
    required this.symbol,
    required this.decimalDigits,
    required this.symbolAfter,
    required this.thousandsSeparator,
    required this.decimalSeparator,
    required this.defaultMonthlyBudgetMinor,
  });

  final String code;
  final String symbol;
  final int decimalDigits;
  final bool symbolAfter;
  final String thousandsSeparator;
  final String decimalSeparator;
  final int defaultMonthlyBudgetMinor;

  bool get usesTripleZeroKey => decimalDigits == 0;

  int get minorFactor {
    var factor = 1;
    for (var i = 0; i < decimalDigits; i++) {
      factor *= 10;
    }
    return factor;
  }
}

class SupportedCurrencies {
  SupportedCurrencies._();

  static const CurrencySpec vnd = CurrencySpec(
    code: 'VND',
    symbol: '₫',
    decimalDigits: 0,
    symbolAfter: true,
    thousandsSeparator: '.',
    decimalSeparator: ',',
    defaultMonthlyBudgetMinor: 10000000,
  );

  static const CurrencySpec usd = CurrencySpec(
    code: 'USD',
    symbol: '\$',
    decimalDigits: 2,
    symbolAfter: false,
    thousandsSeparator: ',',
    decimalSeparator: '.',
    defaultMonthlyBudgetMinor: 150000,
  );

  static const CurrencySpec eur = CurrencySpec(
    code: 'EUR',
    symbol: '€',
    decimalDigits: 2,
    symbolAfter: false,
    thousandsSeparator: '.',
    decimalSeparator: ',',
    defaultMonthlyBudgetMinor: 150000,
  );

  static const CurrencySpec gbp = CurrencySpec(
    code: 'GBP',
    symbol: '£',
    decimalDigits: 2,
    symbolAfter: false,
    thousandsSeparator: ',',
    decimalSeparator: '.',
    defaultMonthlyBudgetMinor: 120000,
  );

  static const CurrencySpec jpy = CurrencySpec(
    code: 'JPY',
    symbol: '¥',
    decimalDigits: 0,
    symbolAfter: false,
    thousandsSeparator: ',',
    decimalSeparator: '.',
    defaultMonthlyBudgetMinor: 180000,
  );

  static const CurrencySpec krw = CurrencySpec(
    code: 'KRW',
    symbol: '₩',
    decimalDigits: 0,
    symbolAfter: false,
    thousandsSeparator: ',',
    decimalSeparator: '.',
    defaultMonthlyBudgetMinor: 1500000,
  );

  static const CurrencySpec sgd = CurrencySpec(
    code: 'SGD',
    symbol: 'S\$',
    decimalDigits: 2,
    symbolAfter: false,
    thousandsSeparator: ',',
    decimalSeparator: '.',
    defaultMonthlyBudgetMinor: 200000,
  );

  static const List<CurrencySpec> all = <CurrencySpec>[
    vnd,
    usd,
    eur,
    gbp,
    jpy,
    krw,
    sgd,
  ];

  static const Map<String, CurrencySpec> byCode = <String, CurrencySpec>{
    'VND': vnd,
    'USD': usd,
    'EUR': eur,
    'GBP': gbp,
    'JPY': jpy,
    'KRW': krw,
    'SGD': sgd,
  };

  static CurrencySpec of(String code) {
    return byCode[code.toUpperCase()] ?? vnd;
  }
}

class MoneyFormatter {
  MoneyFormatter._();

  static String format(
    int minorUnits,
    String currencyCode, {
    bool signed = false,
    bool showSymbol = true,
  }) {
    final spec = SupportedCurrencies.of(currencyCode);
    final isNegative = minorUnits < 0;
    final absBig = BigInt.from(minorUnits).abs();
    final factor = BigInt.from(spec.minorFactor);

    final wholePart = absBig ~/ factor;
    final fracPart = absBig % factor;

    final groupedWhole = _groupDigits(wholePart.toString(), spec.thousandsSeparator);
    final buffer = StringBuffer();

    if (isNegative) {
      buffer.write('-');
    } else if (signed && minorUnits > 0) {
      buffer.write('+');
    }

    if (showSymbol && !spec.symbolAfter) {
      buffer.write(spec.symbol);
    }

    buffer.write(groupedWhole);
    if (spec.decimalDigits > 0) {
      buffer.write(spec.decimalSeparator);
      buffer.write(fracPart.toString().padLeft(spec.decimalDigits, '0'));
    }

    if (showSymbol && spec.symbolAfter) {
      buffer.write(spec.symbol);
    }

    return buffer.toString();
  }

  /// Compact chart axis format (e.g., 4.5M, 850K, $1.2K) using integer math.
  static String formatCompact(int minorUnits, String currencyCode) {
    final spec = SupportedCurrencies.of(currencyCode);
    final isNeg = minorUnits < 0;
    final absMajorTenths =
        (BigInt.from(minorUnits).abs() * BigInt.from(10)) ~/ BigInt.from(spec.minorFactor);
    final major = absMajorTenths ~/ BigInt.from(10);

    String core;
    if (major >= BigInt.from(1000000000)) {
      final bTenths = (major * BigInt.from(10)) ~/ BigInt.from(1000000000);
      core = '${_formatTenths(bTenths)}B';
    } else if (major >= BigInt.from(1000000)) {
      final mTenths = (major * BigInt.from(10)) ~/ BigInt.from(1000000);
      core = '${_formatTenths(mTenths)}M';
    } else if (major >= BigInt.from(1000)) {
      final kTenths = (major * BigInt.from(10)) ~/ BigInt.from(1000);
      core = '${_formatTenths(kTenths)}K';
    } else {
      core = major.toString();
    }

    final sign = isNeg ? '-' : '';
    return spec.symbolAfter ? '$sign$core${spec.symbol}' : '$sign${spec.symbol}$core';
  }

  static String _formatTenths(BigInt tenths) {
    final whole = tenths ~/ BigInt.from(10);
    final rem = tenths % BigInt.from(10);
    return rem == BigInt.zero ? whole.toString() : '$whole.$rem';
  }

  static String _groupDigits(String digits, String separator) {
    if (digits.length <= 3) return digits;
    final out = StringBuffer();
    final firstGroup = digits.length % 3;
    var index = 0;
    if (firstGroup > 0) {
      out.write(digits.substring(0, firstGroup));
      index = firstGroup;
      if (index < digits.length) {
        out.write(separator);
      }
    }
    while (index < digits.length) {
      out.write(digits.substring(index, index + 3));
      index += 3;
      if (index < digits.length) {
        out.write(separator);
      }
    }
    return out.toString();
  }

  /// Parses a user-entered numeric string directly into exact integer minor units.
  /// Returns `null` if invalid or negative.
  static int? parseMajorInput(String raw, String currencyCode) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final spec = SupportedCurrencies.of(currencyCode);

    // Strip spaces and currency symbols.
    var cleaned = trimmed
        .replaceAll(' ', '')
        .replaceAll('₫', '')
        .replaceAll('\$', '')
        .replaceAll('€', '')
        .replaceAll('£', '')
        .replaceAll('¥', '')
        .replaceAll('₩', '')
        .replaceAll('S', '');

    if (cleaned.isEmpty || cleaned.startsWith('-')) return null;

    if (spec.decimalDigits == 0) {
      // Remove thousands separators (. or ,).
      cleaned = cleaned.replaceAll('.', '').replaceAll(',', '');
      if (!RegExp(r'^\d+$').hasMatch(cleaned)) return null;
      final val = BigInt.tryParse(cleaned);
      if (val == null || val > BigInt.from(9000000000000000)) return null;
      return val.toInt();
    }

    // For 2-decimal currencies, normalize comma/dot cleanly.
    final lastDot = cleaned.lastIndexOf('.');
    final lastComma = cleaned.lastIndexOf(',');
    String wholeStr;
    String fracStr = '';

    if (lastDot != -1 && lastComma != -1) {
      final decPos = lastDot > lastComma ? lastDot : lastComma;
      wholeStr = cleaned.substring(0, decPos).replaceAll('.', '').replaceAll(',', '');
      fracStr = cleaned.substring(decPos + 1);
    } else if (lastComma != -1 && spec.decimalSeparator == ',') {
      final after = cleaned.substring(lastComma + 1);
      if (after.length <= 2) {
        wholeStr = cleaned.substring(0, lastComma).replaceAll('.', '').replaceAll(',', '');
        fracStr = after;
      } else {
        wholeStr = cleaned.replaceAll(',', '');
      }
    } else if (lastDot != -1) {
      final after = cleaned.substring(lastDot + 1);
      if (after.length <= 2) {
        wholeStr = cleaned.substring(0, lastDot).replaceAll(',', '').replaceAll('.', '');
        fracStr = after;
      } else {
        wholeStr = cleaned.replaceAll('.', '').replaceAll(',', '');
      }
    } else {
      wholeStr = cleaned.replaceAll(',', '').replaceAll('.', '');
    }

    if (wholeStr.isEmpty) wholeStr = '0';
    if (!RegExp(r'^\d+$').hasMatch(wholeStr)) return null;
    if (fracStr.isNotEmpty && !RegExp(r'^\d+$').hasMatch(fracStr)) return null;

    final paddedFrac = fracStr.padRight(spec.decimalDigits, '0').substring(0, spec.decimalDigits);
    final total = BigInt.parse(wholeStr) * BigInt.from(spec.minorFactor) + BigInt.parse(paddedFrac);
    if (total > BigInt.from(9000000000000000)) return null;
    return total.toInt();
  }
}

class MoneyMath {
  MoneyMath._();

  /// Computes exact integer basis points (10000 = 100.00%, 8000 = 80.00%).
  static int percentageBps(int partMinor, int totalMinor) {
    if (totalMinor <= 0 || partMinor <= 0) return 0;
    final num = BigInt.from(partMinor) * BigInt.from(10000);
    final den = BigInt.from(totalMinor);
    return ((num + (den ~/ BigInt.two)) ~/ den).toInt();
  }

  /// Integer percent (0..999).
  static int percentageWhole(int partMinor, int totalMinor) {
    if (totalMinor <= 0 || partMinor <= 0) return 0;
    final num = BigInt.from(partMinor) * BigInt.from(100);
    final den = BigInt.from(totalMinor);
    return ((num + (den ~/ BigInt.two)) ~/ den).toInt();
  }

  /// Safe daily budget allowance using integer division (floors to safe spend).
  static int dailySafeMinor(int remainingMinor, int daysLeft) {
    if (remainingMinor <= 0 || daysLeft <= 0) return 0;
    return remainingMinor ~/ daysLeft;
  }

  /// Convert minor units across currencies using an FX rate stored as integer micro-units
  /// (`rateMicro` = target major per 1 source major * 1_000_000).
  static int convertMinor({
    required int amountMinor,
    required String fromCurrency,
    required String toCurrency,
    required int rateMicro,
  }) {
    if (fromCurrency.toUpperCase() == toCurrency.toUpperCase()) return amountMinor;
    if (rateMicro <= 0) return amountMinor;
    final fromSpec = SupportedCurrencies.of(fromCurrency);
    final toSpec = SupportedCurrencies.of(toCurrency);

    final num = BigInt.from(amountMinor) *
        BigInt.from(rateMicro) *
        BigInt.from(toSpec.minorFactor);
    final den = BigInt.from(1000000) * BigInt.from(fromSpec.minorFactor);
    final isNeg = num.isNegative;
    final absNum = num.abs();
    final rounded = (absNum + (den ~/ BigInt.two)) ~/ den;
    return (isNeg ? -rounded : rounded).toInt();
  }
}

enum ExpressionErrorType {
  empty,
  divisionByZero,
  invalidSyntax,
  overflow,
  nonPositive,
}

class ExpressionResult {
  const ExpressionResult.ok(this.minorUnits) : error = null;
  const ExpressionResult.err(this.error) : minorUnits = null;

  final int? minorUnits;
  final ExpressionErrorType? error;

  bool get isOk => error == null && minorUnits != null;
}

/// Safe Recursive-Descent Expression Parser backed by scaled `BigInt` (10^6).
/// Eliminates all floating-point rounding drift and code-injection vectors.
class ExpressionEvaluator {
  ExpressionEvaluator._();

  static final BigInt _scale = BigInt.from(1000000);
  static const int _scaleDigits = 6;
  static final BigInt _maxMinor = BigInt.from(900000000000000); // 9e14

  static ExpressionResult evaluate(
    String rawExpression,
    String currencyCode, {
    bool requirePositive = false,
  }) {
    final normalized = _normalize(rawExpression);
    if (normalized.isEmpty) {
      return const ExpressionResult.err(ExpressionErrorType.empty);
    }

    try {
      final parser = _RecursiveDescentParser(normalized);
      final scaledValue = parser.parse();
      if (!parser.isAtEnd) {
        return const ExpressionResult.err(ExpressionErrorType.invalidSyntax);
      }
      final minorBig = _scaledToMinor(scaledValue, SupportedCurrencies.of(currencyCode));
      if (minorBig.abs() > _maxMinor) {
        return const ExpressionResult.err(ExpressionErrorType.overflow);
      }
      final minor = minorBig.toInt();
      if (requirePositive && minor <= 0) {
        return const ExpressionResult.err(ExpressionErrorType.nonPositive);
      }
      return ExpressionResult.ok(minor);
    } on _DivisionByZeroException {
      return const ExpressionResult.err(ExpressionErrorType.divisionByZero);
    } on _SyntaxException {
      return const ExpressionResult.err(ExpressionErrorType.invalidSyntax);
    }
  }

  /// Evaluates partial expressions during keypad typing (trims trailing operator).
  static ExpressionResult evaluatePreview(String rawExpression, String currencyCode) {
    var expr = _normalize(rawExpression);
    if (expr.isEmpty) return const ExpressionResult.ok(0);

    while (expr.isNotEmpty && _isOperatorChar(expr[expr.length - 1])) {
      expr = expr.substring(0, expr.length - 1);
    }
    if (expr.isEmpty) return const ExpressionResult.ok(0);
    return evaluate(expr, currencyCode, requirePositive: false);
  }

  static String _normalize(String raw) {
    return raw
        .replaceAll(' ', '')
        .replaceAll('×', '*')
        .replaceAll('x', '*')
        .replaceAll('X', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll(',', '.');
  }

  static bool _isOperatorChar(String ch) {
    return ch == '+' || ch == '-' || ch == '*' || ch == '/';
  }

  static BigInt _scaledToMinor(BigInt scaledValue, CurrencySpec spec) {
    // scaledValue represents actualValue * 10^6.
    // We want actualValue * 10^decimalDigits rounded half-away-from-zero.
    final shift = _scaleDigits - spec.decimalDigits;
    if (shift == 0) return scaledValue;
    final divisor = BigInt.from(10).pow(shift);
    final isNeg = scaledValue.isNegative;
    final absVal = scaledValue.abs();
    final half = divisor ~/ BigInt.two;
    final rounded = (absVal + half) ~/ divisor;
    return isNeg ? -rounded : rounded;
  }
}

class _DivisionByZeroException implements Exception {}

class _SyntaxException implements Exception {}

class _RecursiveDescentParser {
  _RecursiveDescentParser(this.input);

  final String input;
  int _pos = 0;

  bool get isAtEnd => _pos >= input.length;

  String get _current => input[_pos];

  BigInt parse() {
    final result = _parseAddSub();
    return result;
  }

  BigInt _parseAddSub() {
    var left = _parseMulDiv();
    while (!isAtEnd && (_current == '+' || _current == '-')) {
      final op = _current;
      _pos++;
      final right = _parseMulDiv();
      left = op == '+' ? left + right : left - right;
    }
    return left;
  }

  BigInt _parseMulDiv() {
    var left = _parseUnary();
    while (!isAtEnd && (_current == '*' || _current == '/')) {
      final op = _current;
      _pos++;
      final right = _parseUnary();
      if (op == '*') {
        // (left * right) / scale with half-away-from-zero rounding.
        final prod = left * right;
        final isNeg = prod.isNegative;
        final absProd = prod.abs();
        final half = ExpressionEvaluator._scale ~/ BigInt.two;
        final scaled = (absProd + half) ~/ ExpressionEvaluator._scale;
        left = isNeg ? -scaled : scaled;
      } else {
        if (right == BigInt.zero) {
          throw _DivisionByZeroException();
        }
        // (left * scale) / right with half-away-from-zero rounding.
        final num = left * ExpressionEvaluator._scale;
        final isNeg = num.isNegative != right.isNegative;
        final absNum = num.abs();
        final absDen = right.abs();
        final half = absDen ~/ BigInt.two;
        final quot = (absNum + half) ~/ absDen;
        left = isNeg ? -quot : quot;
      }
    }
    return left;
  }

  BigInt _parseUnary() {
    if (!isAtEnd && _current == '+') {
      _pos++;
      return _parseUnary();
    }
    if (!isAtEnd && _current == '-') {
      _pos++;
      return -_parseUnary();
    }
    return _parsePrimary();
  }

  BigInt _parsePrimary() {
    if (isAtEnd) {
      throw _SyntaxException();
    }
    if (_current == '(') {
      _pos++;
      final val = _parseAddSub();
      if (isAtEnd || _current != ')') {
        throw _SyntaxException();
      }
      _pos++;
      return val;
    }
    return _parseNumber();
  }

  BigInt _parseNumber() {
    final start = _pos;
    var hasDot = false;
    var digitCount = 0;

    while (!isAtEnd) {
      final ch = _current;
      if (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) {
        digitCount++;
        _pos++;
      } else if (ch == '.' && !hasDot) {
        hasDot = true;
        _pos++;
      } else {
        break;
      }
    }

    if (digitCount == 0) {
      throw _SyntaxException();
    }

    final token = input.substring(start, _pos);
    final parts = token.split('.');
    final wholeStr = parts[0].isEmpty ? '0' : parts[0];
    final fracRaw = parts.length > 1 ? parts[1] : '';

    final wholeBig = BigInt.parse(wholeStr);
    String frac6;
    if (fracRaw.length >= ExpressionEvaluator._scaleDigits) {
      frac6 = fracRaw.substring(0, ExpressionEvaluator._scaleDigits);
    } else {
      frac6 = fracRaw.padRight(ExpressionEvaluator._scaleDigits, '0');
    }

    return wholeBig * ExpressionEvaluator._scale + BigInt.parse(frac6);
  }
}
