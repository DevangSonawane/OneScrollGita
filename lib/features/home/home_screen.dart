import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/scripture_providers.dart';
import '../../application/streak_providers.dart';
import '../../application/ui_providers.dart';
import '../../core/design/components.dart';
import '../../core/design/glass_nav_bar.dart';
import '../../core/design/motion.dart';
import '../../core/design/reading_views.dart';
import '../../core/design/tokens.dart';
import '../../domain/models/verse_entry.dart';
import '../../domain/read_rule.dart';
import '../common/common_widgets.dart';
import '../common/qualifying_read.dart';
import '../common/save_toggle_button.dart';
import '../../app/desktop_layout.dart';
import 'home_extras.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    ref.listenManual(tabReselectProvider, (_, next) {
      if (next.tab == 0 && _scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: AppDurations.base,
          curve: AppCurves.position,
        );
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final daily = ref.watch(dailyEntryProvider);
    if (useSidebar(context)) return _desktop(context, daily);

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: ContentWidth(
              child: CustomScrollView(
                controller: _scroll,
                slivers: [
                  // Owner, 2026-11-23: a greeting, the plan banners, today's
                  // verse and the feeling cards. No date, language, search,
                  // streak chip or Continue reading here.
                  const SliverToBoxAdapter(child: HomeGreeting()),
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: Space.s16),
                      child: PlanBanners(),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: switch (daily) {
                      AsyncData(:final value) => AnimatedSwitcher(
                        duration: AppDurations.base,
                        child: _DailyVerse(
                          key: ValueKey(value.id),
                          entry: value,
                        ),
                      ),
                      AsyncError(:final error) => Padding(
                        padding: const EdgeInsets.only(top: Space.s48),
                        child: LoadError(
                          error: error,
                          onRetry: () => ref.invalidate(dailyEntryProvider),
                        ),
                      ),
                      // Plain background, no spinner, while parsing (<300 ms).
                      _ => const SizedBox(height: 400),
                    },
                  ),
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: Space.s24),
                      child: FeelingCards(),
                    ),
                  ),
                  // Room above the nav pill.
                  SliverToBoxAdapter(
                    child: SizedBox(height: navBarInset(context) + Space.s24),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension on _HomeScreenState {
  /// The Mac (PRD_v18 section 3): today's verse large on the left, the plan
  /// banners as whole cards on the right, the feelings across the page.
  Widget _desktop(BuildContext context, AsyncValue<VerseEntry> daily) {
    final verse = switch (daily) {
      AsyncData(:final value) => _DailyVerse(
        key: ValueKey(value.id),
        entry: value,
        hero: true,
      ),
      AsyncError(:final error) => LoadError(
        error: error,
        onRetry: () => ref.invalidate(dailyEntryProvider),
      ),
      _ => const SizedBox(height: 400),
    };
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverToBoxAdapter(
              child: DesktopPage(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const HomeGreeting(),
                    const SizedBox(height: Space.s16),
                    _Inset(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          // Side by side when there is room, else stacked.
                          if (box.maxWidth < DesktopMetrics.twoColumnMinWidth) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                verse,
                                const SizedBox(height: Space.s24),
                                const PlanBannerColumn(),
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 7, child: verse),
                              const SizedBox(width: DesktopMetrics.columnGap),
                              const Expanded(
                                flex: 5,
                                child: PlanBannerColumn(),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: Space.s32),
                    const _Inset(child: FeelingGrid()),
                    const SizedBox(height: Space.s48),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Today's verse as a card (PRD_v7 section 2): the shloka and the
/// translation, with favourite and bookmark on the left. Tapping the
/// card opens the verse in its chapter (owner, 2026-12-03).
class _DailyVerse extends ConsumerWidget {
  const _DailyVerse({super.key, required this.entry, this.hero = false});

  final VerseEntry entry;

  /// The desktop Home's large card: bigger verse text, a Read button, no
  /// outer padding (the page sets it).
  final bool hero;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Any action on today's verse counts it at once.
    void qualify() => ref.read(readTrackerProvider.notifier).qualify(entry.id);
    Widget big(Widget child) => hero
        ? MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: _ScaledBy(
                MediaQuery.textScalerOf(context),
                DesktopMetrics.heroShlokaScale,
              ),
            ),
            child: child,
          )
        : child;
    final blocks = <Widget>[
      big(ShlokaView(lines: entry.sanskrit)),
      TranslationView(entry: entry),
    ];
    return QualifyingRead(
      verseId: entry.id,
      dwell: ReadRule.homeDwell,
      child: Padding(
        padding: hero
            ? EdgeInsets.zero
            : const EdgeInsets.fromLTRB(
                Space.readingSide,
                Space.s16,
                Space.readingSide,
                0,
              ),
        child: _HomeCard(
          semanticLabel: 'Open today\'s verse, ${entry.label}, in the Gita',
          onTap: () {
            qualify();
            openInReader(context, entry.id);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader("TODAY'S VERSE", padding: EdgeInsets.zero),
              const SizedBox(height: Space.s12),
              for (var i = 0; i < blocks.length; i++) ...[
                _Entrance(index: i, child: blocks[i]),
                const SizedBox(height: Space.s12),
              ],
              Row(
                children: [
                  if (hero) ...[
                    FilledButton(
                      onPressed: () {
                        qualify();
                        openInReader(context, entry.id);
                      },
                      child: const Text('Read in the Gita'),
                    ),
                    const SizedBox(width: Space.s8),
                  ],
                  SaveToggleButton(
                    verseId: entry.id,
                    kind: SaveKind.favourite,
                    onToggled: qualify,
                  ),
                  SaveToggleButton(
                    verseId: entry.id,
                    kind: SaveKind.bookmark,
                    onToggled: qualify,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The calm card surface Home uses (never glass: reading text sits here).
class _HomeCard extends StatelessWidget {
  const _HomeCard({
    required this.child,
    required this.onTap,
    required this.semanticLabel,
  });

  final Widget child;
  final VoidCallback onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.dailyCard),
        side: BorderSide(color: c.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        label: semanticLabel,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.s16,
              Space.s16,
              Space.s16,
              Space.s4,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Fade in with an 8 px rise, staggered 60 ms. Skipped under reduced motion.
class _Entrance extends StatefulWidget {
  const _Entrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<_Entrance>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: AppDurations.slow);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final motion = Motion.of(context);
    if (!motion.allowEntrance) {
      _c.value = 1;
    } else {
      Future.delayed(motion.stagger * widget.index, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _c, curve: AppCurves.standard);
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) => Opacity(
        opacity: curved.value,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - curved.value)),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// [base] times [factor] (the desktop Home's larger shloka).
class _ScaledBy extends TextScaler {
  const _ScaledBy(this.base, this.factor);

  final TextScaler base;
  final double factor;

  @override
  double scale(double fontSize) => base.scale(fontSize) * factor;

  @override
  double get textScaleFactor => base.scale(1) * factor;

  @override
  bool operator ==(Object other) =>
      other is _ScaledBy && other.base == base && other.factor == factor;

  @override
  int get hashCode => Object.hash(base, factor);
}

/// Lines desktop cards up with the page title's text.
class _Inset extends StatelessWidget {
  const _Inset({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Space.readingSide),
    child: child,
  );
}
