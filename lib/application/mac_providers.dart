import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/router.dart';
import '../core/utils/apple_platform.dart';
import '../data/platform/mac_channel.dart';
import '../data/settings/mac_prefs_repository.dart';
import '../domain/mac_prefs.dart';
import '../domain/quick_action.dart';
import 'audio_providers.dart';
import 'core_providers.dart';

final macPrefsRepositoryProvider = Provider<MacPrefsRepository>(
  (_) => throw UnimplementedError('macPrefsRepositoryProvider'),
);

final macChannelProvider = Provider<MacChannel>((_) => MacChannel());

/// Settings → Mac (PRD_v18 section 2): all off until the user turns them
/// on. Every change goes straight to the native side.
final macPrefsProvider = NotifierProvider<MacPrefsNotifier, MacPrefs>(
  MacPrefsNotifier.new,
);

class MacPrefsNotifier extends Notifier<MacPrefs> {
  @override
  MacPrefs build() => ref.read(macPrefsRepositoryProvider).load();

  Future<void> _set(MacPrefs p) async {
    state = p;
    await ref.read(macPrefsRepositoryProvider).save(p);
    await ref.read(macChannelProvider).configure(p);
  }

  Future<void> setMenuBar(bool v) => _set(state.copyWith(menuBar: v));
  Future<void> setHideDock(bool v) => _set(state.copyWith(hideDock: v));
  Future<void> setNotch(bool v) => _set(state.copyWith(notch: v));

  /// Waits for the user to press a shortcut; Esc keeps the old one.
  Future<void> recordHotKey() async {
    final k = await ref.read(macChannelProvider).recordHotKey();
    if (k != null) await _set(state.copyWith(hotKey: k));
  }

  Future<void> clearHotKey() => _set(state.copyWith(clearHotKey: true));
}

/// Connects the Mac's menu bar, notch panel, shortcut and Handoff to the
/// app (PRD_v18). Mac only. The widget data they show is written by
/// `widgetSyncProvider`, the same as for the iPhone widgets.
final macSyncProvider = Provider<void>((ref) {
  if (!isMacOS) return;
  final channel = ref.watch(macChannelProvider);

  final routes = channel.routes.listen((route) {
    // During first launch the welcome flow owns the screen.
    if (!ref.read(settingsProvider).firstLaunchDone) return;
    if (!macRouteAllowed(route)) return;
    ref.read(routerProvider).go(route);
  });

  final audio = channel.audioActions.listen((action) {
    final s = ref.read(audioControllerProvider);
    final controller = ref.read(audioControllerProvider.notifier);
    // Only audio the app has already loaded, so access was checked in the
    // app; otherwise Start Listening decides (paywall without Shravan).
    if (s.kind != AudioKind.chapter || !s.active) {
      if (!ref.read(settingsProvider).firstLaunchDone) return;
      ref
          .read(routerProvider)
          .go('/quick?type=${QuickAction.startListening.type}');
      return;
    }
    switch (action) {
      case 'toggle':
        controller.toggle();
      case 'next':
        controller.nextVerse();
      case 'previous':
        controller.previousVerse();
    }
  });
  ref.onDispose(() {
    routes.cancel();
    audio.cancel();
  });

  // Handoff: the verse being read (only its id leaves the app, to the
  // user's own devices through Apple's Handoff).
  ref.listen(
    settingsProvider.select((s) => s.lastVerseId),
    (_, id) => channel.reading(id),
    fireImmediately: true,
  );

  unawaited(channel.configure(ref.read(macPrefsProvider)));
  unawaited(channel.ready());
});
