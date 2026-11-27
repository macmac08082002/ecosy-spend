/// S7 — Settings, Data Sovereignty & Privacy Screen.
///
/// Features:
/// - Ecosy Pro status / upgrade card
/// - Instant Bilingual VI/EN switcher & Currency/Budget controls
/// - Theme Mode switcher: System | Warm Paper (Light) | Obsidian Ink (Dark)
/// - Haptics toggle, Evening Reminder (20:30), Quiet Hours (22:00–07:30)
/// - Data Sovereignty: Local JSON Backup, UTF-8 CSV Export, 2-step Wipe All Data
/// - UMP Ad Privacy Preferences + ecosy.pro/support, /privacy, /terms legal links
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/money.dart';
import '../data/spend_repository.dart';
import '../services/external_link_service.dart';
import '../services/monetization_service.dart';
import '../theme/ecosy_theme.dart';
import '../theme/ecosy_tokens.dart';
import '../widgets/ecosy_icons.dart';
import '../widgets/pressable_scale.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.onOpenPaywall,
    this.linkService = ExternalLinkService.instance,
  });

  final SpendController controller;
  final VoidCallback onOpenPaywall;
  final ExternalLinkService linkService;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final s = controller.strings;
    final isVi = s.isVi;
    final settings = controller.settings;
    final haptics = settings.hapticsEnabled;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          EcosySpacing.pageX,
          EcosySpacing.s3,
          EcosySpacing.pageX,
          96,
        ),
        children: <Widget>[
          Text(s.s7Title, style: EcosyTypography.screenTitle(c, isVi: isVi)),
          const SizedBox(height: EcosySpacing.s4),

          // Pro Banner Card
          PressableScale(
            haptic: EcosyHapticKind.light,
            hapticsEnabled: haptics,
            onTap: onOpenPaywall,
            child: Container(
              padding: const EdgeInsets.all(EcosySpacing.cardPad),
              decoration: BoxDecoration(
                color: const Color(0xFF14171D),
                borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
                border: Border.all(
                  color: const Color(0xFF2DD4BF).withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF112A28),
                      borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                    ),
                    child: const Icon(EcosyIcons.crown, size: 22, color: Color(0xFF2DD4BF)),
                  ),
                  const SizedBox(width: EcosySpacing.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          settings.isPro ? s.s6ActiveTitle : s.s6Badge,
                          style: EcosyTypography.sectionTitle(
                            EcosyColors.obsidianInkDark,
                            color: const Color(0xFFF4F5F7),
                            isVi: isVi,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          settings.isPro ? s.s6ActiveSub : s.s6Subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: EcosyTypography.caption(
                            EcosyColors.obsidianInkDark,
                            color: const Color(0xFF9AA3B2),
                            isVi: isVi,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(EcosyIcons.chevronRight, size: 18, color: Color(0xFF2DD4BF)),
                ],
              ),
            ),
          ),

          const SizedBox(height: EcosySpacing.s5),

          // Section 1: Finance & FX
          _sectionHeader(c, s.s7SectionFinance, isVi),
          _SettingsGroupCard(
            children: <Widget>[
              _SettingsNavRow(
                icon: EcosyIcons.wallet,
                title: s.s7Currency,
                trailingValue: settings.currencyCode,
                onTap: () => _pickCurrency(context),
                isVi: isVi,
              ),
              _SettingsNavRow(
                icon: EcosyIcons.sliders,
                title: s.s7MonthlyBudget,
                trailingValue: MoneyFormatter.format(
                  settings.monthlyBudgetMinor,
                  settings.currencyCode,
                ),
                onTap: () => _editMonthlyBudget(context),
                isVi: isVi,
              ),
              _SettingsNavRow(
                icon: EcosyIcons.globe,
                title: s.s7FxCache,
                trailingValue: s.s7FxReferenceRate(controller.usdToVndFormatted),
                onTap: () => _showFxDialog(context),
                isVi: isVi,
              ),
              _SettingsLiveFxSyncRow(
                title: s.s7SyncLiveFx,
                subtitle: controller.isSyncingFx
                    ? s.s7FxSyncing
                    : (controller.fxLastSyncedAt != null
                        ? '${s.s7FxReferenceRate(controller.usdToVndFormatted)} · ${s.s7FxLastSynced(_formatSyncTimestamp(controller.fxLastSyncedAt!))}'
                        : '${s.s7FxReferenceRate(controller.usdToVndFormatted)} · ${s.s7FxNeverSynced}'),
                errorText: controller.fxSyncError != null ? s.s7FxOfflineError : null,
                actionLabel: isVi ? 'Đồng bộ' : 'Sync',
                isSyncing: controller.isSyncingFx,
                isVi: isVi,
                hapticsEnabled: haptics,
                onSync: () => _syncLiveFx(context),
                isLast: true,
              ),
            ],
          ),

          const SizedBox(height: EcosySpacing.s5),

          // Section 2: Appearance & Craft
          _sectionHeader(c, s.s7SectionAppearance, isVi),
          _SettingsGroupCard(
            children: <Widget>[
              _SettingsNavRow(
                icon: c.isDark ? EcosyIcons.moon : EcosyIcons.sun,
                title: s.s7Theme,
                trailingValue: _themeLabel(settings.themeModeName, s),
                onTap: () => _pickTheme(context),
                isVi: isVi,
              ),
              _SettingsNavRow(
                icon: EcosyIcons.globe,
                title: s.s7Language,
                trailingValue: isVi ? 'Tiếng Việt' : 'English',
                onTap: () => controller.setLocaleCode(isVi ? 'en' : 'vi'),
                isVi: isVi,
              ),
              _SettingsToggleRow(
                icon: EcosyIcons.sliders,
                title: s.s7Haptics,
                value: settings.hapticsEnabled,
                onChanged: (v) =>
                    controller.updateSettings(settings.copyWith(hapticsEnabled: v)),
                isVi: isVi,
                isLast: true,
              ),
            ],
          ),

          const SizedBox(height: EcosySpacing.s5),

          // Section 3: Alerts & Quiet Hours
          _sectionHeader(c, s.s7SectionAlerts, isVi),
          _SettingsGroupCard(
            children: <Widget>[
              _SettingsToggleRow(
                icon: EcosyIcons.bellRing,
                title: s.s7EveningReminder,
                value: settings.eveningReminderEnabled,
                onChanged: (v) => controller.updateSettings(
                  settings.copyWith(eveningReminderEnabled: v),
                ),
                isVi: isVi,
              ),
              _SettingsToggleRow(
                icon: EcosyIcons.moon,
                title: s.s7QuietHours,
                value: settings.quietHoursEnabled,
                onChanged: (v) => controller.updateSettings(
                  settings.copyWith(quietHoursEnabled: v),
                ),
                isVi: isVi,
                isLast: true,
              ),
            ],
          ),

          const SizedBox(height: EcosySpacing.s5),

          // Section 4: Data Sovereignty
          _sectionHeader(c, s.s7SectionData, isVi),
          _SettingsGroupCard(
            children: <Widget>[
              _SettingsNavRow(
                icon: EcosyIcons.download,
                title: s.s7ExportBackup,
                trailingValue: 'JSON',
                onTap: () => _showDataDialog(
                  context,
                  title: s.s7ExportBackup,
                  content: controller.exportBackupJsonString(),
                ),
                isVi: isVi,
              ),
              _SettingsNavRow(
                icon: EcosyIcons.fileSpreadsheet,
                title: s.s7ExportCsv,
                trailingValue: 'UTF-8',
                onTap: () => _showDataDialog(
                  context,
                  title: s.s7ExportCsv,
                  content: controller.exportCsvString(),
                ),
                isVi: isVi,
              ),
              _SettingsNavRow(
                icon: EcosyIcons.trash,
                title: s.s7WipeData,
                trailingValue: '',
                destructive: true,
                onTap: () => _confirmWipe(context),
                isVi: isVi,
                isLast: true,
              ),
            ],
          ),

          const SizedBox(height: EcosySpacing.s5),

          // Section 5: Privacy & Legal
          _sectionHeader(c, s.s7SectionPrivacy, isVi),
          _SettingsGroupCard(
            children: <Widget>[
              _SettingsNavRow(
                icon: EcosyIcons.shieldCheck,
                title: s.s7UmpConsent,
                trailingValue: settings.umpConsentStatus,
                onTap: () => _showUmpDialog(context),
                isVi: isVi,
              ),
              _SettingsNavRow(
                icon: EcosyIcons.externalLink,
                title: s.s7Support,
                trailingValue: '',
                onTap: () => _openExternalOrFallback(context, s.s7Support, MonetizationService.supportUrl),
                isVi: isVi,
              ),
              _SettingsNavRow(
                icon: EcosyIcons.externalLink,
                title: s.s7PrivacyLink,
                trailingValue: '',
                onTap: () => _openExternalOrFallback(
                  context,
                  s.s7PrivacyLink,
                  MonetizationService.privacyUrl,
                ),
                isVi: isVi,
              ),
              _SettingsNavRow(
                icon: EcosyIcons.externalLink,
                title: s.s7TermsLink,
                trailingValue: '',
                onTap: () => _openExternalOrFallback(
                  context,
                  s.s7TermsLink,
                  MonetizationService.termsUrl,
                ),
                isVi: isVi,
                isLast: true,
              ),
            ],
          ),

          const SizedBox(height: EcosySpacing.s5),
          Center(
            child: Text(
              s.s7VersionFooter,
              style: EcosyTypography.microLabel(c, color: c.textTertiary, isVi: isVi),
            ),
          ),
        ],
      ),
    );
  }

  String _themeLabel(String mode, dynamic s) {
    if (mode == 'light') return s.s7ThemeLight as String;
    if (mode == 'dark') return s.s7ThemeDark as String;
    return s.s7ThemeSystem as String;
  }

  Widget _sectionHeader(EcosyColors c, String title, bool isVi) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: EcosySpacing.s2),
      child: Text(title, style: EcosyTypography.microLabel(c, isVi: isVi)),
    );
  }

  void _pickCurrency(BuildContext context) {
    final c = context.ecosy;
    final s = controller.strings;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(EcosyRadius.sheetTop)),
      ),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(EcosySpacing.pageX),
          children: <Widget>[
            Text(s.s7Currency, style: EcosyTypography.sectionTitle(c, isVi: s.isVi)),
            const SizedBox(height: EcosySpacing.s2),
            for (final cur in SupportedCurrencies.all)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${cur.code} (${cur.symbol})',
                  style: EcosyTypography.bodyMedium(c, tabular: true, isVi: s.isVi),
                ),
                trailing: controller.currencyCode == cur.code
                    ? Icon(EcosyIcons.check, color: c.accentPrimary)
                    : null,
                onTap: () async {
                  await controller.setCurrencyCode(cur.code);
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _pickTheme(BuildContext context) {
    final c = context.ecosy;
    final s = controller.strings;
    final options = <(String, String)>[
      ('system', s.s7ThemeSystem),
      ('light', s.s7ThemeLight),
      ('dark', s.s7ThemeDark),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(EcosyRadius.sheetTop)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(EcosySpacing.pageX),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(s.s7Theme, style: EcosyTypography.sectionTitle(c, isVi: s.isVi)),
              const SizedBox(height: EcosySpacing.s2),
              for (final opt in options)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(opt.$2, style: EcosyTypography.bodyMedium(c, isVi: s.isVi)),
                  trailing: controller.settings.themeModeName == opt.$1
                      ? Icon(EcosyIcons.check, color: c.accentPrimary)
                      : null,
                  onTap: () async {
                    await controller.setThemeModeName(opt.$1);
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _editMonthlyBudget(BuildContext context) {
    final c = context.ecosy;
    final s = controller.strings;
    final ctrl = TextEditingController(
      text: MoneyFormatter.format(
        controller.settings.monthlyBudgetMinor,
        controller.currencyCode,
        showSymbol: false,
      ),
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.bgSurface,
        title: Text(s.s7MonthlyBudget, style: EcosyTypography.sectionTitle(c, isVi: s.isVi)),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: EcosyTypography.titleMedium(c, tabular: true, isVi: s.isVi),
          decoration: InputDecoration(suffixText: controller.currencyCode),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(
            onPressed: () async {
              final minor = MoneyFormatter.parseMajorInput(ctrl.text, controller.currencyCode);
              if (minor != null && minor > 0) {
                await controller.updateSettings(
                  controller.settings.copyWith(monthlyBudgetMinor: minor),
                );
              }
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
  }

  Future<void> _syncLiveFx(BuildContext context) async {
    final s = controller.strings;
    final result = await controller.syncLiveFx();
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.ok
              ? s.s7FxSyncedToast(s.s7FxReferenceRate(controller.usdToVndFormatted))
              : s.s7FxOfflineError,
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _formatSyncTimestamp(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$hh:$mm $dd/$mo';
  }

  String _formatFxMicro(int rateMicro) {
    final whole = rateMicro ~/ 1000000;
    final rem = rateMicro % 1000000;
    if (whole >= 1000) {
      final roundedWhole = (rateMicro + 500000) ~/ 1000000;
      return MoneyFormatter.format(roundedWhole, 'VND', showSymbol: false);
    }
    final frac3 = ((rem + 500) ~/ 1000).clamp(0, 999);
    return '$whole.${frac3.toString().padLeft(3, '0')}';
  }

  void _showFxDialog(BuildContext context) {
    final c = context.ecosy;
    final s = controller.strings;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.bgSurface,
        title: Text(s.s7FxCache, style: EcosyTypography.sectionTitle(c, isVi: s.isVi)),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                controller.fxLastSyncedAt != null
                    ? '${s.s7FxReferenceRate(controller.usdToVndFormatted)} · ${s.s7FxLastSynced(_formatSyncTimestamp(controller.fxLastSyncedAt!))}'
                    : s.s7FxNeverSynced,
                style: EcosyTypography.caption(c, color: c.textTertiary, tabular: true, isVi: s.isVi),
              ),
              const SizedBox(height: EcosySpacing.s2),
              for (final fx in controller.fxRates)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        fx.pair.replaceAll('_', ' / '),
                        style: EcosyTypography.bodyMedium(c, tabular: true),
                      ),
                      Text(
                        _formatFxMicro(fx.rateMicro),
                        style: EcosyTypography.amountRow(c, color: c.accentPrimary),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _syncLiveFx(context);
            },
            child: Text(s.s7SyncLiveFx),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
        ],
      ),
    );
  }

  void _showUmpDialog(BuildContext context) {
    final c = context.ecosy;
    final s = controller.strings;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.bgSurface,
        title: Text(s.s7UmpConsent, style: EcosyTypography.sectionTitle(c, isVi: s.isVi)),
        content: Text(
          s.isVi
              ? 'Ecosy Spend tuân thủ Google UMP Consent (EEA/UK/US). Bạn có thể chọn quảng cáo không cá nhân hóa hoặc nâng cấp Ecosy Pro để gỡ bỏ 100% quảng cáo.'
              : 'Ecosy Spend complies with Google UMP Consent (EEA/UK/US). Choose non-personalized ads or upgrade to Ecosy Pro for zero ads.',
          style: EcosyTypography.bodyRegular(c, isVi: s.isVi),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () async {
              await controller.updateSettings(
                controller.settings.copyWith(umpConsentStatus: 'nonPersonalized'),
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: Text(s.isVi ? 'Không cá nhân hóa' : 'Non-personalized'),
          ),
          FilledButton(
            onPressed: () async {
              await controller.updateSettings(
                controller.settings.copyWith(umpConsentStatus: 'obtained'),
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: Text(s.confirm),
          ),
        ],
      ),
    );
  }

  void _showDataDialog(
    BuildContext context, {
    required String title,
    required String content,
  }) {
    final c = context.ecosy;
    final s = controller.strings;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.bgSurface,
        title: Text(title, style: EcosyTypography.sectionTitle(c, isVi: s.isVi)),
        content: SizedBox(
          width: double.maxFinite,
          height: 220,
          child: SingleChildScrollView(
            child: SelectableText(
              content,
              style: EcosyTypography.caption(c, color: c.textPrimary, tabular: true),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: content));
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: Text(s.isVi ? 'Sao chép' : 'Copy'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
        ],
      ),
    );
  }

  Future<void> _openExternalOrFallback(BuildContext context, String title, String url) async {
    final launched = await linkService.openExternalUrl(url);
    if (!launched && context.mounted) {
      _showUrlDialog(context, title, url);
    }
  }

  void _showUrlDialog(BuildContext context, String title, String url) {
    final c = context.ecosy;
    final s = controller.strings;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.bgSurface,
        title: Text(title, style: EcosyTypography.sectionTitle(c, isVi: s.isVi)),
        content: SelectableText(
          url,
          style: EcosyTypography.bodyMedium(c, color: c.accentPrimary),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: url));
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: Text(s.isVi ? 'Sao chép URL' : 'Copy URL'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
        ],
      ),
    );
  }

  void _confirmWipe(BuildContext context) {
    final c = context.ecosy;
    final s = controller.strings;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.bgSurface,
        title: Text(
          s.s7WipeData,
          style: EcosyTypography.sectionTitle(c, color: c.semanticDanger, isVi: s.isVi),
        ),
        content: Text(s.s7WipeConfirm, style: EcosyTypography.bodyRegular(c, isVi: s.isVi)),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: c.semanticDanger),
            onPressed: () async {
              await controller.wipeAllData();
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: Text(s.delete),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  const _SettingsGroupCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
        border: Border.all(color: c.borderHairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SettingsNavRow extends StatelessWidget {
  const _SettingsNavRow({
    required this.icon,
    required this.title,
    required this.trailingValue,
    required this.onTap,
    required this.isVi,
    this.destructive = false,
    this.isLast = false,
  });

  final IconData icon;
  final String title;
  final String trailingValue;
  final VoidCallback onTap;
  final bool isVi;
  final bool destructive;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final fg = destructive ? c.semanticDanger : c.textPrimary;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: isLast ? null : Border(bottom: BorderSide(color: c.borderHairline)),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 18, color: destructive ? c.semanticDanger : c.accentPrimary),
            const SizedBox(width: EcosySpacing.s3),
            Expanded(
              child: Text(
                title,
                style: EcosyTypography.bodyMedium(c, color: fg, isVi: isVi),
              ),
            ),
            if (trailingValue.isNotEmpty) ...[
              Text(
                trailingValue,
                style: EcosyTypography.caption(
                  c,
                  color: c.textTertiary,
                  tabular: true,
                  isVi: isVi,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Icon(EcosyIcons.chevronRight, size: 16, color: c.textTertiary),
          ],
        ),
      ),
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  const _SettingsToggleRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    required this.isVi,
    this.isLast = false,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool isVi;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    return Container(
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        border: isLast ? null : Border(bottom: BorderSide(color: c.borderHairline)),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: c.accentPrimary),
          const SizedBox(width: EcosySpacing.s3),
          Expanded(
            child: Text(title, style: EcosyTypography.bodyMedium(c, isVi: isVi)),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _SettingsLiveFxSyncRow extends StatelessWidget {
  const _SettingsLiveFxSyncRow({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.isSyncing,
    required this.isVi,
    required this.hapticsEnabled,
    required this.onSync,
    this.errorText,
    this.isLast = false,
  });

  final String title;
  final String subtitle;
  final String? errorText;
  final String actionLabel;
  final bool isSyncing;
  final bool isVi;
  final bool hapticsEnabled;
  final VoidCallback onSync;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    return InkWell(
      onTap: isSyncing ? null : onSync,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: isLast ? null : Border(bottom: BorderSide(color: c.borderHairline)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              width: 18,
              height: 18,
              child: isSyncing
                  ? CircularProgressIndicator(
                      strokeWidth: 2,
                      color: c.accentPrimary,
                    )
                  : Icon(EcosyIcons.refresh, size: 18, color: c.accentPrimary),
            ),
            const SizedBox(width: EcosySpacing.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title,
                    style: EcosyTypography.bodyMedium(c, isVi: isVi),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: EcosyTypography.caption(
                      c,
                      color: c.textTertiary,
                      tabular: true,
                      isVi: isVi,
                    ),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      errorText!,
                      style: EcosyTypography.caption(
                        c,
                        color: c.semanticWarning,
                        isVi: isVi,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: EcosySpacing.s2),
            PressableScale(
              haptic: EcosyHapticKind.light,
              hapticsEnabled: hapticsEnabled,
              onTap: isSyncing ? null : onSync,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: c.accentPrimary.withValues(alpha: isSyncing ? 0.10 : 0.14),
                  borderRadius: BorderRadius.circular(EcosyRadius.pill),
                  border: Border.all(
                    color: c.accentPrimary.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  actionLabel,
                  style: EcosyTypography.microLabel(
                    c,
                    color: c.accentPrimary,
                    isVi: isVi,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
