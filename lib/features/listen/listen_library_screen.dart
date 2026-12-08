import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/audio_providers.dart';
import '../../application/core_providers.dart';
import '../../application/scripture_providers.dart';
import '../../core/design/components.dart';
import '../../core/design/glass_nav_bar.dart';
import '../../core/design/motion.dart';
import '../../core/design/tokens.dart';
import '../../core/design/typography.dart';
import '../../domain/audio/audio.dart';
import '../../domain/shravan.dart';
import '../../domain/verse_navigation.dart';
import '../common/common_widgets.dart';
import '../premium/paywall_screen.dart';
import 'feelings.dart';
import 'listen_widgets.dart';
import '../../app/desktop_layout.dart';

/// One chapter as the deck and the tiles show it.
typedef _ChapterItem = ({int chapter, String title, int verses});

/// The Shravan library: the chapters as cards swiped sideways, then
/// "Listen what you feel" (owner, 2026-11-30).
class ListenLibraryScreen extends ConsumerStatefulWidget {
  const ListenLibraryScreen({super.key});

  @override
  ConsumerState<ListenLibraryScreen> createState() =>
      _ListenLibraryScreenState();
}

class _ListenLibraryScreenState extends ConsumerState<ListenLibraryScreen> {
  /// The last locked chapter tapped; its lock badges wiggle (PRD_v14 §2).
  final _lockTap = ValueNotifier<_LockTap?>(null);

  @override
  void dispose() {
    _lockTap.dispose();
    super.dispose();
  }

  Future<void> _play(
    BuildContext context,
    WidgetRef ref,
    int chapter, {
    String? verseId,
  }) async {
    final audio = ref.read(audioControllerProvider.notifier);
    if (audio.lockedFor(chapter)) {
      // The lock wiggles once, then the paywall opens.
      if (!Motion.of(context).reduced) {
        _lockTap.value = (chapter: chapter, n: (_lockTap.value?.n ?? 0) + 1);
        await Future<void>.delayed(AppDurations.lockWiggle);
        if (!context.mounted) return;
      }
      await openShravanPaywall(context, reason: ListenFeature.recitation);
      return;
    }
    final s = ref.read(audioControllerProvider);
    final loaded =
        s.kind == AudioKind.chapter &&
        s.playlist == null &&
        s.queue?.chapter == chapter &&
        s.active;
    // The player opens at once (no wait for the chapter to load); it shows
    // "Loading" until the chapter is ready.
    if (loaded && verseId == null) {
      // Same chapter: keep its place, and make sure it is playing.
      if (!s.playing) unawaited(audio.toggle());
    } else {
      unawaited(audio.playChapter(chapter, verseId: verseId));
    }
    openPlayer(context);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final index = ref.watch(chaptersIndexProvider).value;
    final lang = ref.watch(languageProvider);
    ref.watch(audioControllerProvider.select((s) => s.track?.verseId));
    final place = ref.read(audioControllerProvider.notifier).lastPlace;
    final placeRef = place == null ? null : parseVerseId(place.verseId);
    final items = <_ChapterItem>[
      if (index != null)
        for (final ch in index.chapters)
          (chapter: ch.number, title: ch.title(lang), verses: ch.verseCount),
    ];

    final resumeInfo = place == null || placeRef == null
        ? null
        : (
            chapter: place.chapter,
            label: formatLabel(
              placeRef.chapter,
              placeRef.verseStart,
              placeRef.verseEnd,
            ),
          );
    void onPlay(int chapter, {bool resume = false}) =>
        _play(context, ref, chapter, verseId: resume ? place?.verseId : null);

    if (useSidebar(context)) {
      // The Mac (PRD_v18 section 3): every chapter as a cover in a grid,
      // like albums, then the feelings.
      return _LockTaps(
        notifier: _lockTap,
        child: Scaffold(
          body: ListView(
            padding: EdgeInsets.only(top: top, bottom: Space.s48),
            children: [
              DesktopPage(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Header(),
                    if (ref.read(audioCatalogProvider).isPlaceholder)
                      const _PreviewNote(),
                    if (items.isNotEmpty)
                      _ChapterGrid(
                        items: items,
                        resume: resumeInfo,
                        onPlay: onPlay,
                      ),
                    _SectionHeader(
                      title: 'Listen what you feel',
                      onMore: () => context.push('/listen/feelings'),
                    ),
                    MediaQuery.withClampedTextScaling(
                      maxScaleFactor: ListenMetrics.maxTextScale,
                      child: const FeelingRow(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _LockTaps(
      notifier: _lockTap,
      child: Scaffold(
        body: NavHideOnScroll(
          child: ListView(
            padding: EdgeInsets.only(top: top, bottom: navBarInset(context)),
            children: [
              ContentWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Header(),
                    if (ref.read(audioCatalogProvider).isPlaceholder)
                      const _PreviewNote(),
                    if (items.isNotEmpty)
                      _ChapterDeck(
                        items: items,
                        initial: place == null ? 0 : place.chapter - 1,
                        resume: place == null || placeRef == null
                            ? null
                            : (
                                chapter: place.chapter,
                                label: formatLabel(
                                  placeRef.chapter,
                                  placeRef.verseStart,
                                  placeRef.verseEnd,
                                ),
                              ),
                        onPlay: (chapter, {resume = false}) => _play(
                          context,
                          ref,
                          chapter,
                          verseId: resume ? place?.verseId : null,
                        ),
                      ),
                    _SectionHeader(
                      title: 'Listen what you feel',
                      onMore: () => context.push('/listen/feelings'),
                    ),
                  ],
                ),
              ),
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: ListenMetrics.maxTextScale,
                child: const FeelingRow(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tap on a locked chapter: which chapter, and a count so a second tap
/// wiggles again.
typedef _LockTap = ({int chapter, int n});

class _LockTaps extends InheritedNotifier<ValueNotifier<_LockTap?>> {
  const _LockTaps({required super.notifier, required super.child});

  static ValueNotifier<_LockTap?>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_LockTaps>()?.notifier;
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: Space.s8),
      child: TabHeading(
        title: 'Shravan',
        subtitle: 'The Gita, recited. Each shloka, then its meaning.',
      ),
    );
  }
}

/// Chapters as cards in one sideways row, starting at the last chapter
/// heard.
class _ChapterDeck extends StatefulWidget {
  const _ChapterDeck({
    required this.items,
    required this.initial,
    required this.resume,
    required this.onPlay,
  });

  final List<_ChapterItem> items;
  final int initial;
  final ({int chapter, String label})? resume;
  final void Function(int chapter, {bool resume}) onPlay;

  @override
  State<_ChapterDeck> createState() => _ChapterDeckState();
}

class _ChapterDeckState extends State<_ChapterDeck> {
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = math.min(
          box.maxWidth * ListenMetrics.deckShare,
          ListenMetrics.deckMaxWidth,
        );
        final h = w * ListenMetrics.deckAspect;
        final first = widget.initial.clamp(0, widget.items.length - 1);
        _scroll ??= ScrollController(
          initialScrollOffset: first * (w + ListenMetrics.cardGap),
        );
        return Padding(
          padding: const EdgeInsets.only(top: Space.s8),
          child: SizedBox(
            height: h,
            child: ListView.separated(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: Space.readingSide,
              ),
              itemCount: widget.items.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: ListenMetrics.cardGap),
              itemBuilder: (context, i) {
                final item = widget.items[i];
                final resume = widget.resume?.chapter == item.chapter
                    ? widget.resume!.label
                    : null;
                return SizedBox(
                  width: w,
                  child: _DeckCard(
                    item: item,
                    resume: resume,
                    onTap: () =>
                        widget.onPlay(item.chapter, resume: resume != null),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// The Mac: all chapters as covers in a grid that fills the page width.
class _ChapterGrid extends StatelessWidget {
  const _ChapterGrid({
    required this.items,
    required this.resume,
    required this.onPlay,
  });

  final List<_ChapterItem> items;
  final ({int chapter, String label})? resume;
  final void Function(int chapter, {bool resume}) onPlay;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.readingSide,
        Space.s8,
        Space.readingSide,
        0,
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final columns = math.max(
            2,
            ((box.maxWidth + ListenMetrics.cardGap) /
                    (ListenMetrics.gridTileWidth + ListenMetrics.cardGap))
                .floor(),
          );
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: ListenMetrics.cardGap,
              crossAxisSpacing: ListenMetrics.cardGap,
              childAspectRatio: 1 / ListenMetrics.deckAspect,
            ),
            itemBuilder: (context, i) {
              final item = items[i];
              final r = resume?.chapter == item.chapter ? resume!.label : null;
              return _DeckCard(
                item: item,
                resume: r,
                onTap: () => onPlay(item.chapter, resume: r != null),
              );
            },
          );
        },
      ),
    );
  }
}

/// A section title with "See more" on the right.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onMore});

  final String title;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.readingSide,
        Space.s24,
        Space.s8,
        Space.s8,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: ui.emptyTitle),
            ),
          ),
          TextButton(
            onPressed: onMore,
            style: TextButton.styleFrom(
              foregroundColor: c.accentText,
              minimumSize: const Size(Touch.minTarget, Touch.minTarget),
            ),
            child: const Text('See more'),
          ),
        ],
      ),
    );
  }
}

class _DeckCard extends ConsumerWidget {
  const _DeckCard({
    required this.item,
    required this.resume,
    required this.onTap,
  });

  final _ChapterItem item;

  /// The verse to continue from, when this is the last chapter heard.
  final String? resume;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    final info = ref.watch(chapterAudioInfoProvider(item.chapter)).value;
    final length = info == null ? '' : ' · ${formatDuration(info.ms)}';
    final playingHere = ref.watch(
      audioControllerProvider.select(
        (s) =>
            s.kind == AudioKind.chapter &&
            s.playlist == null &&
            s.queue?.chapter == item.chapter &&
            s.active,
      ),
    );
    final playing = ref.watch(audioControllerProvider.select((s) => s.playing));
    final locked = ref.watch(chapterLockedProvider(item.chapter));
    final action = locked
        ? 'Locked. Play with Shravan'
        : resume == null
        ? 'Play chapter'
        : 'Continue $resume';
    final lang = ref.watch(languageProvider);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: ListenMetrics.maxTextScale,
      child: Semantics(
        container: true,
        button: true,
        label:
            'Chapter ${item.chapter}, ${item.title}, ${item.verses} verses'
            '$length. $action',
        excludeSemantics: true,
        child: ChapterArt(
          chapter: item.chapter,
          radius: Radii.sheet,
          numeralSize: ListenMetrics.numeral,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  // The chapter's name in the reading language, then its
                  // number, like a song and its artist: bottom left.
                  Positioned(
                    left: Space.s16,
                    right: Space.s16,
                    bottom: Space.s16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: chapterNameStyle(
                            ui.emptyTitle.copyWith(
                              fontSize: ListenMetrics.cardTitle,
                              fontWeight: FontWeight.w700,
                              color: ListenArtColors.onArt,
                            ),
                            lang,
                          ),
                        ),
                        const SizedBox(height: Space.s4),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                resume == null
                                    ? chapterLabel(item.chapter, lang)
                                    : '${chapterLabel(item.chapter, lang)}'
                                          ' · Continue $resume',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: chapterNameStyle(
                                  ui.label(
                                    size: ListenMetrics.cardSubtitle,
                                    color: ListenArtColors.onArtSoft,
                                  ),
                                  lang,
                                ),
                              ),
                            ),
                            if (playingHere) ...[
                              const SizedBox(width: Space.s8),
                              SoundWave(
                                playing: playing,
                                color: ListenArtColors.onArt,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Top right: a lock when it needs Shravan, else play.
                  Positioned(
                    top: Space.s12,
                    right: Space.s12,
                    child: locked
                        ? _LockBadge(chapter: item.chapter)
                        : const _PlayBadge(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The white play disc on the top right of an open chapter card.
class _PlayBadge extends StatelessWidget {
  const _PlayBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ListenMetrics.lockBadge,
      height: ListenMetrics.lockBadge,
      decoration: const BoxDecoration(
        color: ListenArtColors.disc,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        LucideIcons.play,
        size: ListenMetrics.lockIcon,
        color: ListenArtColors.discIcon,
      ),
    );
  }
}

/// The small lock on the top right of a chapter that needs Shravan. It
/// wiggles when its chapter is tapped.
class _LockBadge extends StatefulWidget {
  const _LockBadge({required this.chapter});

  final int chapter;

  @override
  State<_LockBadge> createState() => _LockBadgeState();
}

class _LockBadgeState extends State<_LockBadge>
    with SingleTickerProviderStateMixin {
  late final _wiggle = AnimationController(
    vsync: this,
    duration: AppDurations.lockWiggle,
  );
  int? _seen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tap = _LockTaps.of(context)?.value;
    if (tap == null || tap.n == _seen) return;
    _seen = tap.n;
    if (tap.chapter == widget.chapter && !Motion.of(context).reduced) {
      _wiggle.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _wiggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _wiggle,
      builder: (context, child) {
        final t = _wiggle.value;
        // Three quick swings that die away.
        final turn =
            math.sin(t * math.pi * 6) * ListenMetrics.lockWiggleTurn * (1 - t);
        return Transform.rotate(angle: turn, child: child);
      },
      child: Container(
        width: ListenMetrics.lockBadge,
        height: ListenMetrics.lockBadge,
        decoration: BoxDecoration(
          color: ListenArtColors.lockBadge,
          shape: BoxShape.circle,
          border: Border.all(color: ListenArtColors.pillBorder),
        ),
        child: const Icon(
          LucideIcons.lock,
          size: ListenMetrics.lockIcon,
          color: ListenArtColors.onArt,
        ),
      ),
    );
  }
}

class _PreviewNote extends StatelessWidget {
  const _PreviewNote();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(
        Space.readingSide,
        Space.s8,
        Space.readingSide,
        0,
      ),
      padding: const EdgeInsets.all(Space.s12),
      decoration: BoxDecoration(
        color: c.surfaceSoft,
        borderRadius: BorderRadius.circular(Radii.input),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.info, size: IconSizes.small, color: c.textSecondary),
          const SizedBox(width: Space.s12),
          Expanded(
            child: Text(
              'Preview: silent stand-in audio with estimated lengths. The '
              'recordings arrive later.',
              style: UiStyles(c).body(size: 13),
            ),
          ),
        ],
      ),
    );
  }
}
