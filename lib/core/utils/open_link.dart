import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [uri] outside the app and never throws.
///
/// `launchUrl` throws a PlatformException (ACTIVITY_NOT_FOUND) when nothing on
/// the device can handle the link: an empty URL, or a `tel:` link on a tablet
/// or Chromebook with no dialer. Play's review counts such errors as app
/// instability, so every external link goes through here. [launch] is only
/// replaced in tests.
Future<bool> openLink(
  Uri uri, {
  Future<bool> Function(Uri uri) launch = launchUrl,
}) async {
  if (uri.toString().isEmpty) return false;
  try {
    return await launch(uri);
  } catch (e) {
    debugPrint('openLink failed for $uri: $e');
    return false;
  }
}
