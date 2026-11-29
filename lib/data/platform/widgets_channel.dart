import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The app side of the iOS widgets and controls beyond home_widget
/// (ios/Runner/AppDelegate.swift, `WidgetsBridge`, PRD_v14):
/// - the Listen widget's play/pause runs its App Intent in the app, which
///   asks Flutter here; the answer says whether it was handled.
/// - Control Center controls that show a value (the streak) are told to
///   refresh.
class WidgetsChannel {
  WidgetsChannel({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel('com.onescrollgita.app/widgets');

  final MethodChannel _channel;

  void onToggle(Future<bool> Function() handler) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'toggle') return handler();
      throw MissingPluginException();
    });
  }

  /// Asks iOS to refresh the Control Center control [kind].
  Future<void> reloadControl(String kind) async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      await _channel.invokeMethod<void>('reloadControl', kind);
    } on MissingPluginException {
      // Not on iOS 18, or an app build without the bridge.
    } on PlatformException {
      // Nothing to refresh.
    }
  }
}
