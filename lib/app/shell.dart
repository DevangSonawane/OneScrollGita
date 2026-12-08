import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

import '../application/audio_providers.dart';
import '../application/ui_providers.dart';
import '../core/config/audio_config.dart';
import '../core/design/glass_nav_bar.dart';
import '../core/design/motion.dart';
import '../core/design/native_glass.dart';
import '../core/design/native_tab_bar.dart';
import '../core/design/tokens.dart';
import '../features/common/common_widgets.dart' show SplitScope;
import '../features/listen/listen_widgets.dart';
import '../features/purport/purport_screen.dart';

import '../application/mac_providers.dart';
import 'desktop_layout.dart';

/// Branch indexes in the router (never reordered: other code stores them).
abstract final class TabBranch {
  static const home = 0;
  static const gita = 1;
  static const profile = 2;
  static const listen = 3;
}

/// One tab as shown, in the order the owner chose (2026-11-22):
/// Home, Gita, Listen, Profile.
class _Tab {
  const _Tab({
    required this.branch,
    required this.label,
    required this.icon,
    required this.symbol,
    this.selectedSymbol,
  });

  final int branch;
  final String label;
  final IconData icon;
  final String symbol;
  final String? selectedSymbol;
}

List<_Tab> _tabs({required bool listen, required bool playing}) => [
  const _Tab(
    branch: TabBranch.home,
    label: 'Home',
    icon: LucideIcons.house,
    symbol: 'house',
    selectedSymbol: 'house.fill',
  ),
  const _Tab(
    branch: TabBranch.gita,
    label: 'Gita',
    icon: LucideIcons.book,
    symbol: 'book',
    selectedSymbol: 'book.fill',
  ),
  if (listen)
    _Tab(
      branch: TabBranch.listen,
      label: 'Listen',
      icon: playing ? LucideIcons.audio_lines : LucideIcons.headphones,
      symbol: playing ? 'waveform' : 'headphones',
    ),
  const _Tab(
    branch: TabBranch.profile,
    label: 'Profile',
    icon: LucideIcons.user,
    symbol: 'person.crop.circle',
    selectedSymbol: 'person.crop.circle.fill',
  ),
];

/// Tabs that keep their own state. On iOS 26+ the bar is Apple's own tab
/// bar with the mini player docked in it; elsewhere the floating Flutter
/// glass pill with the mini player above it (docs/PRD_v7.md section 4e).
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  void _onSelect(WidgetRef ref, int branch) {
    ref.read(navBarVisibleProvider.notifier).show();
    ref.read(sidePurportProvider.notifier).close();
    if (branch == shell.currentIndex) {
      if (branch == TabBranch.gita) return; // reader: does nothing
      ref.read(tabReselectProvider.notifier).reselect(branch);
      shell.goBranch(branch, initialLocation: true);
      return;
    }
    shell.goBranch(branch);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final motion = Motion.of(context);
    final visible =
        ref.watch(navBarVisibleProvider) ||
        !motion.allowNavHide ||
        shell.currentIndex == TabBranch.home; // always visible on Home
    final bottom = MediaQuery.paddingOf(context).bottom;
    final listen = AudioConfig.enabled;
    final audio = listen
        ? ref.watch(audioControllerProvider)
        : const AudioUiState();
    final audioActive = listen && audio.active;
    final tabs = _tabs(listen: listen, playing: audio.playing && audio.active);
    final shown = tabs.indexWhere((t) => t.branch == shell.currentIndex);
    final miniInset = audioActive
        ? PlayerMetrics.miniHeight + PlayerMetrics.miniGap
        : 0.0;

    if (useSidebar(context)) {
      return _wideLayout(context, ref, tabs, shown, audioActive);
    }

    final native = useNativeGlass(context, ref);
    Widget bar;
    if (native) {
      final text = miniPlayerText(audio);
      bar = NativeTabBar(
        items: [
          for (final t in tabs)
            NativeTabItem(
              label: t.label,
              symbol: t.symbol,
              selectedSymbol: t.selectedSymbol,
            ),
        ],
        currentIndex: shown,
        onSelect: (i) => _onSelect(ref, tabs[i].branch),
        // Apple's bar never hides: it gets smaller with every tab still
        // there, as in Instagram, and grows back on scrolling up or a tap.
        minimized: !visible,
        miniPlayer: audioActive
            ? NativeMiniPlayer(
                numeral: '${audio.chapter ?? 1}',
                title: text.title,
                subtitle: text.subtitle,
                playing: audio.playing,
              )
            : null,
        onMiniPlayer: (action) {
          final controller = ref.read(audioControllerProvider.notifier);
          switch (action) {
            case 'open':
              openNowPlaying(context, ref.read(audioControllerProvider));
            case 'toggle':
              controller.toggle();
            case 'close':
              controller.stop();
          }
        },
      );
    } else {
      final screen = MediaQuery.sizeOf(context).width;
      bar = GlassNavBar(
        items: [
          for (final t in tabs)
            GlassNavItem(label: t.label, icon: t.icon, selectedIcon: t.icon),
        ],
        currentIndex: shown,
        onSelect: (i) => _onSelect(ref, tabs[i].branch),
        width: (screen - NavBarMetrics.sideMargin * 2).clamp(
          NavBarMetrics.minTabWidth * tabs.length,
          NavBarMetrics.maxWidth,
        ),
      );
      if (audioActive) {
        bar = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MiniPlayer(),
            const SizedBox(height: PlayerMetrics.miniGap),
            bar,
          ],
        );
      }
    }

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: MiniPlayerInset(height: miniInset, child: shell),
          ),
          if (native)
            // Apple's bar includes the home-indicator area, so it sits on the
            // screen edge like in system apps. It minimizes itself.
            Positioned(left: 0, right: 0, bottom: 0, child: bar)
          else
            Positioned(
              left: 0,
              right: 0,
              bottom: bottom + NavBarMetrics.bottomGap,
              child: Center(
                child: IgnorePointer(
                  ignoring: !visible,
                  child: AnimatedSlide(
                    offset: visible ? Offset.zero : const Offset(0, 0.4),
                    duration: motion.navHide,
                    curve: AppCurves.standard,
                    child: AnimatedOpacity(
                      opacity: visible ? 1 : 0,
                      duration: motion.navHide,
                      curve: AppCurves.standard,
                      child: bar,
                    ),
                  ),
                ),
              ),
            ),
          if (!visible && !native)
            // Tap near the bottom brings the pill back.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: bottom + 28,
              child: Semantics(
                button: true,
                label: 'Show navigation',
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => ref.read(navBarVisibleProvider.notifier).show(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The Mac (PRD_v18 section 3): AppKit's sidebar shows the tabs
  /// (macos/Runner/Mac/MacSplitViewController.swift); Flutter draws only
  /// the page.
  Widget _wideLayout(
    BuildContext context,
    WidgetRef ref,
    List<_Tab> tabs,
    int shown,
    bool audioActive,
  ) {
    final c = AppColors.of(context);
    final channel = ref.read(macChannelProvider);
    final branch = shell.currentIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      channel.setTabs([
        for (final t in tabs)
          {
            'branch': t.branch,
            'label': t.label,
            'symbol': t.selectedSymbol ?? t.symbol,
          },
      ], branch);
    });
    final path = GoRouter.of(context)
        .routerDelegate
        .currentConfiguration
        .uri
        .path;
    return Scaffold(
      backgroundColor: c.bg,
      body: _MacTabEvents(
        onTab: (b) => _onSelect(ref, b),
        child: _WideContent(
          shell: shell,
          fullWidth: desktopRootPaths.contains(path),
        ),
      ),
    );
  }
}

/// Tabs chosen in the native sidebar, and its player.
class _MacTabEvents extends ConsumerStatefulWidget {
  const _MacTabEvents({required this.onTab, required this.child});

  final ValueChanged<int> onTab;
  final Widget child;

  @override
  ConsumerState<_MacTabEvents> createState() => _MacTabEventsState();
}

class _MacTabEventsState extends ConsumerState<_MacTabEvents> {
  final _subs = <StreamSubscription<Object?>>[];

  @override
  void initState() {
    super.initState();
    final channel = ref.read(macChannelProvider);
    _subs
      ..add(channel.tabs.listen((b) => widget.onTab(b)))
      ..add(
        channel.nowPlayingTaps.listen((_) {
          if (mounted) {
            openNowPlaying(context, ref.read(audioControllerProvider));
          }
        }),
      );
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The page at a phone-like width, centred; it is given that width as its
/// screen size so phone layouts stay as designed. When a purport is opened
/// the page glides to the left and the purport slides in beside it
/// (PRD_v18 section 3). Esc or the close button puts it back.
class _WideContent extends ConsumerStatefulWidget {
  const _WideContent({required this.shell, required this.fullWidth});

  final Widget shell;

  /// Home, Profile and Listen lay themselves out for the whole width.
  final bool fullWidth;

  @override
  ConsumerState<_WideContent> createState() => _WideContentState();
}

class _WideContentState extends ConsumerState<_WideContent> {
  /// The purport last shown, kept while the panel slides out.
  String? _shown;

  void _close() => ref.read(sidePurportProvider.notifier).close();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final motion = Motion.of(context);
    final id = ref.watch(sidePurportProvider);
    if (id != null) _shown = id;
    final media = MediaQuery.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final canSplit = w >= SplitMetrics.minContentWidth;
        final open = canSplit && id != null;
        final pageWidth = widget.fullWidth
            ? w
            : w.clamp(0.0, DesktopMetrics.contentMaxWidth);
        final readerWidth = (w * SplitMetrics.readerFraction).clamp(
          SplitMetrics.readerMinWidth,
          SplitMetrics.readerMaxWidth,
        );
        final leftWidth = open ? readerWidth : pageWidth;
        final panelWidth = w - readerWidth;
        // Reduced motion: no glide, only the panel's fade.
        final move = motion.reduced ? Duration.zero : AppDurations.slow;
        const curve = AppCurves.position;

        Widget sized(double width, Widget child) => MediaQuery(
          data: media.copyWith(size: Size(width, h)),
          child: child,
        );

        return CallbackShortcuts(
          bindings: {
            if (open) const SingleActivator(LogicalKeyboardKey.escape): _close,
          },
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: move,
                curve: curve,
                left: open ? 0 : (w - pageWidth) / 2,
                top: 0,
                bottom: 0,
                width: leftWidth,
                child: sized(
                  leftWidth,
                  SplitScope(enabled: canSplit, child: widget.shell),
                ),
              ),
              if (canSplit)
                AnimatedPositioned(
                  duration: move,
                  curve: curve,
                  left: open ? readerWidth : w,
                  top: 0,
                  bottom: 0,
                  width: panelWidth,
                  child: IgnorePointer(
                    ignoring: !open,
                    child: AnimatedOpacity(
                      opacity: open ? 1 : 0,
                      duration: motion.reduced
                          ? AppDurations.fast
                          : AppDurations.base,
                      curve: AppCurves.standard,
                      onEnd: () {
                        if (!open && mounted) setState(() => _shown = null);
                      },
                      child: _shown == null
                          ? const SizedBox.shrink()
                          : DecoratedBox(
                              decoration: BoxDecoration(
                                color: c.bg,
                                border: Border(
                                  left: BorderSide(color: c.hairline),
                                ),
                              ),
                              child: sized(
                                panelWidth,
                                AnimatedSwitcher(
                                  duration: motion.crossFade,
                                  child: PurportScreen(
                                    key: ValueKey(_shown),
                                    verseId: _shown!,
                                    onClose: _close,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
