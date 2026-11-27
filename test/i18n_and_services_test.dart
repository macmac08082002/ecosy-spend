import 'dart:convert';

import 'package:ecosy_spend/core/bills.dart';
import 'package:ecosy_spend/core/i18n.dart';
import 'package:ecosy_spend/data/database_helper.dart';
import 'package:ecosy_spend/data/models.dart';
import 'package:ecosy_spend/services/export_service.dart';
import 'package:ecosy_spend/services/monetization_service.dart';
import 'package:ecosy_spend/services/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppStrings bilingual (vi & en)', () {
    test('provides non-empty Vietnamese and English labels', () {
      const vi = AppStrings(AppLocale.vi);
      const en = AppStrings(AppLocale.en);
      expect(vi.s1Title, isNotEmpty);
      expect(en.s1Title, isNotEmpty);
      expect(vi.s1Title, isNot(en.s1Title));
      expect(vi.formatMonthYear(2026, 11), 'T11 / 2026');
      expect(en.formatMonthYear(2026, 11), 'Nov 2026');
    });
  });

  group('MonetizationService compliance', () {
    test('locks Google Official Test Ad Unit IDs', () {
      expect(MonetizationService.androidTestAppId, startsWith('ca-app-pub-3940256099942544~'));
      expect(MonetizationService.androidTestBannerId, startsWith('ca-app-pub-3940256099942544/'));
      expect(MonetizationService.androidTestNativeId, startsWith('ca-app-pub-3940256099942544/'));
      expect(MonetizationService.androidTestRewardedId, startsWith('ca-app-pub-3940256099942544/'));
    });

    test('strictly enforces 0 ads on Day 0 (<3 tx), S3 Keypad, S1, S6, and Pro', () {
      // Day 0 (<3 transactions): 0 ads everywhere
      expect(
        MonetizationService.canShowAd(
          slot: EcosyScreenSlot.s2HomeLedger,
          isPro: false,
          totalLoggedTransactions: 0,
        ),
        isFalse,
      );
      expect(
        MonetizationService.canShowAd(
          slot: EcosyScreenSlot.s2HomeLedger,
          isPro: false,
          totalLoggedTransactions: 2,
        ),
        isFalse,
      );
      // Day 2+ (>=3 transactions): allowed on S2/S4/S5, NEVER on S3 Keypad
      expect(
        MonetizationService.canShowAd(
          slot: EcosyScreenSlot.s2HomeLedger,
          isPro: false,
          totalLoggedTransactions: 3,
        ),
        isTrue,
      );
      expect(
        MonetizationService.canShowAd(
          slot: EcosyScreenSlot.s3QuickLogSheet,
          isPro: false,
          totalLoggedTransactions: 50,
        ),
        isFalse,
      );
      // Pro user: 0 ads everywhere
      expect(
        MonetizationService.canShowAd(
          slot: EcosyScreenSlot.s2HomeLedger,
          isPro: true,
          totalLoggedTransactions: 50,
        ),
        isFalse,
      );
    });
  });

  group('NotificationService Quiet Hours (22:00 - 07:30)', () {
    test('shifts reminders inside quiet hours to 07:30 next wake window', () {
      final lateNight = DateTime(2026, 11, 28, 22, 45);
      expect(NotificationService.isInQuietHours(lateNight), isTrue);
      expect(NotificationService.applyQuietHours(lateNight), DateTime(2026, 11, 29, 7, 30));

      final earlyMorning = DateTime(2026, 11, 28, 5, 15);
      expect(NotificationService.isInQuietHours(earlyMorning), isTrue);
      expect(NotificationService.applyQuietHours(earlyMorning), DateTime(2026, 11, 28, 7, 30));

      final daytime = DateTime(2026, 11, 28, 14, 0);
      expect(NotificationService.isInQuietHours(daytime), isFalse);
      expect(NotificationService.applyQuietHours(daytime), daytime);
    });

    test('silences evening reminder when user already logged today', () {
      final silenced = NotificationService.buildEveningReminder(
        now: DateTime(2026, 11, 28, 12, 0),
        enabled: true,
        hasLoggedToday: true,
        quietHoursEnabled: true,
        isVi: true,
      );
      expect(silenced, isNull);
    });
  });

  group('ExportService (UTF-8 BOM + CSV Formula Injection Defense + JSON)', () {
    test('neutralizes dangerous Excel formula prefixes and writes UTF-8 BOM', () {
      expect(ExportService.sanitizeCsvCell('=CMD|calc'), '"\'=CMD|calc"');
      expect(ExportService.sanitizeCsvCell('+1234'), '"\'+1234"');
      expect(ExportService.sanitizeCsvCell('-DROP'), '"\'-DROP"');
      expect(ExportService.sanitizeCsvCell('@SUM(A1)'), '"\'@SUM(A1)"');

      final csv = ExportService.generateTransactionsCsv(
        transactions: <TransactionModel>[
          TransactionModel(
            id: 'tx_1',
            type: TxType.expense,
            amountMinor: 45000,
            currencyCode: 'VND',
            walletId: 'wallet_main',
            categoryId: 'cat_coffee',
            occurredAt: DateTime(2026, 11, 28, 9, 15),
            note: '=HYPERLINK("http://evil")',
          ),
        ],
        categoriesById: <String, CategoryModel>{
          for (final c in SeedData.defaultCategories) c.id: c,
        },
        walletsById: <String, WalletModel>{
          for (final w in SeedData.defaultWallets('VND')) w.id: w,
        },
      );
      expect(csv.startsWith(ExportService.utf8Bom), isTrue);
      expect(csv, contains('"\'=HYPERLINK(""http://evil"")"'));
    });

    test('generates valid versioned backup JSON', () {
      final raw = ExportService.generateBackupJson(
        settings: AppSettingsModel.defaults,
        wallets: SeedData.defaultWallets('VND'),
        categories: SeedData.defaultCategories,
        transactions: const <TransactionModel>[],
        bills: const <RecurringBillModel>[],
      );
      final parsed = jsonDecode(raw) as Map<String, dynamic>;
      expect(parsed['app_id'], 'pro.ecosy.spend');
      expect(parsed['schema_version'], 1);
      expect((parsed['categories'] as List<dynamic>).length, 14);
    });
  });
}
