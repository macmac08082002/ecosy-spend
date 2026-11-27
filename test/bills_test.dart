import 'package:ecosy_spend/core/bills.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BillEngine calendar & recurrence math', () {
    test('handles month-end & leap-year transitions accurately', () {
      // Leap year 2024: Jan 31 -> Feb 29 -> Mar 31
      final febLeap = BillEngine.advanceDueDate(DateTime(2024, 1, 31), BillCycle.monthly, anchorDay: 31);
      expect(febLeap, DateTime(2024, 2, 29));
      final marLeap = BillEngine.advanceDueDate(febLeap, BillCycle.monthly, anchorDay: 31);
      expect(marLeap, DateTime(2024, 3, 31));

      // Non-leap year 2025: Jan 31 -> Feb 28 -> Mar 31
      final febNonLeap = BillEngine.advanceDueDate(DateTime(2025, 1, 31), BillCycle.monthly, anchorDay: 31);
      expect(febNonLeap, DateTime(2025, 2, 28));
      final marNonLeap = BillEngine.advanceDueDate(febNonLeap, BillCycle.monthly, anchorDay: 31);
      expect(marNonLeap, DateTime(2025, 3, 31));

      // Yearly leap day: 2024-02-29 -> 2025-02-28
      final yearlyAfterLeap = BillEngine.advanceDueDate(DateTime(2024, 2, 29), BillCycle.yearly, anchorDay: 29);
      expect(yearlyAfterLeap, DateTime(2025, 2, 28));
    });

    test('computes monthly & annual burn accurately in integer minor units', () {
      final bills = <RecurringBillModel>[
        RecurringBillModel(
          id: 'b1',
          name: 'Netflix',
          amountMinor: 260000,
          currencyCode: 'VND',
          cycle: BillCycle.monthly,
          nextDueDate: DateTime(2026, 12, 1),
          anchorDay: 1,
          categoryId: 'cat_subs',
          iconKey: 'film',
        ),
        RecurringBillModel(
          id: 'b2',
          name: 'Insurance',
          amountMinor: 1200000,
          currencyCode: 'VND',
          cycle: BillCycle.yearly,
          nextDueDate: DateTime(2027, 1, 15),
          anchorDay: 15,
          categoryId: 'cat_health',
          iconKey: 'shield_check',
        ),
      ];
      expect(BillEngine.totalMonthlyBurnMinor(bills), 360000);
      expect(BillEngine.totalAnnualBurnMinor(bills), 260000 * 12 + 1200000);
    });

    test('prioritizes Free Trials ending soon ahead of regular bills and computes T-3 / T-1 alerts', () {
      final now = DateTime(2026, 11, 28);
      final regularSoon = RecurringBillModel(
        id: 'bill_1',
        name: 'Internet FPT',
        amountMinor: 230000,
        currencyCode: 'VND',
        cycle: BillCycle.monthly,
        nextDueDate: DateTime(2026, 11, 29),
        anchorDay: 29,
        categoryId: 'cat_bills',
        iconKey: 'wifi',
        isFreeTrial: false,
      );
      final trialIn3Days = RecurringBillModel(
        id: 'trial_1',
        name: 'Adobe CC Trial',
        amountMinor: 550000,
        currencyCode: 'VND',
        cycle: BillCycle.monthly,
        nextDueDate: DateTime(2026, 12, 1),
        anchorDay: 1,
        categoryId: 'cat_subs',
        iconKey: 'pen_tool',
        isFreeTrial: true,
      );

      expect(BillEngine.alertLevel(regularSoon, now), BillAlertLevel.urgentT1);
      expect(BillEngine.alertLevel(trialIn3Days, now), BillAlertLevel.warningT3);

      final sorted = BillEngine.sortByPriority(<RecurringBillModel>[regularSoon, trialIn3Days], now);
      expect(sorted.first.id, 'trial_1');
    });

    test('BillCatalog contains 20 curated VN & International services', () {
      expect(BillCatalog.items.length, 20);
      expect(BillCatalog.onboardingFeatured.length, greaterThanOrEqualTo(6));
    });
  });
}
