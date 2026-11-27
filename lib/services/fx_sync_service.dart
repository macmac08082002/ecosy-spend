/// Live FX synchronization client for Ecosy Spend (`pro.ecosy.spend`).
///
/// Uses pure `dart:io` `HttpClient` (zero third-party HTTP dependencies) to fetch
/// Cloudflare Edge-cached integer-micro FX rates from `https://api.ecosy.pro/v1/spend/fx`.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../data/models.dart';

class FxSyncPayload {
  const FxSyncPayload({
    required this.baseCurrency,
    required this.source,
    required this.updatedAt,
    required this.cached,
    required this.degraded,
    required this.ratesMicrosPerUsd,
  });

  final String baseCurrency;
  final String source;
  final DateTime updatedAt;
  final bool cached;
  final bool degraded;
  final Map<String, int> ratesMicrosPerUsd;

  /// Converts USD-based integer micros into `fx_rates_cache` rows (`USD_<CODE>`).
  List<FxRateModel> toFxRateModels(DateTime syncedAt) {
    final models = <FxRateModel>[];
    for (final entry in ratesMicrosPerUsd.entries) {
      if (entry.key == 'USD') continue;
      if (entry.value <= 0) continue;
      models.add(
        FxRateModel(
          pair: 'USD_${entry.key}',
          rateMicro: entry.value,
          updatedAt: syncedAt,
        ),
      );
    }
    models.sort((a, b) => a.pair.compareTo(b.pair));
    return models;
  }
}

class FxSyncResult {
  const FxSyncResult.success({
    required this.pairCount,
    required this.syncedAt,
    required this.source,
    required this.degraded,
    this.usdVndMicro,
  })  : ok = true,
        errorMessage = null;

  const FxSyncResult.failure(this.errorMessage)
      : ok = false,
        pairCount = 0,
        syncedAt = null,
        source = null,
        degraded = false,
        usdVndMicro = null;

  final bool ok;
  final int pairCount;
  final DateTime? syncedAt;
  final String? source;
  final bool degraded;
  final int? usdVndMicro;
  final String? errorMessage;
}

class FxSyncService {
  const FxSyncService({
    this.endpointUrl = defaultEndpointUrl,
    this.timeout = const Duration(seconds: 6),
    this.userAgent = defaultUserAgent,
  });

  static const String defaultEndpointUrl = 'https://api.ecosy.pro/v1/spend/fx';
  static const String defaultUserAgent = 'EcosySpend/1.0';
  static final RegExp _currencyCodePattern = RegExp(r'^[A-Z]{3}$');

  final String endpointUrl;
  final Duration timeout;
  final String userAgent;

  /// Pure deterministic parser — 100% unit-testable without network access.
  ///
  /// Strictly keeps only valid 3-letter ISO currency codes with strictly positive
  /// integer micro values (`int > 0`). Drops negative, zero, non-integer, or malformed entries.
  static FxSyncPayload parseFxPayload(
    String jsonBody, {
    DateTime? fallbackNow,
  }) {
    final trimmed = jsonBody.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Empty FX response body');
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (e) {
      throw FormatException('Invalid JSON in FX payload: $e');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('FX payload root must be a JSON object');
    }

    final rawRates = decoded['ratesMicrosPerUsd'];
    if (rawRates is! Map<String, dynamic>) {
      throw const FormatException('Missing ratesMicrosPerUsd object');
    }

    final cleaned = <String, int>{};
    for (final entry in rawRates.entries) {
      final code = entry.key.trim().toUpperCase();
      if (!_currencyCodePattern.hasMatch(code)) continue;
      final val = entry.value;
      if (val is int && val > 0) {
        cleaned[code] = val;
      }
    }

    final nonUsdCount = cleaned.keys.where((k) => k != 'USD').length;
    if (nonUsdCount == 0) {
      throw const FormatException('No valid positive integer FX rates found');
    }

    final baseRaw = decoded['base'];
    final baseCurrency =
        (baseRaw is String && baseRaw.trim().isNotEmpty) ? baseRaw.trim().toUpperCase() : 'USD';
    final sourceRaw = decoded['source'];
    final source = (sourceRaw is String && sourceRaw.trim().isNotEmpty)
        ? sourceRaw.trim()
        : 'api.ecosy.pro';
    final updatedRaw = decoded['updatedAt'];
    final parsedUpdated = updatedRaw is String ? DateTime.tryParse(updatedRaw) : null;
    final updatedAt = (parsedUpdated ?? fallbackNow ?? DateTime.now()).toLocal();
    final cached = decoded['cached'] == true;
    final degraded = decoded['degraded'] == true;

    return FxSyncPayload(
      baseCurrency: baseCurrency,
      source: source,
      updatedAt: updatedAt,
      cached: cached,
      degraded: degraded,
      ratesMicrosPerUsd: Map<String, int>.unmodifiable(cleaned),
    );
  }

  /// Fetches live FX rates from `https://api.ecosy.pro/v1/spend/fx` using `dart:io` `HttpClient`.
  Future<FxSyncPayload> fetchLiveRates() async {
    final uri = Uri.parse(endpointUrl);
    final client = HttpClient();
    client.connectionTimeout = timeout;
    client.userAgent = userAgent;

    try {
      final request = await client.getUrl(uri).timeout(timeout);
      request.headers.set(HttpHeaders.userAgentHeader, userAgent);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');

      final response = await request.close().timeout(timeout);
      final body = await response.transform(utf8.decoder).join().timeout(timeout);

      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'FX endpoint returned HTTP ${response.statusCode}',
          uri: uri,
        );
      }

      return parseFxPayload(body);
    } finally {
      client.close(force: true);
    }
  }
}
