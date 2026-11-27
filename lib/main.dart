/// Ecosy Spend (`pro.ecosy.spend`) — Production Entrypoint.
///
/// Offline-first SQLite personal finance app built 100% in Flutter
/// following Ecosy Studio Design System v1.0 (Warm Paper & Obsidian Ink).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'data/spend_repository.dart';
import 'screens/app_shell.dart';
import 'theme/ecosy_theme.dart';
import 'theme/ecosy_tokens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Google Mobile Ads SDK safely on mobile platforms only.
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    try {
      unawaited(MobileAds.instance.initialize().catchError((Object _) {
        return InitializationStatus(const <String, AdapterStatus>{});
      }));
    } catch (_) {
      // Never block offline-first startup if ad SDK cannot initialize.
    }
  }

  // Graceful root crash-recovery fallback (never show raw red screen in production).
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: EcosyColors.warmPaperLight.bgCanvas,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Ecosy Spend encountered a display error. Please restart the view.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: EcosyColors.warmPaperLight.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  };

  final controller = SpendController(store: SqliteSpendStore())..initialize();
  runApp(EcosySpendApp(controller: controller));
}

class EcosySpendApp extends StatelessWidget {
  const EcosySpendApp({super.key, required this.controller});

  final SpendController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isVi = controller.settings.localeCode == 'vi';
        final mode = controller.themeMode;
        final isDark = mode == ThemeMode.dark;

        SystemChrome.setSystemUIOverlayStyle(
          isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        );

        return MaterialApp(
          title: 'Ecosy Spend',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: EcosyTheme.build(EcosyColors.warmPaperLight, isVi: isVi),
          darkTheme: EcosyTheme.build(EcosyColors.obsidianInkDark, isVi: isVi),
          home: AppShell(controller: controller),
        );
      },
    );
  }
}
