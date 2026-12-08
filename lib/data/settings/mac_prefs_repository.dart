import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/mac_prefs.dart';

/// Stores the Mac app's settings (PRD_v18) on the Mac.
class MacPrefsRepository {
  MacPrefsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const kMenuBar = 'mac.menuBar';
  static const kHideDock = 'mac.hideDock';
  static const kNotch = 'mac.notch';
  static const kHotKey = 'mac.hotKey';

  MacPrefs load() {
    MacHotKey? hotKey;
    final raw = _prefs.getString(kHotKey);
    if (raw != null) {
      try {
        hotKey = MacHotKey.fromMap(jsonDecode(raw));
      } catch (_) {
        hotKey = null;
      }
    }
    return MacPrefs(
      menuBar: _prefs.getBool(kMenuBar) ?? false,
      hideDock: _prefs.getBool(kHideDock) ?? false,
      notch: _prefs.getBool(kNotch) ?? false,
      hotKey: hotKey,
    );
  }

  Future<void> save(MacPrefs p) async {
    await _prefs.setBool(kMenuBar, p.menuBar);
    await _prefs.setBool(kHideDock, p.hideDock);
    await _prefs.setBool(kNotch, p.notch);
    final k = p.hotKey;
    if (k == null) {
      await _prefs.remove(kHotKey);
    } else {
      await _prefs.setString(kHotKey, jsonEncode(k.toMap()));
    }
  }
}
