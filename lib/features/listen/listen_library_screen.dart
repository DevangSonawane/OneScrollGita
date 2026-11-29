import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/audio_providers.dart';
import '../../application/core_providers.dart';
import '../../application/scripture_providers.dart';
import '../../core/design/glass_nav_bar.dart';
import '../../core/design/motion.dart';
import '../../core/design/tokens.dart';
import '../../core/design/typography.dart';
import '../../domain/audio/audio.dart';
import '../../domain/shravan.dart';
import '../../domain/verse_navigation.dart';
import '../common/common_widgets.dart';
import '../premium/paywall_screen.dart';
import 'listen_widgets.dart';

/// One chapter as the deck and the tiles show it.
typedef _ChapterItem = ({int chapter, String title, int verses});

/// The Shravan library: a fanned deck of chapters to swipe through, then
/// every chapter as a tile.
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
        s.kind == AudioKind.chapter && s.queue?.chapter == chapter && s.active;
    if (loaded && verseId == null) {
      // Same chapter: keep its place, and make sure it is playing.
      if (!s.playing) await audio.toggle();
    } else {
      await audio.playChapter(chapter, verseId: verseId);
    }
    if (context.mounted) openPlayer(context);
  }

  @override
  Widget build(BuildContext context) {
    final ui = UiStyles(AppColors.of(context));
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

    return _LockTaps(
      notifier: _lockTap,
      child: Scaffold(
        body: NavHideOnScroll(
          child: ListView(
            padding: EdgeInsets.only(
              top: top + Space.s16,
              bottom: navBarInset(context),
            ),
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.readingSide,
                        Space.s24,
                        Space.readingSide,
                        Space.s12,
                      ),
                      child: Semantics(
                        header: true,
                        child: Text('All chapters', style: ui.emptyTitle),
                      ),
                    ),
                  ],
                ),
              ),
              if (items.isNotEmpty)
                _ChapterTiles(
                  items: items,
                  onPlay: (chapter) => _play(context, ref, chapter),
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
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.readingSide,
        0,
        Space.readingSide,
        Space.s8,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text('Shravan', style: ui.title),
                ),
                Text(
                  'The Gita, recited. Each shloka, then its meaning.',
                  style: ui.body(size: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Chapters as a fanned stack of cards. Swipe right to send the front card
/// away and bring up the next; swipe left to bring the last one back.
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

class _ChapterDeckState extends State<_ChapterDeck>
    with SingleTickerProviderStateMixin {
  late final _pos = AnimationController.unbounded(
    vsync: this,
    value: widget.initial.clamp(0, widget.items.length - 1).toDouble(),
  );

  int get _last => widget.items.length - 1;

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails d, double width) {
    _pos.stop();
    _pos.value = (_pos.value + d.primaryDelta! / width).clamp(
      0.0,
      _last.toDouble(),
    );
  }

  void _release(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final p = _pos.value;
    final target = v > ListenMetrics.deckFlick
        ? p.floor() + 1
        : v < -ListenMetrics.deckFlick
        ? p.ceil() - 1
        : p.round();
    _goTo(target);
  }

  void _goTo(int target) {
    final t = target.clamp(0, _last).toDouble();
    final motion = Motion.of(context);
    if (motion.reduced) {
      _pos.value = t;
    } else {
      _pos.animateTo(t, duration: motion.pageSwap, curve: AppCurves.standard);
    }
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
        return AnimatedBuilder(
          animation: _pos,
          builder: (context, _) {
            final p = _pos.value;
            final front = p.round();
            final first = p.floor();
            final cards = <Widget>[];
            // Back to front, so the front card paints last.
            for (
              var i = math.min(_last, first + ListenMetrics.deckBehind);
              i >= first;
              i--
            ) {
              cards.add(_placed(i, i - p, w, h, i == front));
            }
            return Column(
              children: [
                Semantics(
                  container: true,
                  label: 'Chapters',
                  value: 'Chapter ${front + 1} of ${widget.items.length}',
                  increasedValue: front < _last
                      ? 'Chapter ${front + 2} of ${widget.items.length}'
                      : null,
                  decreasedValue: front > 0
                      ? 'Chapter $front of ${widget.items.length}'
                      : null,
                  onIncrease: front < _last ? () => _goTo(front + 1) : null,
                  onDecrease: front > 0 ? () => _goTo(front - 1) : null,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: (d) => _drag(d, w),
                    onHorizontalDragEnd: _release,
                    child: SizedBox(
                      height: h + Space.s48,
                      width: double.infinity,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: cards,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Space.s8),
                _DeckDots(count: widget.items.length, index: front),
              ],
            );
          },
        );
      },
    );
  }

  /// Puts card [i] at offset [d] from the front (negative: leaving).
  Widget _placed(int i, double d, double w, double h, bool isFront) {
    double dx, dy = 0, turn, scale = 1, opacity = 1;
    if (d <= 0) {
      final t = -d;
      dx = t * w * ListenMetrics.deckThrow;
      turn = ListenMetrics.deckTilt + t * ListenMetrics.deckThrowTilt;
    } else {
      dx = -d * ListenMetrics.deckFanShift;
      dy = d * ListenMetrics.deckFanDrop;
      turn = ListenMetrics.deckTilt - d * ListenMetrics.deckFanTilt;
      scale = 1 - d * ListenMetrics.deckFanScale;
      opacity = (ListenMetrics.deckBehind - d + 1).clamp(0.0, 1.0);
    }
    final item = widget.items[i];
    final resume = widget.resume?.chapter == item.chapter
        ? widget.resume!.label
        : null;
    Widget card = SizedBox(
      width: w,
      height: h,
      child: _DeckCard(
        item: item,
        resume: resume,
        onTap: () => widget.onPlay(item.chapter, resume: resume != null),
      ),
    );
    if (!isFront) {
      card = IgnorePointer(child: ExcludeSemantics(child: card));
    }
    return Transform.translate(
      key: ValueKey(item.chapter),
      // The fan peeks out on the left, so the stack sits a little right.
      offset: Offset(dx + ListenMetrics.deckCentre, dy),
      child: Transform.rotate(
        angle: turn,
        child: Transform.scale(
          scale: scale,
          child: Opacity(opacity: opacity, child: card),
        ),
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
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      Space.s16,
                      Space.s16,
                      locked
                          ? Space.s16 + ListenMetrics.lockBadge + Space.s8
                          : Space.s16,
                      Space.s16 + Touch.minTarget + Space.s12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The chapter's name in the reading language, then its
                        // number, like a song and its artist.
                        Flexible(
                          child: Text(
                            item.title,
                            maxLines: 4,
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
                        ),
                        const SizedBox(height: Space.s4),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                chapterLabel(item.chapter, lang),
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
                  // Always at the same spot: the card's bottom left.
                  if (!locked)
                    Positioned(
                      left: Space.s16,
                      bottom: Space.s16,
                      child: _PlayPill(
                        label: resume == null ? 'Play' : 'Continue',
                      ),
                    ),
                  if (locked)
                    Positioned(
                      top: Space.s12,
                      right: Space.s12,
                      child: _LockBadge(chapter: item.chapter),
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

/// The dark pill with a white play disc at the foot of a deck card.
class _PlayPill extends StatelessWidget {
  const _PlayPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ui = UiStyles(AppColors.of(context));
    return Container(
      constraints: const BoxConstraints(minHeight: Touch.minTarget),
      padding: const EdgeInsets.fromLTRB(
        Space.s4,
        Space.s4,
        Space.s16,
        Space.s4,
      ),
      decoration: BoxDecoration(
        color: ListenArtColors.pill,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: ListenArtColors.pillBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: ListenMetrics.playDisc,
            height: ListenMetrics.playDisc,
            decoration: const BoxDecoration(
              color: ListenArtColors.disc,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.play,
              size: IconSizes.small,
              color: ListenArtColors.discIcon,
            ),
          ),
          const SizedBox(width: Space.s12),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ui.label(
                size: ListenMetrics.pillLabel,
                color: ListenArtColors.onArt,
              ),
            ),
          ),
        ],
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

/// A short window of dots under the deck; the current one is a pill.
class _DeckDots extends StatelessWidget {
  const _DeckDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    const shown = ListenMetrics.dotsShown;
    final start = count <= shown
        ? 0
        : (index - shown ~/ 2).clamp(0, count - shown);
    final end = math.min(count, start + shown);
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = start; i < end; i++)
            AnimatedContainer(
              duration: Motion.of(context).crossFade,
              margin: const EdgeInsets.symmetric(horizontal: Space.s4 / 2),
              width: i == index ? ListenMetrics.dotActive : ListenMetrics.dot,
              height: ListenMetrics.dot,
              decoration: BoxDecoration(
                color: i == index ? c.accent : c.hairline,
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
            ),
        ],
      ),
    );
  }
}

/// Every chapter as a rounded tile in one sideways row.
class _ChapterTiles extends StatelessWidget {
  const _ChapterTiles({required this.items, required this.onPlay});

  final List<_ChapterItem> items;
  final ValueChanged<int> onPlay;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: ListenMetrics.maxTextScale,
      child: SizedBox(
        height: ListenMetrics.tileHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Space.readingSide),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: Space.s12),
          itemBuilder: (context, i) => _ChapterTile(
            item: items[i],
            onTap: () => onPlay(items[i].chapter),
          ),
        ),
      ),
    );
  }
}

class _ChapterTile extends ConsumerWidget {
  const _ChapterTile({required this.item, required this.onTap});

  final _ChapterItem item;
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
            s.queue?.chapter == item.chapter &&
            s.active,
      ),
    );
    final playing = ref.watch(audioControllerProvider.select((s) => s.playing));
    final locked = ref.watch(chapterLockedProvider(item.chapter));
    final lang = ref.watch(languageProvider);
    return SizedBox(
      width: ListenMetrics.tileWidth,
      child: ChapterArt(
        chapter: item.chapter,
        radius: Radii.card,
        numeralSize: ListenMetrics.tileNumeral,
        child: Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                container: true,
                button: true,
                label:
                    'Chapter ${item.chapter}, ${item.title}, '
                    '${item.verses} verses$length'
                    '${locked ? '. Locked' : ''}',
                excludeSemantics: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(Space.s12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (playingHere)
                            SoundWave(
                              playing: playing,
                              color: ListenArtColors.onArt,
                            ),
                          const Spacer(),
                          Text(
                            item.title,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: chapterNameStyle(
                              ui
                                  .label(
                                    size: ListenMetrics.tileTitle,
                                    color: ListenArtColors.onArt,
                                  )
                                  .copyWith(fontWeight: FontWeight.w700),
                              lang,
                            ),
                          ),
                          const SizedBox(height: Space.s8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  chapterLabel(item.chapter, lang),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: chapterNameStyle(
                                    ui.label(
                                      size: ListenMetrics.tileSubtitle,
                                      color: ListenArtColors.onArtSoft,
                                    ),
                                    lang,
                                  ),
                                ),
                              ),
                              // "Play →" pill, like the reference's "Open →".
                              if (!locked)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: Space.s8,
                                    vertical: Space.s4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ListenArtColors.pill,
                                    borderRadius: BorderRadius.circular(
                                      Radii.pill,
                                    ),
                                    border: Border.all(
                                      color: ListenArtColors.pillBorder,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Play',
                                        style: ui.label(
                                          size: 12,
                                          color: ListenArtColors.onArt,
                                        ),
                                      ),
                                      const SizedBox(width: Space.s4),
                                      const Icon(
                                        LucideIcons.arrow_right,
                                        size: IconSizes.small - 6,
                                        color: ListenArtColors.onArt,
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (locked)
              Positioned(
                top: Space.s8,
                right: Space.s8,
                child: IgnorePointer(child: _LockBadge(chapter: item.chapter)),
              ),
          ],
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
