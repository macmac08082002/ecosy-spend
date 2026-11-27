/// Data Sovereignty Export Service:
/// - UTF-8 BOM CSV with strict CSV Formula Injection defense (`=`, `+`, `-`, `@`, `\t`, `\r`).
/// - Versioned JSON full local backup & validation.
library;

import 'dart:convert';

import '../core/bills.dart';
import '../core/money.dart';
import '../data/models.dart';

class ExportService {
  ExportService._();

  static const String utf8Bom = '\uFEFF';
  static const int backupSchemaVersion = 1;

  /// Sanitizes a CSV cell against Excel/Sheets formula injection and RFC-4180 quotes it.
  static String sanitizeCsvCell(String raw) {
    var safe = raw.replaceAll('\r\n', ' ').replaceAll('\n', ' ').replaceAll('\r', ' ');
    if (safe.isNotEmpty) {
      final first = safe[0];
      if (first == '=' || first == '+' || first == '-' || first == '@' || first == '\t') {
        safe = "'$safe";
      }
    }
    final needsQuotes = safe.contains(',') || safe.contains('"') || safe.contains("'");
    if (needsQuotes) {
      final escaped = safe.replaceAll('"', '""');
      return '"$escaped"';
    }
    return safe;
  }

  static String generateTransactionsCsv({
    required List<TransactionModel> transactions,
    required Map<String, CategoryModel> categoriesById,
    required Map<String, WalletModel> walletsById,
    String localeCode = 'vi',
  }) {
    final buf = StringBuffer(utf8Bom);
    buf.writeln('Date,Type,Category,Wallet,Amount,Currency,MinorUnits,Note');

    for (final tx in transactions) {
      final cat = categoriesById[tx.categoryId];
      final wallet = walletsById[tx.walletId];
      final dateStr =
          '${tx.occurredAt.year.toString().padLeft(4, '0')}-'
          '${tx.occurredAt.month.toString().padLeft(2, '0')}-'
          '${tx.occurredAt.day.toString().padLeft(2, '0')} '
          '${tx.occurredAt.hour.toString().padLeft(2, '0')}:'
          '${tx.occurredAt.minute.toString().padLeft(2, '0')}';

      final formattedAmount = MoneyFormatter.format(
        tx.amountMinor,
        tx.currencyCode,
        showSymbol: false,
      );

      final cells = <String>[
        sanitizeCsvCell(dateStr),
        sanitizeCsvCell(tx.type.dbValue),
        sanitizeCsvCell(cat?.label(localeCode) ?? tx.categoryId),
        sanitizeCsvCell(wallet?.name ?? tx.walletId),
        sanitizeCsvCell(formattedAmount),
        sanitizeCsvCell(tx.currencyCode),
        tx.amountMinor.toString(),
        sanitizeCsvCell(tx.note),
      ];
      buf.writeln(cells.join(','));
    }

    return buf.toString();
  }

  static String generateBackupJson({
    required AppSettingsModel settings,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required List<TransactionModel> transactions,
    required List<RecurringBillModel> bills,
  }) {
    final payload = <String, Object?>{
      'schema_version': backupSchemaVersion,
      'app_id': 'pro.ecosy.spend',
      'exported_at_utc': DateTime.now().toUtc().toIso8601String(),
      'settings': <String, Object?>{
        'locale_code': settings.localeCode,
        'currency_code': settings.currencyCode,
        'monthly_budget_minor': settings.monthlyBudgetMinor,
        'theme_mode': settings.themeModeName,
      },
      'wallets': wallets.map((w) => w.toMap()).toList(),
      'categories': categories.map((c) => c.toMap()).toList(),
      'transactions': transactions.map((t) => t.toMap()).toList(),
      'recurring_bills': bills.map((b) => b.toMap()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }
}
