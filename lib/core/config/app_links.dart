import 'package:flutter/foundation.dart';

import '../../domain/verse_navigation.dart';

/// Shareable verse links (PRD_v16): `https://onescrollgita.asynk.in/v/2.47`.
///
/// With the app installed, iOS universal links and Android verified app
/// links open it straight on the verse (`/v/...` route). Otherwise the web
/// page (`web_link/v/index.html`) offers the app and the stores; Play passes
/// the verse on as the install `referrer`, so a new reader lands on it on
/// first launch (see `handleInstallReferrer`).
abstract final class AppLinks {
  /// The website that serves the verse page and the link verification files.
  static const webHost = 'onescrollgita.asynk.in';
  static const webBase = 'https://$webHost';

  /// The Android application id (also the Play Store id).
  static const packageName = 'com.onescrollgita.app';

  /// Custom scheme that opens the installed app at a verse:
  /// `gitaapp://open/verse?id=bg-02-047`.
  static const scheme = 'gitaapp';

  static const playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageName';

  /// The app's Apple ID in App Store Connect (App Information → Apple ID).
  static const appStoreId = '6834103489';

  static const appStoreUrl = 'https://apps.apple.com/app/id$appStoreId';

  /// The link shared with a verse, the same on both platforms. An id that
  /// is not a verse id gets the site's home.
  static String verseUrl(String verseId) {
    final label = linkLabelOfId(verseId);
    return label == null ? webBase : '$webBase/v/$label';
  }

  /// The verse id inside an install referrer string, if any.
  static String? verseFromReferrer(String? referrer) {
    if (referrer == null || referrer.isEmpty) return null;
    final params = Uri.splitQueryString(referrer);
    return params['verse'];
  }

  /// Link appended to the streak and completion share captions.
  static const shareLink = webBase;

  /// Apple's standard licence agreement (owner decision, 2026-11-13).
  static const appleStandardEulaUrl =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';

  /// Terms of use (EULA) and privacy policy, shown on the Sadhak paywall.
  /// The App Store requires both for subscriptions. iOS uses Apple's
  /// standard EULA; Android has no terms page yet, so the link is hidden there.
  static String get termsUrl =>
      defaultTargetPlatform == TargetPlatform.iOS ? appleStandardEulaUrl : '';

  static const privacyUrl = 'https://onescrollgita.asynk.in/privacy';
}
