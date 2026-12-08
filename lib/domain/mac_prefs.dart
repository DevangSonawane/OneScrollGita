/// The Mac app's own settings (PRD_v18 section 2, owner 2026-12-08): the
/// menu bar icon, notch panel and global shortcut are all off until the
/// user turns them on in Settings → Mac.
class MacPrefs {
  const MacPrefs({
    this.menuBar = false,
    this.hideDock = false,
    this.notch = false,
    this.hotKey,
  });

  final bool menuBar;

  /// Only applies while [menuBar] is on, so the app can always be reached.
  final bool hideDock;
  final bool notch;
  final MacHotKey? hotKey;

  bool get dockHidden => menuBar && hideDock;

  MacPrefs copyWith({
    bool? menuBar,
    bool? hideDock,
    bool? notch,
    MacHotKey? hotKey,
    bool clearHotKey = false,
  }) => MacPrefs(
    menuBar: menuBar ?? this.menuBar,
    hideDock: hideDock ?? this.hideDock,
    notch: notch ?? this.notch,
    hotKey: clearHotKey ? null : (hotKey ?? this.hotKey),
  );

  Map<String, Object?> toChannel() => {
    'menuBar': menuBar,
    'hideDock': hideDock,
    'notch': notch,
    'hotKey': hotKey?.toMap(),
  };
}

/// A recorded shortcut: the Mac key code and Carbon modifier flags, plus
/// the label shown in Settings (for example "⌥⌘G").
class MacHotKey {
  const MacHotKey({
    required this.keyCode,
    required this.modifiers,
    required this.label,
  });

  final int keyCode;
  final int modifiers;
  final String label;

  Map<String, Object> toMap() => {
    'keyCode': keyCode,
    'modifiers': modifiers,
    'label': label,
  };

  static MacHotKey? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final k = raw['keyCode'];
    final m = raw['modifiers'];
    final l = raw['label'];
    if (k is! int || m is! int || l is! String || m == 0) return null;
    return MacHotKey(keyCode: k, modifiers: m, label: l);
  }
}

final _verseRoute = RegExp(r'^/gita\?verse=bg-\d{2}-\d{3}(-\d{3})?$');
final _quickRoute = RegExp(
  r'^/quick\?type=com\.onescrollgita\.app\.quick\.[a-z-]+$',
);

/// Routes the Mac's native pieces (menu bar, notch panel, shortcut,
/// Handoff) may open. Anything else is ignored, so the native side can
/// never reach a screen the app would not open itself. Start Listening goes
/// through `/quick`, so access is decided by `quickActionRoute`.
bool macRouteAllowed(String route) {
  if (route == '/home' || route == '/search') return true;
  if (route.startsWith('/search?q=')) return true;
  return _verseRoute.hasMatch(route) || _quickRoute.hasMatch(route);
}
