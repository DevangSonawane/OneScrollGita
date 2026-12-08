import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// iPhone search (PRD_v14 section 6). The native side
/// (ios/Runner/AppDelegate.swift, `SpotlightPlugin`) indexes verses with
/// Core Spotlight on the phone and reports which verse was tapped. Only the
/// iOS app answers; elsewhere this does nothing.
class SpotlightChannel {
  SpotlightChannel({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel('com.onescrollgita.app/spotlight') {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'open' && call.arguments is String) {
        _opens.add(call.arguments as String);
      }
    });
  }

  final MethodChannel _channel;
  final _opens = StreamController<String>.broadcast();

  /// Verse ids tapped in Spotlight while the app runs.
  Stream<String> get opens => _opens.stream;

  bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  /// The index's stamp (what it was built from), or null.
  Future<String?> stamp() async {
    if (!_ios) return null;
    try {
      return await _channel.invokeMethod<String>('stamp');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Replaces the whole index with [items] (`{id, title, text, keywords}`).
  Future<void> replace(String stamp, List<Map<String, Object>> items) async {
    if (!_ios) return;
    try {
      await _channel.invokeMethod<void>('replace', {
        'stamp': stamp,
        'items': items,
      });
    } on MissingPluginException {
      // Older app build without the bridge.
    } on PlatformException {
      // Spotlight unavailable: nothing to do.
    }
  }

  /// The verse being read, offered to the user's Mac through Handoff
  /// (PRD_v18 section 7). Only the id leaves the app.
  Future<void> reading(String? verseId) async {
    if (!_ios) return;
    try {
      await _channel.invokeMethod<void>('reading', verseId);
    } on MissingPluginException {
      // Older app build without the bridge.
    } on PlatformException {
      // Handoff unavailable: nothing to do.
    }
  }

  /// The verse whose Spotlight result launched the app, if any (read once).
  Future<String?> takeInitialVerse() async {
    if (!_ios) return null;
    try {
      return await _channel.invokeMethod<String>('takeInitialVerse');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
