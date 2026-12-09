import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/audio_providers.dart';
import '../../application/core_providers.dart';
import '../../application/scripture_providers.dart';
import '../../core/design/glass.dart';
import '../../core/design/motion.dart';
import '../../core/design/reading_views.dart';
import '../../core/design/tokens.dart';
import '../../core/design/typography.dart';
import '../../domain/audio/audio.dart';
import '../common/common_widgets.dart';
import '../../domain/verse_navigation.dart';
import 'feelings.dart';
import 'listen_widgets.dart';

/// What the middle of the player shows: the big cover, the verse text
/// being heard, or what plays next.
enum PlayerPane { cover, verse, upNext }

/// The full player for the chapter queue (PRD_v4 section 4), laid out like
/// a music player: the chapter's cover, title and controls on the
/// chapter's colours, and three buttons at the foot (verse text, speed,
/// Up next).
class ChapterPlayerScreen extends ConsumerStatefulWidget {
  const ChapterPlayerScreen({super.key});

  @override
  ConsumerState<ChapterPlayerScreen> createState() =>
      _ChapterPlayerScreenState();
}

class _ChapterPlayerScreenState extends ConsumerState<ChapterPlayerScreen>
    with SingleTickerProviderStateMixin {
  PlayerPane _pane = PlayerPane.cover;

  /// How far the player is pulled down (px); negative when pulled up.
  late final _pull = AnimationController.unbounded(vsync: this);

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  void _close() => context.canPop() ? context.pop() : context.go('/listen');

  void _toggle(PlayerPane p) =>
      setState(() => _pane = _pane == p ? PlayerPane.cover : p);

  void _dragStart(DragStartDetails _) => _pull.stop();

  void _dragUpdate(DragUpdateDetails d) {
    final delta = d.primaryDelta ?? 0;
    // Above the rest point it gives only a little, like a rubber band.
    _pull.value += _pull.value + delta < 0
        ? delta * PlayerMetrics.rubberBand
        : delta;
  }

  void _dragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final h = MediaQuery.sizeOf(context).height;
    if (_pull.value > h * PlayerMetrics.dismissShare ||
        v > PlayerMetrics.dismissVelocity) {
      // The route slides the rest of the way down from here.
      _close();
      return;
    }
    if (Motion.of(context).reduced) {
      _pull.value = 0;
      return;
    }
    // Spring back to rest with a small bounce, carrying the fling's speed.
    _pull.animateWith(
      SpringSimulation(
        const SpringDescription(
          mass: PlayerMetrics.springMass,
          stiffness: PlayerMetrics.springStiffness,
          damping: PlayerMetrics.springDamping,
        ),
        _pull.value,
        0,
        v,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(audioControllerProvider);
    return GestureDetector(
      // Screen readers close with the handle's "Close player" instead.
      excludeFromSemantics: true,
      onVerticalDragStart: _dragStart,
      onVerticalDragUpdate: _dragUpdate,
      onVerticalDragEnd: _dragEnd,
      child: AnimatedBuilder(
        animation: _pull,
        builder: (context, child) {
          final y = _pull.value;
          final h = MediaQuery.sizeOf(context).height;
          final t = (y.abs() / (h * PlayerMetrics.dismissShare)).clamp(
            0.0,
            1.0,
          );
          return Transform.translate(
            offset: Offset(0, y),
            child: Transform.scale(
              scale: 1 - PlayerMetrics.dragScale * t,
              alignment: Alignment.topCenter,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  PlayerMetrics.dragRadius * t,
                ),
                child: child,
              ),
            ),
          );
        },
        child: _page(context, s),
      ),
    );
  }

  Widget _page(BuildContext context, AudioUiState s) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    final q = s.kind == AudioKind.chapter ? s.queue : null;
    final track = s.track;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    // Opened straight from a tap: the chapter's colours and a spinner
    // while it loads, so the tap never waits.
    final loading = s.loadingChapter;
    if (loading != null) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: chapterArtColors(loading).first,
          body: _Backdrop(
            chapter: loading,
            child: SafeArea(
              child: Column(
                children: [
                  _Grabber(onClose: _close),
                  Expanded(
                    child: Center(
                      child: Semantics(
                        label: 'Loading',
                        child: const CircularProgressIndicator(
                          color: ListenArtColors.onArt,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (q == null || track == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Close player',
            onPressed: _close,
            icon: const Icon(LucideIcons.chevron_down),
          ),
        ),
        body: Center(child: Text('Nothing is playing', style: ui.emptyTitle)),
      );
    }

    final controls = _Controls(state: s, pane: _pane, onPane: _toggle);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: chapterArtColors(q.chapter).first,
        body: _Backdrop(
          chapter: q.chapter,
          child: SafeArea(
            child: ContentWidth(
              child: Column(
                children: [
                  _Grabber(onClose: _close),
                  Expanded(
                    // Large text: everything scrolls together.
                    child: largeText
                        ? ListView(
                            padding: EdgeInsets.zero,
                            children: [
                              _PaneSwitcher(
                                pane: _pane,
                                child: _StackedPane(pane: _pane, state: s),
                              ),
                              controls,
                            ],
                          )
                        : _MorphBody(pane: _pane, state: s),
                  ),
                  if (!largeText) controls,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The chapter's two colours under a dark shade, like the artwork's own
/// light spilling onto the page.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.chapter, required this.child});

  final int chapter;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = chapterArtColors(chapter);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.last, colors.first],
        ),
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(color: ListenArtColors.playerShade),
        child: child,
      ),
    );
  }
}

/// The handle at the top: tap it to close (pull anywhere to drag down).
class _Grabber extends StatelessWidget {
  const _Grabber({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Close player',
      child: Semantics(
        button: true,
        label: 'Close player',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onClose,
          child: SizedBox(
            height: Touch.minTarget,
            width: double.infinity,
            child: Center(
              child: Container(
                width: Space.s48,
                height: Space.s4,
                decoration: BoxDecoration(
                  color: ListenArtColors.playerDim,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Bhagavad-gītā 2.47 · Sanskrit": the verse and what is heard now.
String _nowLine(AudioUiState s) {
  final t = s.track!;
  final phase = switch (s.mode) {
    PlayMode.sanskritOnly => 'Sanskrit only',
    PlayMode.translationOnly => '${s.language.label} only',
    PlayMode.withTranslation =>
      t.phase == AudioPhase.translation && s.language != AudioLanguage.en
          ? '${s.language.label} translation'
          : t.phase.label,
  };
  return 'Bhagavad-gītā ${t.label} · $phase';
}

/// Chapter title and the now line, white on the backdrop. Under the big
/// cover the title may take two lines; beside the small cover, one.
class _TitleBlock extends ConsumerWidget {
  const _TitleBlock({required this.state, required this.large});

  final AudioUiState state;
  final bool large;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = UiStyles(AppColors.of(context));
    final lang = ref.watch(languageProvider);
    final index = ref.watch(chaptersIndexProvider).value;
    final chapter = state.queue!.chapter;
    final title =
        state.playlist?.title ?? index?.chapter(chapter).title(lang) ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title.isEmpty ? chapterLabel(chapter, lang) : title,
          maxLines: large ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: chapterNameStyle(
            ui
                .label(
                  size: large
                      ? PlayerMetrics.titleSize
                      : PlayerMetrics.smallTitleSize,
                  color: ListenArtColors.onArt,
                )
                .copyWith(
                  fontWeight: FontWeight.w700,
                  height: PlayerMetrics.titleLine,
                ),
            lang,
          ),
        ),
        const SizedBox(height: Space.s4),
        Semantics(
          label: 'Now: ${_nowLine(state)}',
          excludeSemantics: true,
          child: Text(
            _nowLine(state),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ui
                .label(
                  size: large
                      ? PlayerMetrics.subtitleSize
                      : PlayerMetrics.smallSubtitleSize,
                  color: ListenArtColors.playerDim,
                )
                .copyWith(height: PlayerMetrics.titleLine),
          ),
        ),
      ],
    );
  }
}

/// The More (…) button. On the verse view it also offers View.
class _MoreButton extends ConsumerWidget {
  const _MoreButton({required this.pane});

  final PlayerPane pane;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Builder(
      builder: (anchor) => _RoundIcon(
        icon: LucideIcons.ellipsis,
        label: 'More options',
        onTap: () => _showMore(anchor, ref, withView: pane == PlayerPane.verse),
      ),
    );
  }
}

/// A 48 dp round icon button in white on the backdrop.
class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = IconSizes.regular,
    this.selected = false,
    this.dimension = Touch.minTarget,
    this.child,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double size;
  final bool selected;
  final double dimension;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: AnimatedContainer(
          duration: Motion.of(context).crossFade,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? ListenArtColors.playerFill : Colors.transparent,
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox.square(
                dimension: dimension,
                child: Center(
                  child:
                      child ??
                      Icon(icon, size: size, color: ListenArtColors.onArt),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Title and More beside the small cover (the cover itself is drawn by
/// the caller, so it can glide there from the big one).
class _SmallHeaderText extends StatelessWidget {
  const _SmallHeaderText({required this.state, required this.pane});

  final AudioUiState state;
  final PlayerPane pane;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _TitleBlock(state: state, large: false)),
        const SizedBox(width: Space.s8),
        _MoreButton(pane: pane),
      ],
    );
  }
}

/// Fades the new view in while it rises a little; the old one fades out.
class _PaneSwitcher extends StatelessWidget {
  const _PaneSwitcher({required this.pane, required this.child});

  final PlayerPane pane;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = Motion.of(context);
    return AnimatedSwitcher(
      duration: motion.sheet,
      switchInCurve: AppCurves.standard,
      switchOutCurve: AppCurves.standard,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: AnimatedBuilder(
          animation: a,
          builder: (context, child) => Transform.translate(
            offset: Offset(
              0,
              (1 - a.value) * motion.slide(PlayerMetrics.paneSlide),
            ),
            child: child,
          ),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(pane), child: child),
    );
  }
}

// ---------------------------------------------------------------------------
// The middle of the player (normal text sizes): the cover glides between
// its big place and the small one at the top left, the titles cross-fade,
// and the verse text or Up next rises in below.

class _MorphBody extends StatelessWidget {
  const _MorphBody({required this.pane, required this.state});

  final PlayerPane pane;
  final AudioUiState state;

  @override
  Widget build(BuildContext context) {
    final motion = Motion.of(context);
    final big = pane == PlayerPane.cover;
    final scaler = MediaQuery.textScalerOf(context);
    final glide = motion.reduced ? Duration.zero : motion.sheet;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        // Room under the big cover for a two-line title and the now line.
        final titleArea =
            Space.s24 +
            scaler.scale(PlayerMetrics.titleSize) *
                PlayerMetrics.titleLine *
                2 +
            Space.s4 +
            scaler.scale(PlayerMetrics.subtitleSize) * PlayerMetrics.titleLine +
            Space.s16;
        final side = (h - Space.s8 - titleArea)
            .clamp(PlayerMetrics.thumb, w - 2 * Space.s24)
            .toDouble();
        final coverRect = big
            ? Rect.fromLTWH((w - side) / 2, Space.s8, side, side)
            : const Rect.fromLTWH(
                Space.s24,
                Space.s8,
                PlayerMetrics.thumb,
                PlayerMetrics.thumb,
              );
        const contentTop = Space.s8 + PlayerMetrics.thumb + Space.s16;

        return Stack(
          children: [
            Positioned(
              top: contentTop,
              left: 0,
              right: 0,
              bottom: 0,
              child: _PaneSwitcher(
                pane: pane,
                child: switch (pane) {
                  PlayerPane.cover => const SizedBox.expand(),
                  PlayerPane.verse => _VerseBody(state: state, scroll: true),
                  PlayerPane.upNext => _UpNextBody(state: state, scroll: true),
                },
              ),
            ),
            // Big title under the big cover.
            Positioned(
              top: Space.s8 + side,
              left: Space.s24,
              right: Space.s12,
              child: _FadeSlot(
                visible: big,
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: Space.s24,
                    bottom: Space.s16,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _TitleBlock(state: state, large: true)),
                      const SizedBox(width: Space.s8),
                      _MoreButton(pane: pane),
                    ],
                  ),
                ),
              ),
            ),
            // Small title beside the small cover.
            Positioned(
              top: Space.s8,
              height: PlayerMetrics.thumb,
              left: Space.s24 + PlayerMetrics.thumb + Space.s16,
              right: Space.s12,
              child: _FadeSlot(
                visible: !big,
                child: _SmallHeaderText(state: state, pane: pane),
              ),
            ),
            AnimatedPositioned.fromRect(
              rect: coverRect,
              duration: glide,
              curve: AppCurves.position,
              child: _GlidingCover(
                chapter: state.queue!.chapter,
                big: big,
                playing: state.playing,
                playlist: state.playlist,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Cross-fades [child] in and out; once faded out it is gone (no taps,
/// nothing for screen readers).
class _FadeSlot extends StatelessWidget {
  const _FadeSlot({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Motion.of(context).crossFade,
    layoutBuilder: (current, previous) =>
        Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
    child: visible ? child : const SizedBox.shrink(),
  );
}

/// The chapter cover, its corners and shadow easing with its size. Big,
/// it sits back a little while paused.
class _GlidingCover extends StatelessWidget {
  const _GlidingCover({
    required this.chapter,
    required this.big,
    required this.playing,
    this.playlist,
  });

  final int chapter;

  /// A feeling playlist shows the feeling's cover instead.
  final AudioPlaylist? playlist;
  final bool big;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final motion = Motion.of(context);
    return Semantics(
      label: !big
          ? null
          : playlist != null
          ? playlist!.title
          : 'Chapter $chapter',
      excludeSemantics: true,
      child: AnimatedScale(
        scale: big && !playing ? PlayerMetrics.coverPausedScale : 1,
        duration: motion.sheet,
        curve: AppCurves.standard,
        child: AnimatedContainer(
          duration: motion.reduced ? Duration.zero : motion.sheet,
          curve: AppCurves.position,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
              big ? PlayerMetrics.coverRadius : PlayerMetrics.thumbRadius,
            ),
            boxShadow: big ? Elevation.soft(c) : null,
          ),
          child: playlist != null
              ? FeelingCover(
                  themeId: playlist!.id,
                  title: playlist!.title,
                  titleSize: big
                      ? ListenMetrics.feelingCoverTitle
                      : PlayerMetrics.smallSubtitleSize,
                )
              : ChapterCover(
                  chapter: chapter,
                  numeralSize: big
                      ? PlayerMetrics.coverNumeral
                      : IconSizes.large,
                ),
        ),
      ),
    );
  }
}

/// Large text: each view stacked in one column that scrolls with the
/// controls.
class _StackedPane extends StatelessWidget {
  const _StackedPane({required this.pane, required this.state});

  final PlayerPane pane;
  final AudioUiState state;

  @override
  Widget build(BuildContext context) {
    final chapter = state.queue!.chapter;
    if (pane == PlayerPane.cover) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.s24),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: _GlidingCover(
                chapter: chapter,
                big: true,
                playing: state.playing,
                playlist: state.playlist,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: Space.s24, bottom: Space.s16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _TitleBlock(state: state, large: true)),
                  const SizedBox(width: Space.s8),
                  _MoreButton(pane: pane),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.s24,
            Space.s8,
            Space.s12,
            Space.s16,
          ),
          child: Row(
            children: [
              SizedBox.square(
                dimension: PlayerMetrics.thumb,
                child: _GlidingCover(
                  chapter: chapter,
                  big: false,
                  playing: state.playing,
                  playlist: state.playlist,
                ),
              ),
              const SizedBox(width: Space.s16),
              Expanded(
                child: _SmallHeaderText(state: state, pane: pane),
              ),
            ],
          ),
        ),
        if (pane == PlayerPane.verse)
          _VerseBody(state: state, scroll: false)
        else
          _UpNextBody(state: state, scroll: false),
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.chapter, required this.size});

  final int chapter;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(PlayerMetrics.thumbRadius),
        child: ChapterCover(chapter: chapter, numeralSize: IconSizes.large),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Verse view (first button): the verse being heard, then the next one.

/// The verse from the dataset, in big type: the part being heard in full
/// white, the rest dimmed, and the next verse faint below. On the page,
/// never on glass.
class _VerseBody extends ConsumerWidget {
  const _VerseBody({required this.state, required this.scroll});

  final AudioUiState state;
  final bool scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final marks = state.queue!.verseMarks;
    final current = state.track!.verseId;
    final at = marks.indexWhere((m) => m.verseId == current);
    final next = at >= 0 && at + 1 < marks.length ? marks[at + 1] : null;
    final sanskrit = state.track!.phase == AudioPhase.sanskrit;

    final body = AnimatedSwitcher(
      duration: Motion.of(context).crossFade,
      child: Column(
        key: ValueKey('$current-$sanskrit'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _VerseText(
            verseId: current,
            lit: sanskrit,
            litTranslation: !sanskrit,
          ),
          if (next != null) ...[
            const SizedBox(height: Space.s32),
            _VerseText(
              verseId: next.verseId,
              lit: false,
              litTranslation: false,
              faint: true,
            ),
          ],
        ],
      ),
    );

    if (!scroll) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(Space.s24, 0, Space.s24, Space.s24),
        child: body,
      );
    }
    return ShaderMask(
      shaderCallback: (r) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0, 0.04, 0.85, 1],
        colors: [
          Colors.transparent,
          Colors.white,
          Colors.white,
          Colors.transparent,
        ],
      ).createShader(r),
      blendMode: BlendMode.dstIn,
      // A fresh scroll for each verse, so it starts at the top.
      child: SingleChildScrollView(
        key: ValueKey(current),
        padding: const EdgeInsets.fromLTRB(
          Space.s24,
          Space.s8,
          Space.s24,
          PlayerMetrics.verseFoot,
        ),
        child: body,
      ),
    );
  }
}

/// One verse's lines (as ticked in View), left aligned like song lyrics.
class _VerseText extends ConsumerWidget {
  const _VerseText({
    required this.verseId,
    required this.lit,
    required this.litTranslation,
    this.faint = false,
  });

  final String verseId;

  /// Sanskrit lines in full white.
  final bool lit;

  /// Translation in full white.
  final bool litTranslation;

  /// The next verse: every line faint.
  final bool faint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = UiStyles(AppColors.of(context));
    final entry = ref.watch(entryProvider(verseId)).value;
    if (entry == null) return const SizedBox(height: Touch.minTarget * 3);
    final styles = readingStyles(context, ref);
    final k = PlayerMetrics.verseTextFactor * styles.scale;
    final show = ref.watch(playerTextProvider);
    final heard = ref.watch(
      audioControllerProvider.select((s) => s.language.code),
    );
    final lang = entry.hasTranslation(heard) ? heard : 'en';
    Color tone(bool on) => faint
        ? ListenArtColors.playerFaint
        : on
        ? ListenArtColors.onArt
        : ListenArtColors.playerDim;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(entry.label, style: ui.overline.copyWith(color: tone(false))),
        const SizedBox(height: Space.s8),
        if (show.contains(PlayerText.devanagari))
          Text(
            entry.sanskrit.join('\n'),
            style: styles.sanskrit.copyWith(
              fontSize: ReadingType.shloka * k,
              fontWeight: FontWeight.w700,
              color: tone(lit),
            ),
          ),
        if (show.contains(PlayerText.transliteration)) ...[
          if (show.contains(PlayerText.devanagari))
            const SizedBox(height: Space.s8),
          Text(
            entry.transliteration.join('\n'),
            style: styles.transliteration.copyWith(
              fontSize: ReadingType.transliteration * k,
              color: tone(lit),
            ),
          ),
        ],
        if (show.contains(PlayerText.translation)) ...[
          if (show.length > 1) const SizedBox(height: Space.s16),
          Text(
            // The translation from the dataset in the narration's language
            // (English when the dataset has no Hindi for this verse).
            entry.translation(lang),
            locale: Locale(lang),
            style: styles
                .translation(lang)
                .copyWith(
                  fontSize: ReadingType.translation * k,
                  fontWeight: FontWeight.w600,
                  color: tone(litTranslation),
                ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Up next view (third button).

/// The verses still to come in this chapter. Tap one to jump to it.
/// Repeat, sleep timer and what is heard live in More (…).
class _UpNextBody extends ConsumerWidget {
  const _UpNextBody({required this.state, required this.scroll});

  final AudioUiState state;
  final bool scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = UiStyles(AppColors.of(context));
    final lang = ref.watch(languageProvider);
    final audio = ref.read(audioControllerProvider.notifier);
    final q = state.queue!;
    final marks = q.verseMarks;
    final at = marks.indexWhere((m) => m.verseId == state.track!.verseId);
    final upcoming = at < 0 ? marks : marks.sublist(at + 1);

    final heading = Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.s24,
        Space.s8,
        Space.s24,
        Space.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Up next',
            style: ui
                .label(
                  size: PlayerMetrics.upNextHeading,
                  color: ListenArtColors.onArt,
                )
                .copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            'From ${state.playlist?.title ?? chapterLabel(q.chapter, lang)}',
            style: ui.body(
              size: PlayerMetrics.smallSubtitleSize,
              color: ListenArtColors.playerDim,
            ),
          ),
        ],
      ),
    );

    Widget row(int i) {
      final m = upcoming[i];
      return _UpNextRow(
        chapter: chapterOfId(m.verseId) ?? q.chapter,
        verseId: m.verseId,
        label: m.label,
        startsAt: formatDuration((q.totalMs * m.at).round()),
        onTap: () => audio.seekToVerse(m.verseId),
      );
    }

    final empty = Padding(
      padding: const EdgeInsets.all(Space.s24),
      child: Text(
        'This is the last verse of the chapter.',
        style: ui.body(
          size: PlayerMetrics.smallSubtitleSize,
          color: ListenArtColors.playerDim,
        ),
      ),
    );

    if (!scroll) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading,
          if (upcoming.isEmpty) empty,
          for (var i = 0; i < upcoming.length; i++) row(i),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading,
        Expanded(
          child: upcoming.isEmpty
              ? Align(alignment: Alignment.topLeft, child: empty)
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: Space.s16),
                  itemCount: upcoming.length,
                  itemBuilder: (context, i) => row(i),
                ),
        ),
      ],
    );
  }
}

/// One verse to come: the cover, its number and opening words from the
/// dataset, and where it starts in the chapter.
class _UpNextRow extends ConsumerWidget {
  const _UpNextRow({
    required this.chapter,
    required this.verseId,
    required this.label,
    required this.startsAt,
    required this.onTap,
  });

  final int chapter;
  final String verseId;
  final String label;
  final String startsAt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = UiStyles(AppColors.of(context));
    final entry = ref.watch(entryProvider(verseId)).value;
    final opening = entry == null || entry.transliteration.isEmpty
        ? ''
        : entry.transliteration.first;
    return Semantics(
      button: true,
      label: 'Play verse $label',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s24,
            vertical: Space.s4,
          ),
          child: Row(
            children: [
              _Thumb(chapter: chapter, size: PlayerMetrics.rowThumb),
              const SizedBox(width: Space.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Verse $label',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ui.label(
                        size: PlayerMetrics.upNextTitle,
                        color: ListenArtColors.onArt,
                      ),
                    ),
                    if (opening.isNotEmpty)
                      Text(
                        opening,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ui.body(
                          size: PlayerMetrics.smallSubtitleSize,
                          color: ListenArtColors.playerDim,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Space.s8),
              Text(
                startsAt,
                style: ui.body(
                  size: PlayerMetrics.upNextTime,
                  color: ListenArtColors.playerDim,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Controls (always shown).

/// The progress bar and times, previous / play / next, then the three view
/// buttons: verse text, speed, Up next.
class _Controls extends ConsumerWidget {
  const _Controls({
    required this.state,
    required this.pane,
    required this.onPane,
  });

  final AudioUiState state;
  final PlayerPane pane;
  final ValueChanged<PlayerPane> onPane;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = UiStyles(AppColors.of(context));
    final audio = ref.read(audioControllerProvider.notifier);
    final s = state;
    final speedLabel =
        '${s.speed == s.speed.roundToDouble() ? s.speed.toStringAsFixed(0) : s.speed.toString()}×';

    // Control labels grow to 1.5x at most, like the nav bar (1.3x).
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.s24, 0, Space.s24, Space.s16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ProgressBar(state: s),
            const SizedBox(height: Space.s16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _RoundIcon(
                  icon: LucideIcons.skip_back,
                  label: 'Previous verse',
                  size: PlayerMetrics.transportIcon,
                  dimension: PlayerMetrics.transportIcon + Space.s24,
                  onTap: audio.previousVerse,
                ),
                _RoundIcon(
                  icon: s.playing ? LucideIcons.pause : LucideIcons.play,
                  label: s.playing ? 'Pause' : 'Play',
                  size: PlayerMetrics.playIcon,
                  dimension: PlayerMetrics.playIcon + Space.s24,
                  onTap: audio.toggle,
                  child: AnimatedSwitcher(
                    duration: Motion.of(context).crossFade,
                    child: Icon(
                      s.playing ? LucideIcons.pause : LucideIcons.play,
                      key: ValueKey(s.playing),
                      size: PlayerMetrics.playIcon,
                      color: ListenArtColors.onArt,
                    ),
                  ),
                ),
                _RoundIcon(
                  icon: LucideIcons.skip_forward,
                  label: 'Next verse',
                  size: PlayerMetrics.transportIcon,
                  dimension: PlayerMetrics.transportIcon + Space.s24,
                  onTap: audio.nextVerse,
                ),
              ],
            ),
            const SizedBox(height: Space.s24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _RoundIcon(
                  icon: LucideIcons.message_square_quote,
                  label: 'Verse text',
                  dimension: PlayerMetrics.viewButton,
                  selected: pane == PlayerPane.verse,
                  onTap: () => onPane(PlayerPane.verse),
                ),
                _RoundIcon(
                  icon: LucideIcons.gauge,
                  label: 'Speed $speedLabel. Tap to change',
                  dimension: PlayerMetrics.viewButton,
                  selected: s.speed != 1,
                  onTap: audio.cycleSpeed,
                  child: Text(
                    speedLabel,
                    maxLines: 1,
                    style: ui
                        .label(size: 17, color: ListenArtColors.onArt)
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                _RoundIcon(
                  icon: LucideIcons.list_music,
                  label: 'Up next',
                  dimension: PlayerMetrics.viewButton,
                  selected: pane == PlayerPane.upNext,
                  onTap: () => onPane(PlayerPane.upNext),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A thin bar over the whole chapter, elapsed and remaining time beneath.
/// Drag or tap to seek; it thickens while dragged.
class _ProgressBar extends ConsumerStatefulWidget {
  const _ProgressBar({required this.state});

  final AudioUiState state;

  @override
  ConsumerState<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends ConsumerState<_ProgressBar> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final ui = UiStyles(AppColors.of(context));
    final s = widget.state;
    final value = _drag ?? s.progress;
    final shownMs = (s.totalMs * value).round();
    final audio = ref.read(audioControllerProvider.notifier);
    final bar = _drag == null
        ? PlayerMetrics.barHeight
        : PlayerMetrics.barHeightActive;
    final timeStyle = ui.body(size: 13, color: ListenArtColors.playerDim);

    double frac(Offset local, double width) =>
        (local.dx / width).clamp(0.0, 1.0);

    return Column(
      children: [
        Semantics(
          slider: true,
          label: 'Chapter position',
          value: '${formatDuration(shownMs)} of ${formatDuration(s.totalMs)}',
          increasedValue: 'Next verse',
          decreasedValue: 'Previous verse',
          onIncrease: audio.nextVerse,
          onDecrease: audio.previousVerse,
          child: LayoutBuilder(
            builder: (context, box) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) =>
                  audio.seekFraction(frac(d.localPosition, box.maxWidth)),
              onHorizontalDragStart: (d) =>
                  setState(() => _drag = frac(d.localPosition, box.maxWidth)),
              onHorizontalDragUpdate: (d) =>
                  setState(() => _drag = frac(d.localPosition, box.maxWidth)),
              onHorizontalDragEnd: (_) {
                final f = _drag;
                setState(() => _drag = null);
                if (f != null) audio.seekFraction(f);
              },
              child: SizedBox(
                height: Touch.minTarget / 2,
                width: double.infinity,
                child: Center(
                  child: AnimatedContainer(
                    duration: Motion.of(context).crossFade,
                    height: bar,
                    decoration: BoxDecoration(
                      color: ListenArtColors.playerTrack,
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: value,
                        heightFactor: 1,
                        child: const ColoredBox(
                          color: ListenArtColors.onArtSoft,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Row(
          children: [
            Text(formatDuration(shownMs), style: timeStyle),
            const Spacer(),
            Text(
              '-${formatDuration((s.totalMs - shownMs).clamp(0, s.totalMs))}',
              style: timeStyle,
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Menus and sheets.

enum _More { view, sleep, repeat, mode, language }

Future<void> _showMore(
  BuildContext anchor,
  WidgetRef ref, {
  required bool withView,
}) async {
  final s = ref.read(audioControllerProvider);
  final audio = ref.read(audioControllerProvider.notifier);
  final choice = await showGlassMenu<_More>(
    anchor,
    items: [
      if (withView)
        const GlassMenuItem(
          value: _More.view,
          icon: LucideIcons.eye,
          label: 'View',
        ),
      GlassMenuItem(
        value: _More.sleep,
        icon: LucideIcons.moon,
        label: s.sleep == null ? 'Sleep timer' : 'Sleep: ${s.sleep!.label}',
      ),
      GlassMenuItem(
        value: _More.repeat,
        icon: LucideIcons.repeat_1,
        label: s.repeatVerse ? 'Repeat this verse: on' : 'Repeat this verse',
      ),
      GlassMenuItem(
        value: _More.mode,
        icon: LucideIcons.headphones,
        label: 'Listen to: ${s.mode.labelFor(s.language)}',
      ),
      GlassMenuItem(
        value: _More.language,
        icon: LucideIcons.languages,
        label: 'Language: ${s.language.label}',
      ),
    ],
  );
  if (!anchor.mounted) return;
  switch (choice) {
    case _More.view:
      await _showView(anchor);
    case _More.sleep:
      await _showSleep(anchor, ref);
    case _More.repeat:
      audio.toggleRepeat();
    case _More.mode:
      await _showMode(anchor);
    case _More.language:
      await _showLanguage(anchor);
    case null:
  }
}

Future<void> _showSleep(BuildContext context, WidgetRef ref) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (sheet) => Consumer(
        builder: (context, ref, _) {
          final c = AppColors.of(context);
          final ui = UiStyles(c);
          final current = ref.watch(
            audioControllerProvider.select((s) => s.sleep),
          );
          final audio = ref.read(audioControllerProvider.notifier);
          Widget option(String label, SleepOption? value) => ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: Space.readingSide,
            ),
            title: Text(label, style: ui.label()),
            trailing: current == value
                ? Icon(LucideIcons.check, color: c.accentText)
                : null,
            onTap: () {
              audio.setSleep(value);
              Navigator.of(sheet).pop();
            },
          );
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.readingSide,
                    Space.s16,
                    Space.readingSide,
                    Space.s8,
                  ),
                  child: Text('Sleep timer', style: ui.emptyTitle),
                ),
                for (final o in SleepOption.values) option(o.label, o),
                option('Off', null),
              ],
            ),
          );
        },
      ),
    );

/// Which lines of the verse the player shows: tick any of the three.
Future<void> _showView(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  builder: (sheet) => Consumer(
    builder: (context, ref, _) {
      final c = AppColors.of(context);
      final ui = UiStyles(c);
      final show = ref.watch(playerTextProvider);
      final view = ref.read(playerTextProvider.notifier);
      Widget option(String label, PlayerText t) => CheckboxListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.readingSide,
        ),
        activeColor: c.accent,
        checkColor: c.onAccent,
        title: Text(label, style: ui.label()),
        value: show.contains(t),
        // The last line left on stays on.
        onChanged: show.length == 1 && show.contains(t)
            ? null
            : (_) => view.toggle(t),
      );
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.readingSide,
                Space.s16,
                Space.readingSide,
                Space.s8,
              ),
              child: Text('View', style: ui.emptyTitle),
            ),
            option('Devanagari', PlayerText.devanagari),
            option('Transliteration', PlayerText.transliteration),
            option(
              '${ref.watch(audioControllerProvider.select((s) => s.language)).label} translation',
              PlayerText.translation,
            ),
            const SizedBox(height: Space.s8),
          ],
        ),
      );
    },
  ),
);

/// What is heard: Sanskrit and its translation, Sanskrit only, or English
/// only.
Future<void> _showMode(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  builder: (sheet) => Consumer(
    builder: (context, ref, _) {
      final c = AppColors.of(context);
      final ui = UiStyles(c);
      final current = ref.watch(audioControllerProvider.select((s) => s.mode));
      final lang = ref.watch(audioControllerProvider.select((s) => s.language));
      final audio = ref.read(audioControllerProvider.notifier);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.readingSide,
                Space.s16,
                Space.readingSide,
                Space.s8,
              ),
              child: Text('Listen to', style: ui.emptyTitle),
            ),
            for (final m in PlayMode.values)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Space.readingSide,
                ),
                title: Text(m.labelFor(lang), style: ui.label()),
                trailing: current == m
                    ? Icon(LucideIcons.check, color: c.accentText)
                    : null,
                onTap: () {
                  audio.setMode(m);
                  Navigator.of(sheet).pop();
                },
              ),
            const SizedBox(height: Space.s8),
          ],
        ),
      );
    },
  ),
);

/// The translation narration's language: English or Hindi (owner,
/// 2026-12-09). Hindi waits until the audio host has its recordings.
Future<void> _showLanguage(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  builder: (sheet) => Consumer(
    builder: (context, ref, _) {
      final c = AppColors.of(context);
      final ui = UiStyles(c);
      final current = ref.watch(
        audioControllerProvider.select((s) => s.language),
      );
      final hindiReady = ref.watch(hindiAudioProvider).value ?? false;
      final audio = ref.read(audioControllerProvider.notifier);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.readingSide,
                Space.s16,
                Space.readingSide,
                Space.s8,
              ),
              child: Text('Language', style: ui.emptyTitle),
            ),
            for (final l in AudioLanguage.values)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Space.readingSide,
                ),
                enabled: l != AudioLanguage.hi || hindiReady,
                title: Text(
                  l.nativeLabel == l.label
                      ? l.label
                      : '${l.nativeLabel} · ${l.label}',
                  style: ui.label(),
                ),
                subtitle: l == AudioLanguage.hi && !hindiReady
                    ? Text('Coming soon', style: ui.reference)
                    : null,
                trailing: current == l
                    ? Icon(LucideIcons.check, color: c.accentText)
                    : null,
                onTap: () {
                  audio.setLanguage(l);
                  Navigator.of(sheet).pop();
                },
              ),
            const SizedBox(height: Space.s8),
          ],
        ),
      );
    },
  ),
);
