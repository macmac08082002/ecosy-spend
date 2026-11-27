/// Safe External URL Launcher (`url_launcher`) with graceful fallback support.
///
/// Opens legal/support pages (`ecosy.pro/terms`, `/privacy`, `/support`) in the
/// system browser via [LaunchMode.externalApplication] and returns `false`
/// (instead of throwing) if the platform cannot launch external intents so the
/// UI can fall back to the Copy URL dialog cleanly.
library;

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

typedef ExternalUrlLauncherFn = Future<bool> Function(Uri uri, LaunchMode mode);

class ExternalLinkService {
  const ExternalLinkService({this.launcher});

  static const ExternalLinkService instance = ExternalLinkService();

  final ExternalUrlLauncherFn? launcher;

  Future<bool> openExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return false;
    }

    try {
      final customLauncher = launcher;
      if (customLauncher != null) {
        return await customLauncher(uri, LaunchMode.externalApplication);
      }
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on UnsupportedError {
      return false;
    } catch (_) {
      return false;
    }
  }
}
