import 'dart:io';

import 'package:ecosy_spend/data/models.dart';
import 'package:ecosy_spend/data/spend_repository.dart';
import 'package:ecosy_spend/main.dart';
import 'package:ecosy_spend/services/fx_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _FakeFxSyncService extends FxSyncService {
  _FakeFxSyncService({this.payload, this.error});

  final FxSyncPayload? payload;
  final Object? error;
  int callCount = 0;

  @override
  Future<FxSyncPayload> fetchLiveRates() async {
    callCount += 1;
    if (error != null) throw error!;
    return payload!;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const liveSampleJson = '''
{
  "service": "ecosy-spend-fx",
  "base": "USD",
  "source": "open.er-api.com",
  "updatedAt": "2026-11-27T00:02:31.000Z",
  "fetchedAt": "2026-11-27T20:19:04.811Z",
  "cached": true,
  "degraded": false,
  "currencies": ["USD", "VND", "EUR", "GBP", "JPY", "KRW", "SGD", "AUD", "CAD"],
  "ratesMicrosPerUsd": {
    "USD": 1000000,
    "VND": 25812618974,
    "EUR": 911313,
    "GBP": 763031,
    "JPY": 159277231,
    "KRW": 1343841909,
    "SGD": 1290189,
    "AUD": 1507528,
    "CAD": 1424068
  }
}
''';

  group('FxSyncService.parseFxPayload', () {
    test('parses real api.ecosy.pro/v1/spend/fx payload into exact integer micros', () {
      final parsed = FxSyncService.parseFxPayload(liveSampleJson);
      expect(parsed.baseCurrency, 'USD');
      expect(parsed.source, 'open.er-api.com');
      expect(parsed.cached, isTrue);
      expect(parsed.degraded, isFalse);
      expect(parsed.ratesMicrosPerUsd.length, 9);
      expect(parsed.ratesMicrosPerUsd['USD'], 1000000);
      expect(parsed.ratesMicrosPerUsd['VND'], 25812618974);
      expect(parsed.ratesMicrosPerUsd['EUR'], 911313);
      expect(parsed.ratesMicrosPerUsd['GBP'], 763031);
      expect(parsed.ratesMicrosPerUsd['JPY'], 159277231);
      expect(parsed.ratesMicrosPerUsd['KRW'], 1343841909);
      expect(parsed.ratesMicrosPerUsd['SGD'], 1290189);
      expect(parsed.ratesMicrosPerUsd['AUD'], 1507528);
      expect(parsed.ratesMicrosPerUsd['CAD'], 1424068);

      final syncedAt = DateTime(2026, 11, 28, 3, 20);
      final models = parsed.toFxRateModels(syncedAt);
      expect(models.length, 8); // 8 USD_<CODE> cross pairs (excludes redundant USD_USD)
      final usdVnd = models.firstWhere((m) => m.pair == 'USD_VND');
      expect(usdVnd.rateMicro, 25812618974);
      expect(usdVnd.updatedAt, syncedAt);
    });

    test('filters out negative, zero, float, non-numeric, and invalid currency keys', () {
      const dirtyJson = '''
{
  "base": "USD",
  "source": "test",
  "ratesMicrosPerUsd": {
    "USD": 1000000,
    "VND": 25812618974,
    "NEG": -500,
    "ZER": 0,
    "FLT": 123.45,
    "STR": "25000000000",
    "BAD_KEY": 1234567,
    "EUR": 911313
  }
}
''';
      final parsed = FxSyncService.parseFxPayload(dirtyJson);
      expect(parsed.ratesMicrosPerUsd.keys, containsAll(<String>['USD', 'VND', 'EUR']));
      expect(parsed.ratesMicrosPerUsd.containsKey('NEG'), isFalse);
      expect(parsed.ratesMicrosPerUsd.containsKey('ZER'), isFalse);
      expect(parsed.ratesMicrosPerUsd.containsKey('FLT'), isFalse);
      expect(parsed.ratesMicrosPerUsd.containsKey('STR'), isFalse);
      expect(parsed.ratesMicrosPerUsd.containsKey('BAD_KEY'), isFalse);
    });

    test('throws FormatException on malformed JSON or empty valid rates', () {
      expect(() => FxSyncService.parseFxPayload(''), throwsFormatException);
      expect(() => FxSyncService.parseFxPayload('not json'), throwsFormatException);
      expect(() => FxSyncService.parseFxPayload('[]'), throwsFormatException);
      expect(
        () => FxSyncService.parseFxPayload('{"ratesMicrosPerUsd":{"USD":1000000,"VND":-1}}'),
        throwsFormatException,
      );
    });
  });

  group('SpendController.syncLiveFx & Offline-First Resilience', () {
    test('persists live rates into store and updates fxLastSyncedAt', () async {
      final now = DateTime(2026, 11, 28, 14, 35);
      final store = InMemorySpendStore(
        initialSettings: AppSettingsModel.defaults.copyWith(
          onboardingCompleted: true,
          localeCode: 'vi',
        ),
      );
      final fakeFx = _FakeFxSyncService(
        payload: FxSyncService.parseFxPayload(liveSampleJson),
      );
      final controller = SpendController(
        store: store,
        clockNow: now,
        fxSyncService: fakeFx,
      );
      await controller.initialize();

      // Before sync: default seed rate is 25,450 VND/USD and never synced online.
      expect(controller.usdToVndWhole, 25450);
      expect(controller.fxLastSyncedAt, isNull);

      final result = await controller.syncLiveFx();
      expect(result.ok, isTrue);
      expect(result.pairCount, 8);
      expect(result.usdVndMicro, 25812618974);
      expect(fakeFx.callCount, 1);

      expect(controller.usdToVndWhole, 25813);
      expect(controller.usdToVndFormatted, '25.813₫');
      expect(controller.fxLastSyncedAt, now);
      expect(controller.fxSyncError, isNull);

      // Verify persisted directly inside store (survives reload)
      final reloadedRates = await store.loadFxRates();
      expect(reloadedRates.length, 8);
      expect(
        reloadedRates.firstWhere((r) => r.pair == 'USD_VND').rateMicro,
        25812618974,
      );
      final reloadedSettings = await store.loadSettings();
      expect(reloadedSettings.fxLastSyncedAtMs, now.millisecondsSinceEpoch);
    });

    test('preserves cached offline rates gracefully when network fails', () async {
      final store = InMemorySpendStore(
        initialSettings: AppSettingsModel.defaults.copyWith(
          onboardingCompleted: true,
          localeCode: 'vi',
        ),
      );
      final offlineFx = _FakeFxSyncService(
        error: const SocketException('Failed host lookup: api.ecosy.pro'),
      );
      final controller = SpendController(
        store: store,
        clockNow: DateTime(2026, 11, 28, 15, 0),
        fxSyncService: offlineFx,
      );
      await controller.initialize();

      final beforeCount = controller.fxRates.length;
      final beforeVnd = controller.usdToVndRateMicro;

      final result = await controller.syncLiveFx();
      expect(result.ok, isFalse);
      expect(controller.isSyncingFx, isFalse);
      expect(controller.fxSyncError, isNotNull);
      // Cached offline data remains 100% intact
      expect(controller.fxRates.length, beforeCount);
      expect(controller.usdToVndRateMicro, beforeVnd);
    });

    testWidgets('S7 Settings renders live FX rate and updates on Sync Live FX tap',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final store = InMemorySpendStore(
        initialSettings: AppSettingsModel.defaults.copyWith(
          onboardingCompleted: true,
          localeCode: 'vi',
          hapticsEnabled: false,
        ),
      );
      final fakeFx = _FakeFxSyncService(
        payload: FxSyncService.parseFxPayload(liveSampleJson),
      );
      final controller = SpendController(
        store: store,
        clockNow: DateTime(2026, 11, 28, 9, 45),
        fxSyncService: fakeFx,
      );
      await controller.initialize();
      controller.setActiveTab(3); // S7 Settings

      await tester.pumpWidget(EcosySpendApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Đồng bộ tỷ giá trực tuyến'), findsOneWidget);
      expect(find.text('1 USD ≈ 25.450₫'), findsOneWidget);

      await tester.tap(find.text('Đồng bộ tỷ giá trực tuyến'));
      await tester.pumpAndSettle();

      expect(fakeFx.callCount, 1);
      expect(find.text('1 USD ≈ 25.813₫'), findsOneWidget);
      expect(find.textContaining('Cập nhật lúc 09:45 28/11'), findsOneWidget);
    });
  });
}
