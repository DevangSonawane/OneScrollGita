import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/platform/ios_version.dart';

/// What the reader should show. A [JumpRequest] is issued by
/// `go('/gita?verse=<id>')` and consumed by the reader.
class JumpRequest {
  const JumpRequest(this.verseId, this.serial);
  final String verseId;
  final int serial;
}

final readerJumpProvider = NotifierProvider<ReaderJumpNotifier, JumpRequest?>(
  ReaderJumpNotifier.new,
);

class ReaderJumpNotifier extends Notifier<JumpRequest?> {
  @override
  JumpRequest? build() => null;

  void request(String verseId) =>
      state = JumpRequest(verseId, (state?.serial ?? 0) + 1);
}

/// Whether the floating nav pill is shown (hidden while scrolling down).
final navBarVisibleProvider = NotifierProvider<NavBarVisibility, bool>(
  NavBarVisibility.new,
);

class NavBarVisibility extends Notifier<bool> {
  @override
  bool build() => true;

  void show() {
    if (!state) state = true;
  }

  void hide() {
    if (state) state = false;
  }
}

/// Re-tapping the active tab: (tab index, serial).
final tabReselectProvider =
    NotifierProvider<TabReselectNotifier, ({int tab, int serial})>(
      TabReselectNotifier.new,
    );

class TabReselectNotifier extends Notifier<({int tab, int serial})> {
  @override
  ({int tab, int serial}) build() => (tab: -1, serial: 0);

  void reselect(int tab) => state = (tab: tab, serial: state.serial + 1);
}

/// Whether the reader's "Word meanings" section is open. Session only, so it
/// stays open while swiping between verses.
final wordMeaningsOpenProvider = NotifierProvider<WordMeaningsOpen, bool>(
  WordMeaningsOpen.new,
);

class WordMeaningsOpen extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// In-session scroll offsets of purport pages, by verse id.
final purportOffsetsProvider = Provider<Map<String, double>>((_) => {});

enum GlassMode { full, frosted, solid }

/// First iOS version whose UIKit tab bar is Liquid Glass.
const nativeTabBarMinIos = 26;

/// Whether the bottom nav can be Apple's own UIKit tab bar (iOS 26 and
/// later, docs/PRD_v7.md section 4e). Elsewhere the Flutter pill is used.
final nativeTabBarSupportedProvider = Provider<bool>(
  (_) => (iosMajorVersion() ?? 0) >= nativeTabBarMinIos,
);

/// Forces a glass mode (tests, debugging). Null means automatic.
final glassModeOverrideProvider = Provider<GlassMode?>((_) => null);

/// Trips when frame time exceeds budget for 30 consecutive frames while
/// full glass is on; glass then uses the frosted fallback for the session.
final glassFrameGuardProvider = NotifierProvider<GlassFrameGuard, bool>(
  GlassFrameGuard.new,
);

class GlassFrameGuard extends Notifier<bool> {
  static const _budget = Duration(microseconds: 16667);
  static const _limit = 30;
  int _slow = 0;

  @override
  bool build() {
    // Debug builds are always slow; only guard profile and release.
    if (kReleaseMode || kProfileMode) {
      SchedulerBinding.instance.addTimingsCallback(_onTimings);
      ref.onDispose(
        () => SchedulerBinding.instance.removeTimingsCallback(_onTimings),
      );
    }
    return false;
  }

  void _onTimings(List<FrameTiming> timings) {
    if (state) return;
    for (final t in timings) {
      final slow = t.buildDuration > _budget || t.rasterDuration > _budget;
      _slow = slow ? _slow + 1 : 0;
      if (_slow >= _limit) {
        state = true;
        SchedulerBinding.instance.removeTimingsCallback(_onTimings);
        return;
      }
    }
  }
}

/// The purport shown beside the page in wide windows (the Mac app,
/// PRD_v18 section 3): the verse moves left and its purport opens on the
/// right. Null when closed. Phones push the purport page instead.
final sidePurportProvider = NotifierProvider<SidePurportNotifier, String?>(
  SidePurportNotifier.new,
);

class SidePurportNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void open(String verseId) => state = verseId;

  void close() => state = null;
}
