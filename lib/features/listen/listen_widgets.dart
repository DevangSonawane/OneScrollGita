import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/audio_providers.dart';
import '../../core/design/motion.dart';
import '../../core/design/tokens.dart';
import '../../core/design/typography.dart';
import '../../domain/audio/audio.dart';

void openPlayer(BuildContext context) => context.push('/player');

/// Four bars that rise and fall while audio plays (still bars under reduced
/// motion or when paused).
class SoundWave extends StatefulWidget {
  const SoundWave({super.key, required this.playing, required this.color});

  final bool playing;
  final Color color;

  @override
  State<SoundWave> createState() => _SoundWaveState();
}

class _SoundWaveState extends State<SoundWave>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: AppDurations.soundWave,
  );

  void _sync() {
    final run = widget.playing && !Motion.of(context).reduced;
    if (run && !_c.isAnimating) {
      _c.repeat();
    } else if (!run && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SoundWave old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) => SizedBox(
        height: PlayerMetrics.waveHeight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 4; i++)
              Container(
                width: PlayerMetrics.waveBar,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                height:
                    PlayerMetrics.waveHeight *
                    (widget.playing && _c.isAnimating
                        ? 0.3 +
                              0.7 *
                                  (0.5 +
                                          0.5 *
                                              math.sin(
                                                2 * math.pi * _c.value +
                                                    i * 1.7,
                                              ))
                                      .abs()
                        : const [0.45, 0.8, 0.6, 0.35][i]),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// A chapter's number on a warm tile ("२").
class ChapterNumeral extends StatelessWidget {
  const ChapterNumeral({super.key, required this.chapter, required this.size});

  final int chapter;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final p = PremiumColors.of(context);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [p.cardTop, p.cardBottom],
          ),
          border: Border.all(color: p.gold.withValues(alpha: 0.35)),
        ),
        child: Text(
          devanagariNumber(chapter),
          textScaler: TextScaler.noScaling,
          style: ReadingStyles(c, 1).sanskrit.copyWith(
            fontSize: size * 0.52,
            height: 1.1,
            color: c.accentText,
          ),
        ),
      ),
    );
  }
}

/// Floats above the nav pills on every tab while something is loaded.
/// The mini player's two lines, shared with the native docked player.
({String title, String subtitle}) miniPlayerText(AudioUiState s) {
  final chapter = s.chapter ?? 1;
  if (s.kind == AudioKind.summary) {
    return (title: 'Chapter $chapter · Summary', subtitle: 'Chapter summary');
  }
  final from = s.playlist?.title ?? 'Chapter $chapter';
  return (
    title: '$from · ${s.track?.label ?? ''}',
    subtitle:
        '${s.track?.phase.label ?? ''}${s.mode != PlayMode.withTranslation
            ? ''
            : s.track?.phase == AudioPhase.sanskrit
            ? ' · then translation'
            : ''}',
  );
}

/// Opens what the mini player is playing: the player, or the summary.
void openNowPlaying(BuildContext context, AudioUiState s) {
  if (s.kind == AudioKind.summary) {
    context.push('/gita/summary/${s.chapter ?? 1}');
  } else {
    openPlayer(context);
  }
}

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    final s = ref.watch(audioControllerProvider);
    final audio = ref.read(audioControllerProvider.notifier);
    final chapter = s.chapter ?? 1;
    final (:title, :subtitle) = miniPlayerText(s);
    // Like the nav pills it sits on, its labels grow to 1.3x at most.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Dismissible(
        key: const ValueKey('mini-player'),
        direction: DismissDirection.down,
        onDismissed: (_) => audio.stop(),
        child: Semantics(
          container: true,
          label: 'Now playing: $title',
          child: Container(
            height: PlayerMetrics.miniHeight,
            margin: const EdgeInsets.symmetric(horizontal: Space.s16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(color: c.hairline),
              boxShadow: Elevation.soft(c),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => openNowPlaying(context, s),
                    child: Padding(
                      padding: const EdgeInsets.only(left: Space.s12),
                      child: Row(
                        children: [
                          ChapterNumeral(
                            chapter: chapter,
                            size: PlayerMetrics.miniTile,
                          ),
                          const SizedBox(width: Space.s12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ui.label(size: 14),
                                ),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ui.body(size: 12),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: s.playing ? 'Pause' : 'Play',
                            onPressed: audio.toggle,
                            icon: Icon(
                              s.playing ? LucideIcons.pause : LucideIcons.play,
                              color: c.textPrimary,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close player',
                            onPressed: audio.stop,
                            icon: Icon(
                              LucideIcons.x,
                              size: IconSizes.small,
                              color: c.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                LinearProgressIndicator(
                  value: s.progress,
                  minHeight: PlayerMetrics.progressLine,
                  color: c.accent,
                  backgroundColor: c.hairline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The two colours of a chapter's placeholder cover.
List<Color> chapterArtColors(int chapter) =>
    ListenArtColors.gradients[(chapter - 1) % ListenArtColors.gradients.length];

/// "Chapter 2", or "अध्याय २" when reading in Hindi.
String chapterLabel(int chapter, String lang) =>
    lang == 'hi' ? 'अध्याय ${devanagariNumber(chapter)}' : 'Chapter $chapter';

/// Chapter names in Hindi take the app's Devanagari face, with room for
/// its marks above and below.
TextStyle chapterNameStyle(TextStyle s, String lang) =>
    lang == 'hi' ? s.copyWith(fontFamily: Fonts.devanagari, height: 1.4) : s;

/// The owner's cover for a chapter (made by tool/build_chapter_art.sh).
String chapterArtPath(int chapter) =>
    'assets/chapter_art/ch${chapter.toString().padLeft(2, '0')}.jpg';

/// A chapter's cover picture, filling its box. The warm gradient shows
/// while it loads, and with the chapter numeral if the picture is missing.
class ChapterCover extends StatelessWidget {
  const ChapterCover({
    super.key,
    required this.chapter,
    required this.numeralSize,
  });

  final int chapter;
  final double numeralSize;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: chapterArtColors(chapter),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, box) => Image.asset(
            chapterArtPath(chapter),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            // Decode only as large as it is drawn (square art: the longer side).
            cacheWidth: box.biggest.isFinite
                ? (math.max(box.maxWidth, box.maxHeight) * dpr).round()
                : null,
            errorBuilder: (context, _, _) => Center(
              child: Text(
                devanagariNumber(chapter),
                textScaler: TextScaler.noScaling,
                style: ReadingStyles(c, 1).sanskrit.copyWith(
                  fontSize: numeralSize,
                  height: 1,
                  color: ListenArtColors.watermark,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A rounded card on a chapter's cover, darkened top and bottom so the
/// white text on it always reads.
class ChapterArt extends StatelessWidget {
  const ChapterArt({
    super.key,
    required this.chapter,
    required this.radius,
    required this.numeralSize,
    required this.child,
  });

  final int chapter;
  final double radius;
  final double numeralSize;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: Elevation.soft(c),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ChapterCover(chapter: chapter, numeralSize: numeralSize),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.4, 0.55, 1],
                  colors: [
                    ListenArtColors.scrim,
                    Colors.transparent,
                    Colors.transparent,
                    ListenArtColors.scrimStrong,
                  ],
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
