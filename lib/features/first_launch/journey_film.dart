import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design/motion.dart';
import '../../core/design/tokens.dart';
import 'kurukshetra_journey.dart';

/// The journey as film (PRD_v13 revision 3): a generated 3D video, cut into
/// frames by `tool/make_journey_frames.sh`, scrubbed by the scroll like a
/// camera move. Beats 0 to 3 run through the frames; from beat 3 on the last
/// frame holds (Krishna with the conch, above the paper panels).
///
/// Until the frames are bundled (`assets/journey/frame_NNN.jpg`), it shows
/// the scene painted in code instead, so first launch always works.
///
/// Frames are decoded on demand around the current one and few are kept,
/// so memory stays small however long the film is.
class JourneyFilm extends StatefulWidget {
  const JourneyFilm({super.key, required this.progress});

  final ValueListenable<double> progress;

  /// Where the frames live, and the beat at which the film ends.
  static const folder = 'assets/journey/';
  static const endBeat = 3.0;

  /// Where the film sits on a screen of [size]: the whole 16:9 frame,
  /// never cropped, as wide as the screen (up to [CinemaTokens.frameShare]
  /// of its height), centred, below the top bar. Tall phones get more
  /// ambience below it; tablets and landscape get a larger, centred frame.
  static Rect frameRect(Size size, EdgeInsets padding) {
    final top = padding.top + Touch.minTarget;
    final maxH = math.max(
      0.0,
      math.min(size.height * CinemaTokens.frameShare, size.height - top),
    );
    var w = size.width - padding.horizontal;
    var h = w / CinemaTokens.filmAspect;
    if (h > maxH) {
      h = maxH;
      w = h * CinemaTokens.filmAspect;
    }
    return Rect.fromLTWH((size.width - w) / 2, top, w, h);
  }

  /// The film's place at beat position [p]: centred with its words for the
  /// story (beats 0 to 3), gliding up to the top as the panels rise (3 to
  /// 4), so tall screens are balanced and panels always fit below it.
  static Rect frameRectAt(Size size, EdgeInsets padding, double p) {
    final top = frameRect(size, padding);
    final centredTop = math.max(
      top.top,
      (size.height - top.height - CinemaTokens.storyBlock) / 2,
    );
    final centred = top.shift(Offset(0, centredTop - top.top));
    final rise = Curves.easeInOutCubic.transform((p - endBeat).clamp(0.0, 1.0));
    return Rect.lerp(centred, top, rise)!;
  }

  /// The bundled frames, in order (empty until the owner's film is added).
  static Future<List<String>> frames(AssetBundle bundle) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(bundle);
      return manifest
          .listAssets()
          .where((a) => a.startsWith('${folder}frame_') && a.endsWith('.jpg'))
          .toList()
        ..sort();
    } catch (e) {
      debugPrint('Journey frames unavailable: $e');
      return const [];
    }
  }

  @override
  State<JourneyFilm> createState() => _JourneyFilmState();
}

class _JourneyFilmState extends State<JourneyFilm> {
  /// How many decoded frames to keep, and how far ahead to decode.
  static const _keep = 14;
  static const _ahead = 5;

  List<String>? _paths;
  final _cache = <int, ui.Image>{};
  final _loading = <int>{};
  final _shown = ValueNotifier<ui.Image?>(null);
  int _target = 0;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    widget.progress.addListener(_onProgress);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = Motion.of(context).reduced;
  }

  Future<void> _load() async {
    final paths = await JourneyFilm.frames(rootBundle);
    if (!mounted) return;
    setState(() => _paths = paths);
    if (paths.isNotEmpty) _onProgress();
  }

  int _indexFor(double p) {
    final n = _paths!.length;
    // Reduced motion: whole beats only (no scrubbing camera).
    final beat = _reduced ? p.roundToDouble() : p;
    final t = (beat / JourneyFilm.endBeat).clamp(0.0, 1.0);
    return (t * (n - 1)).round();
  }

  void _onProgress() {
    final paths = _paths;
    if (paths == null || paths.isEmpty) return;
    final i = _indexFor(widget.progress.value);
    final forward = i >= _target;
    _target = i;
    // The frame itself first, then the ones the scroll is heading into.
    _decode(i);
    for (var k = 1; k <= _ahead; k++) {
      _decode(forward ? i + k : i - k);
      _decode(forward ? i - 1 : i + 1);
    }
    _show();
  }

  /// Shows the wanted frame, or the nearest one already decoded.
  void _show() {
    if (_cache.isEmpty) return;
    var best = _cache.keys.first;
    for (final k in _cache.keys) {
      if ((k - _target).abs() < (best - _target).abs()) best = k;
    }
    _shown.value = _cache[best];
  }

  void _decode(int i) {
    final paths = _paths!;
    if (i < 0 || i >= paths.length) return;
    if (_cache.containsKey(i) || _loading.contains(i)) return;
    _loading.add(i);
    unawaited(() async {
      try {
        final data = await rootBundle.load(paths[i]);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        codec.dispose();
        if (!mounted) {
          frame.image.dispose();
          return;
        }
        _cache[i] = frame.image;
        _evict();
        _show();
      } catch (e) {
        debugPrint('Journey frame $i failed: $e');
      } finally {
        _loading.remove(i);
      }
    }());
  }

  /// Keeps the frames nearest the current one.
  void _evict() {
    if (_cache.length <= _keep) return;
    // Farthest first; never the frame on screen.
    final far = _cache.keys.where((k) => _cache[k] != _shown.value).toList()
      ..sort((a, b) => (b - _target).abs().compareTo((a - _target).abs()));
    for (final k in far.take(_cache.length - _keep)) {
      _cache.remove(k)!.dispose();
    }
  }

  @override
  void dispose() {
    widget.progress.removeListener(_onProgress);
    for (final img in _cache.values) {
      img.dispose();
    }
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paths = _paths;
    // No film (or still looking for it): the scene painted in code.
    if (paths == null || paths.isEmpty) {
      return KurukshetraJourney(progress: widget.progress);
    }
    return ExcludeSemantics(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, c) {
            final size = c.biggest;
            final padding = MediaQuery.paddingOf(context);
            return ListenableBuilder(
              listenable: Listenable.merge([_shown, widget.progress]),
              builder: (context, _) {
                final image = _shown.value;
                if (image == null) return const SizedBox.expand();
                final p = _reduced
                    ? widget.progress.value.roundToDouble()
                    : widget.progress.value;
                final rect = JourneyFilm.frameRectAt(size, padding, p);
                final inset = rect.width < size.width - 1;
                return Stack(
                  children: [
                    // Ambience: the same frame, soft and dark, filling the
                    // whole screen whatever its shape.
                    Positioned.fill(
                      child: ImageFiltered(
                        imageFilter: ui.ImageFilter.blur(
                          sigmaX: CinemaTokens.ambientBlur,
                          sigmaY: CinemaTokens.ambientBlur,
                        ),
                        child: RawImage(
                          image: image,
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.low,
                        ),
                      ),
                    ),
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              JourneyTokens.ambientTop,
                              JourneyTokens.ambientBottom,
                            ],
                          ),
                        ),
                      ),
                    ),
                    // The film itself: the whole frame, never cropped.
                    Positioned.fromRect(
                      rect: rect,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            inset ? Radii.card : 0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: JourneyTokens.sunGlow.withValues(
                                alpha: 0.22,
                              ),
                              blurRadius: Space.s32,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            inset ? Radii.card : 0,
                          ),
                          child: RawImage(
                            image: image,
                            fit: BoxFit.cover,
                            width: rect.width,
                            height: rect.height,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
