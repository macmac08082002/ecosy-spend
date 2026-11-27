/// Main App Shell with SafeArea-compliant Bottom Navigation Bar & Accent FAB `+`.
library;

import 'package:flutter/material.dart';

import '../data/spend_repository.dart';
import '../theme/ecosy_theme.dart';
import '../theme/ecosy_tokens.dart';
import '../widgets/ecosy_icons.dart';
import '../widgets/pressable_scale.dart';
import 'bills_radar_screen.dart';
import 'home_ledger_screen.dart';
import 'insights_screen.dart';
import 'onboarding_screen.dart';
import 'paywall_screen.dart';
import 'quick_log_sheet.dart';
import 'settings_screen.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.controller});

  final SpendController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.isLoading &&
            controller.errorMessage == null &&
            !controller.settings.onboardingCompleted) {
          return OnboardingScreen(controller: controller);
        }

        final c = context.ecosy;
        final s = controller.strings;
        final haptics = controller.settings.hapticsEnabled;
        final tabIndex = controller.activeTabIndex;

        void openQuickLog() => QuickLogSheet.show(context, controller);
        void openPaywall() => PaywallScreen.show(context, controller);

        // Hide the bottom-right FAB while S2 is in Empty State so it never
        // competes with or overlaps the central "+ Log first transaction" CTA.
        final showHomeFab = tabIndex == 0 &&
            !controller.isLoading &&
            controller.errorMessage == null &&
            controller.monthTransactions.isNotEmpty;

        return Scaffold(
          backgroundColor: c.bgCanvas,
          body: IndexedStack(
            index: tabIndex,
            children: <Widget>[
              HomeLedgerScreen(
                controller: controller,
                onOpenQuickLog: openQuickLog,
                onOpenPaywall: openPaywall,
              ),
              BillsRadarScreen(
                controller: controller,
                onOpenPaywall: openPaywall,
              ),
              InsightsScreen(
                controller: controller,
                onOpenQuickLog: openQuickLog,
                onOpenPaywall: openPaywall,
              ),
              SettingsScreen(
                controller: controller,
                onOpenPaywall: openPaywall,
              ),
            ],
          ),
          floatingActionButton: showHomeFab
              ? PressableScale(
                  haptic: EcosyHapticKind.medium,
                  hapticsEnabled: haptics,
                  semanticLabel: s.s3SaveTx,
                  onTap: openQuickLog,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: c.accentPrimary,
                      shape: BoxShape.circle,
                      boxShadow: c.fabAccentShadow,
                    ),
                    child: Icon(
                      EcosyIcons.plus,
                      size: 24,
                      color: c.accentOnPrimary,
                    ),
                  ),
                )
              : null,
          bottomNavigationBar: _SafeAreaBottomBar(
            activeIndex: tabIndex,
            hapticsEnabled: haptics,
            isVi: s.isVi,
            labels: <String>[s.navLedger, s.navBills, s.navInsights, s.navSettings],
            onSelect: controller.setActiveTab,
          ),
        );
      },
    );
  }
}

class _SafeAreaBottomBar extends StatelessWidget {
  const _SafeAreaBottomBar({
    required this.activeIndex,
    required this.hapticsEnabled,
    required this.isVi,
    required this.labels,
    required this.onSelect,
  });

  final int activeIndex;
  final bool hapticsEnabled;
  final bool isVi;
  final List<String> labels;
  final ValueChanged<int> onSelect;

  static const List<IconData> _icons = <IconData>[
    EcosyIcons.ledger,
    EcosyIcons.bills,
    EcosyIcons.insights,
    EcosyIcons.settings,
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.only(
        top: 6,
        bottom: bottomInset > 8 ? bottomInset : 8,
      ),
      decoration: BoxDecoration(
        color: c.bgSurface,
        border: Border(top: BorderSide(color: c.borderHairline, width: 1)),
      ),
      child: Row(
        children: List<Widget>.generate(4, (i) {
          final active = i == activeIndex;
          final fg = active ? c.accentPrimary : c.textTertiary;
          return Expanded(
            child: PressableScale(
              haptic: EcosyHapticKind.selection,
              hapticsEnabled: hapticsEnabled,
              minTouchSize: EcosySpacing.minTouchAndroid,
              onTap: () => onSelect(i),
              child: SizedBox(
                height: 52,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(_icons[i], size: 22, color: fg),
                    const SizedBox(height: 4),
                    Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: EcosyTypography.microLabel(
                        c,
                        color: fg,
                        isVi: isVi,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
