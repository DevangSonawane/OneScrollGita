import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/core/config/app_links.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('privacy policy link is set for both stores', () {
    expect(AppLinks.privacyUrl, startsWith('https://'));
  });

  test('iOS paywall links to Apple standard EULA', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(AppLinks.termsUrl, AppLinks.appleStandardEulaUrl);
  });

  test('Android shows no terms link yet', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(AppLinks.termsUrl, isEmpty);
  });

  test('both platforms share the web link (PRD_v16)', () {
    for (final p in [TargetPlatform.android, TargetPlatform.iOS]) {
      debugDefaultTargetPlatformOverride = p;
      expect(
        AppLinks.verseUrl('bg-02-047'),
        'https://onescrollgita.asynk.in/v/2.47',
      );
      expect(
        AppLinks.verseUrl('bg-01-016-018'),
        'https://onescrollgita.asynk.in/v/1.16-18',
      );
    }
    expect(AppLinks.verseUrl('nonsense'), AppLinks.webBase);
  });

  test('the Play referrer still carries the verse', () {
    expect(AppLinks.verseFromReferrer('verse=bg-02-047'), 'bg-02-047');
    expect(AppLinks.verseFromReferrer(''), isNull);
  });

  test('streak shares carry the site link', () {
    expect(AppLinks.shareLink, AppLinks.webBase);
  });
}
