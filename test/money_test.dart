import 'package:ecosy_spend/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoneyFormatter & SupportedCurrencies', () {
    test('formats zero-decimal currencies cleanly (VND, JPY, KRW)', () {
      expect(MoneyFormatter.format(45000, 'VND'), '45.000₫');
      expect(MoneyFormatter.format(150000000, 'VND'), '150.000.000₫');
      expect(MoneyFormatter.format(-125000, 'VND'), '-125.000₫');
      expect(MoneyFormatter.format(125000, 'VND', signed: true), '+125.000₫');
      expect(MoneyFormatter.format(180000, 'JPY'), '¥180,000');
      expect(MoneyFormatter.format(1500000, 'KRW'), '₩1,500,000');
    });

    test('formats two-decimal currencies cleanly (USD, EUR, GBP, SGD)', () {
      expect(MoneyFormatter.format(1250, 'USD'), '\$12.50');
      expect(MoneyFormatter.format(100005, 'USD'), '\$1,000.05');
      expect(MoneyFormatter.format(499, 'EUR'), '€4,99');
      expect(MoneyFormatter.format(2500, 'GBP'), '£25.00');
      expect(MoneyFormatter.format(1990, 'SGD'), 'S\$19.90');
    });

    test('usesTripleZeroKey is true for VND/JPY/KRW and false for USD/EUR/GBP/SGD', () {
      expect(SupportedCurrencies.of('VND').usesTripleZeroKey, isTrue);
      expect(SupportedCurrencies.of('JPY').usesTripleZeroKey, isTrue);
      expect(SupportedCurrencies.of('KRW').usesTripleZeroKey, isTrue);
      expect(SupportedCurrencies.of('USD').usesTripleZeroKey, isFalse);
      expect(SupportedCurrencies.of('EUR').usesTripleZeroKey, isFalse);
      expect(SupportedCurrencies.of('GBP').usesTripleZeroKey, isFalse);
      expect(SupportedCurrencies.of('SGD').usesTripleZeroKey, isFalse);
    });

    test('parses user major input directly into exact integer minor units', () {
      expect(MoneyFormatter.parseMajorInput('10.000.000', 'VND'), 10000000);
      expect(MoneyFormatter.parseMajorInput('12.50', 'USD'), 1250);
      expect(MoneyFormatter.parseMajorInput('0.1', 'USD'), 10);
      expect(MoneyFormatter.parseMajorInput('-50', 'USD'), isNull);
      expect(MoneyFormatter.parseMajorInput('abc', 'VND'), isNull);
    });
  });

  group('ExpressionEvaluator (Recursive-Descent Exact BigInt)', () {
    test('evaluates VND expressions accurately', () {
      expect(ExpressionEvaluator.evaluate('45000 + 15000', 'VND').minorUnits, 60000);
      expect(ExpressionEvaluator.evaluate('(100000 - 20000) / 4', 'VND').minorUnits, 20000);
      expect(ExpressionEvaluator.evaluate('35000 × 2 + 10000', 'VND').minorUnits, 80000);
      expect(ExpressionEvaluator.evaluate('90000 ÷ 3', 'VND').minorUnits, 30000);
    });

    test('evaluates USD decimal expressions with ZERO floating-point drift', () {
      // Classic IEEE-754 trap: 0.1 + 0.2 = 0.30000000000000004 -> must be exact 30 cents!
      expect(ExpressionEvaluator.evaluate('0.1 + 0.2', 'USD').minorUnits, 30);
      expect(ExpressionEvaluator.evaluate('12.50 * 2', 'USD').minorUnits, 2500);
      expect(ExpressionEvaluator.evaluate('19.99 + 0.01', 'USD').minorUnits, 2000);
      expect(ExpressionEvaluator.evaluate('100 / 4 - 5.25', 'USD').minorUnits, 1975);
    });

    test('handles division by zero, syntax errors, and nonPositive guard', () {
      final divZero = ExpressionEvaluator.evaluate('50000 / 0', 'VND');
      expect(divZero.isOk, isFalse);
      expect(divZero.error, ExpressionErrorType.divisionByZero);

      final badSyntax = ExpressionEvaluator.evaluate('(45 +', 'VND');
      expect(badSyntax.isOk, isFalse);
      expect(badSyntax.error, ExpressionErrorType.invalidSyntax);

      final zeroVal = ExpressionEvaluator.evaluate('50 - 50', 'VND', requirePositive: true);
      expect(zeroVal.isOk, isFalse);
      expect(zeroVal.error, ExpressionErrorType.nonPositive);
    });

    test('evaluatePreview handles trailing operator while user types', () {
      expect(ExpressionEvaluator.evaluatePreview('45000+', 'VND').minorUnits, 45000);
      expect(ExpressionEvaluator.evaluatePreview('', 'VND').minorUnits, 0);
    });
  });

  group('MoneyMath', () {
    test('computes integer basis points, daily safe spend, and FX conversion', () {
      expect(MoneyMath.percentageBps(8000000, 10000000), 8000);
      expect(MoneyMath.percentageWhole(85, 100), 85);
      expect(MoneyMath.dailySafeMinor(3000000, 10), 300000);
      expect(MoneyMath.dailySafeMinor(-50000, 10), 0);
      // $10.00 (1000 minor) -> VND at 25,000 VND/USD (rateMicro = 25000 * 1_000_000)
      expect(
        MoneyMath.convertMinor(
          amountMinor: 1000,
          fromCurrency: 'USD',
          toCurrency: 'VND',
          rateMicro: 25000000000,
        ),
        250000,
      );
    });
  });
}
