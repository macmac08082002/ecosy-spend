import 'package:ecosy_spend/data/models.dart';
import 'package:ecosy_spend/data/spend_repository.dart';
import 'package:ecosy_spend/main.dart';
import 'package:ecosy_spend/widgets/ecosy_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Full 7-screen Ecosy Spend smoke test (S1 -> S2 -> S3 -> S4 -> S5 -> S6 -> S7)',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final store = InMemorySpendStore(
      initialSettings: AppSettingsModel.defaults.copyWith(
        onboardingCompleted: false,
        localeCode: 'vi',
        currencyCode: 'VND',
        hapticsEnabled: false,
      ),
    );
    final controller = SpendController(
      store: store,
      clockNow: DateTime(2026, 11, 28, 10, 0),
    );
    await controller.initialize();

    await tester.pumpWidget(EcosySpendApp(controller: controller));
    await tester.pumpAndSettle();

    // S1 Onboarding renders with Instant Aha! Card & CTA
    expect(find.text('Kiểm soát dòng tiền trong 20 giây'), findsOneWidget);
    expect(find.text('Bắt đầu ghi chép'), findsOneWidget);

    await tester.tap(find.text('Bắt đầu ghi chép'));
    await tester.pumpAndSettle();

    // S2 Home Ledger renders with Safe-to-Spend, compact month pill & seeded upcoming bill strip
    expect(find.text('T11 / 2026'), findsOneWidget);
    expect(find.text('CÒN AN TOÀN THÁNG NÀY'), findsOneWidget);
    expect(find.text('10.000.000₫'), findsOneWidget);
    // Empty State hides bottom-right FAB '+' so it never overlaps Empty Card CTA
    expect(find.bySemanticsLabel('Lưu giao dịch'), findsNothing);

    // Day 0: 0 transactions -> Ad slot MUST be hidden!
    expect(find.text('AD'), findsNothing);

    // Open S3 3-Second Quick-Log Sheet via empty state CTA
    await tester.tap(find.text('Ghi giao dịch đầu tiên'));
    await tester.pumpAndSettle();

    // Enter 45000 + 15000 = 60.000₫ using keypad keys
    expect(find.text('000'), findsOneWidget); // VND auto 000 key
    expect(find.text('AD'), findsNothing); // S3 STRICT 0 ADS

    for (final key in const <String>['4', '5', '000', '+', '1', '5', '000']) {
      await tester.tap(find.text(key).first);
      await tester.pump();
    }
    expect(find.text('60.000₫'), findsOneWidget);

    await tester.tap(find.text('Lưu giao dịch'));
    await tester.pumpAndSettle();

    // S2 Ledger now displays the saved 60.000₫ transaction, updated safe balance (9.940.000₫),
    // and activates the bottom-right FAB '+' now that the ledger is populated
    expect(find.text('9.940.000₫'), findsOneWidget);
    expect(find.text('-60.000₫'), findsWidgets);
    expect(find.bySemanticsLabel('Lưu giao dịch'), findsOneWidget);

    // Switch to S4 Bills & Free-Trial Radar
    await tester.tap(find.text('Hóa đơn'));
    await tester.pumpAndSettle();
    expect(find.text('Hóa đơn & Dùng thử'), findsOneWidget);
    expect(find.text('CHI ĐỊNH KỲ / THÁNG'), findsOneWidget);

    // Switch to S5 Insights
    await tester.tap(find.text('Phân tích'));
    await tester.pumpAndSettle();
    expect(find.text('Phân bổ chi tiêu'), findsOneWidget);
    expect(find.text('Xu hướng 6 tháng'), findsOneWidget);

    // Switch to S7 Settings & open S6 Paywall
    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();
    expect(find.text('ECOSY PRO'), findsOneWidget);

    await tester.tap(find.text('ECOSY PRO'));
    await tester.pumpAndSettle();
    expect(find.text('Trọn đời (Lifetime)'), findsOneWidget);
    expect(find.text('Khôi phục giao dịch'), findsOneWidget);
    expect(find.text('99.000₫'), findsOneWidget);

    // Close S6 Paywall back to S7 Settings and switch language to English
    await tester.tap(find.byIcon(EcosyIcons.close));
    await tester.pumpAndSettle();
    await controller.setLocaleCode('en');
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('FINANCE & FX'), findsOneWidget);
  });
}
