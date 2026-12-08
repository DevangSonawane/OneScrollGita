import 'dart:async';

import 'package:flutter/services.dart';

import '../../domain/mac_prefs.dart';

/// The native side of the Mac app (macos/Runner/Mac/MacBridge.swift,
/// PRD_v18 section 1): settings and the verse being read go to the Mac;
/// routes to open and audio buttons come back.
class MacChannel {
  MacChannel({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('com.onescrollgita.app/mac') {
    _channel.setMethodCallHandler((call) async {
      final arg = call.arguments;
      switch (call.method) {
        case 'open' when arg is String:
          _routes.add(arg);
        case 'audio' when arg is String:
          _audio.add(arg);
        case 'tab' when arg is int:
          _tabs.add(arg);
        case 'nowPlaying':
          _nowPlaying.add(null);
      }
    });
  }

  final MethodChannel _channel;
  final _routes = StreamController<String>.broadcast();
  final _audio = StreamController<String>.broadcast();
  final _tabs = StreamController<int>.broadcast();
  final _nowPlaying = StreamController<void>.broadcast();

  /// Tab branches chosen in the native sidebar.
  Stream<int> get tabs => _tabs.stream;

  /// The sidebar's player was clicked: open the player.
  Stream<void> get nowPlayingTaps => _nowPlaying.stream;

  /// The tabs for the native sidebar (`{branch, label, symbol}`) and the
  /// one shown.
  Future<void> setTabs(List<Map<String, Object>> items, int current) =>
      _call('tabs', {'items': items, 'current': current});

  /// Routes the menu bar, notch panel, shortcut or Handoff asked for.
  Stream<String> get routes => _routes.stream;

  /// `toggle`, `next` or `previous` from the menu bar or notch panel.
  Stream<String> get audioActions => _audio.stream;

  Future<void> _call(String method, [Object? args]) async {
    try {
      await _channel.invokeMethod<void>(method, args);
    } on MissingPluginException {
      // Not the Mac app.
    } on PlatformException {
      // The native side could not apply it; the app works without it.
    }
  }

  /// Flutter is listening: routes asked for before now are delivered.
  Future<void> ready() => _call('ready');

  Future<void> configure(MacPrefs prefs) =>
      _call('configure', prefs.toChannel());

  /// The verse being read, for Handoff (only the id travels).
  Future<void> reading(String? verseId) => _call('reading', verseId);

  /// Waits for the user to press a shortcut; null when cancelled (Esc).
  Future<MacHotKey?> recordHotKey() async {
    try {
      return MacHotKey.fromMap(
        await _channel.invokeMethod<Object>('recordHotKey'),
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
