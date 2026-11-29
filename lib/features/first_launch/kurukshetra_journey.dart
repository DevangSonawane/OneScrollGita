import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/design/motion.dart';
import '../../core/design/tokens.dart';

/// The first-launch journey (PRD_v13 revision 2): Kurukshetra painted in
/// code, original art, no image files. [progress] is the beat position
/// (0 = far away before dawn, 3 = Krishna with the conch, 4+ = the close
/// shot held above the paper panels), fractional while the user scrolls.
///
/// Filmic, not flat: the figures are backlit by the rising sun (deep
/// shadow with glowing edges), with depth of field, haze, lit clouds, sun
/// bloom and rays, lens flare, bokeh dust, film grain and a colour grade.
///
/// Decoration only: hidden from screen readers, and no reading text is
/// ever drawn on it.
class KurukshetraJourney extends StatefulWidget {
  const KurukshetraJourney({super.key, required this.progress});

  final ValueListenable<double> progress;

  @override
  State<KurukshetraJourney> createState() => _KurukshetraJourneyState();
}

class _KurukshetraJourneyState extends State<KurukshetraJourney>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _clock = ValueNotifier<double>(0);
  Duration _last = Duration.zero;
  bool _reduced = false;
  ui.Image? _grain;

  @override
  void initState() {
    super.initState();
    _makeGrain();
  }

  /// A small tile of film grain, made once (fixed seed).
  void _makeGrain() {
    const n = 128;
    final rng = math.Random(4);
    final px = Uint8List(n * n * 4);
    for (var i = 0; i < n * n; i++) {
      final v = 96 + rng.nextInt(64);
      px
        ..[i * 4] = v
        ..[i * 4 + 1] = v
        ..[i * 4 + 2] = v
        ..[i * 4 + 3] = 255;
    }
    ui.decodeImageFromPixels(px, n, n, ui.PixelFormat.rgba8888, (img) {
      if (mounted) {
        setState(() => _grain = img);
      } else {
        img.dispose();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = Motion.of(context).reduced;
    if (_reduced) {
      if (_ticker.isActive) _ticker.stop();
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    _clock.value += (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    _grain?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: JourneyPainter(
            progress: widget.progress,
            clock: _clock,
            reduced: _reduced,
            grain: _grain,
          ),
        ),
      ),
    ),
  );
}

/// A beat held still: reduced motion, and the sign-up page's backdrop.
class JourneyStill implements ValueListenable<double> {
  const JourneyStill(this.value);

  @override
  final double value;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}

/// Where the camera looks for a beat: the world point at the centre of the
/// screen and the zoom (1 = the whole field).
class _Shot {
  const _Shot(this.x, this.y, this.zoom);

  final double x;
  final double y;
  final double zoom;
}

/// One soldier in an army row (fixed seeds: every frame is the same).
class _Soldier {
  const _Soldier(this.x, this.size, this.banner, this.shield, this.phase);

  final double x;
  final double size;
  final bool banner;
  final bool shield;
  final double phase;
}

class _Row {
  const _Row(this.y, this.size, this.depth, this.soldiers, this.near);

  final double y;
  final double size;

  /// Parallax: how fast this row zooms with the camera (1 = the chariot).
  final double depth;
  final List<_Soldier> soldiers;

  /// 0 for the far rows (hazy) to 1 for the near ones (dark).
  final double near;
}

class JourneyPainter extends CustomPainter {
  JourneyPainter({
    required this.progress,
    required this.clock,
    required this.reduced,
    this.grain,
  }) : super(repaint: Listenable.merge([progress, clock]));

  final ValueListenable<double> progress;
  final ValueListenable<double> clock;
  final bool reduced;
  final ui.Image? grain;

  /// The world shown across the screen width at zoom 1.
  static const _worldWidth = 400.0;

  /// The chariot stands here (its wheel's foot).
  static const _chariot = Offset(18, 40);

  /// The sun's light comes from behind, a little up and to the left, so
  /// lit edges sit up and left of each shape.
  static const _toSun = Offset(-0.2, -0.28);

  static const _shots = [
    _Shot(0, -96, 1), // far: the plain before dawn
    _Shot(0, -8, 2.2), // moving in: the armies part
    _Shot(9, 12, 4.2), // the chariot: Krishna teaching
    _Shot(20, 0, 9.5), // close on Krishna and the conch
    _Shot(21, 24, 7.6), // held above the paper panels
  ];

  static final _rows = _buildRows();

  static List<_Row> _buildRows() {
    const specs = [
      // y, size, depth, near
      (5.0, 3.6, 0.5, 0.0),
      (11.0, 5.0, 0.65, 0.2),
      (21.0, 7.0, 0.82, 0.45),
      (58.0, 11.0, 1.15, 0.75),
      (88.0, 16.0, 1.4, 0.9),
      (150.0, 30.0, 1.9, 1.0),
    ];
    final rows = <_Row>[];
    for (var r = 0; r < specs.length; r++) {
      final (y, size, depth, near) = specs[r];
      final rng = math.Random(9001 + r * 37);
      final soldiers = <_Soldier>[];
      // The nearest rows leave the middle open, so the chariot is seen.
      final open = 70.0 + r * 12;
      for (final side in [-1.0, 1.0]) {
        var x = open + rng.nextDouble() * size;
        while (x < 520) {
          soldiers.add(
            _Soldier(
              side * x,
              size * (0.85 + rng.nextDouble() * 0.3),
              rng.nextDouble() < 0.14,
              rng.nextDouble() < 0.35,
              rng.nextDouble() * math.pi * 2,
            ),
          );
          x += size * (0.7 + rng.nextDouble() * 0.5);
        }
      }
      rows.add(_Row(y, size, depth, soldiers, near));
    }
    return rows;
  }

  static double _ease(double t) => Curves.easeInOutCubic.transform(t);

  static double _smooth(double a, double b, double p) =>
      _ease(((p - a) / (b - a)).clamp(0.0, 1.0));

  _Shot _camera(double p) {
    final c = p.clamp(0.0, _shots.length - 1.0);
    final i = c.floor().clamp(0, _shots.length - 2);
    final t = _ease(c - i);
    final a = _shots[i];
    final b = _shots[i + 1];
    return _Shot(
      lerpDouble(a.x, b.x, t)!,
      lerpDouble(a.y, b.y, t)!,
      // Zoom moves in log space, so each push feels even.
      math.exp(lerpDouble(math.log(a.zoom), math.log(b.zoom), t)!),
    );
  }

  /// A backlit shape: a soft glow of sunlight around its edge, a thin hot
  /// rim where the light grazes it, then the shadow body, warmer at the
  /// top where light wraps round.
  void _lit(
    Canvas canvas,
    Path shape,
    double light, {
    Color body = JourneyTokens.silhouette,
    double glow = 0.7,
  }) {
    if (light > 0) {
      canvas
        ..drawPath(
          shape.shift(_toSun * 1.4),
          Paint()
            ..color = JourneyTokens.rim.withValues(alpha: 0.55 * light)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, glow),
        )
        ..drawPath(
          shape.shift(_toSun * 0.7),
          Paint()..color = JourneyTokens.rimHot.withValues(alpha: light),
        );
    }
    final b = shape.getBounds();
    canvas.drawPath(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(body, JourneyTokens.lightWrap, 0.55 * light)!,
            body,
            JourneyTokens.silhouetteDeep,
          ],
          stops: const [0, 0.35, 1],
        ).createShader(b),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Reduced motion: each beat is a still frame (the screen cross-fades).
    final p = reduced ? progress.value.roundToDouble() : progress.value;
    final time = reduced ? 0.0 : clock.value;
    final cam = _camera(p);
    final dawn = _smooth(0, 2.6, p);
    final base = size.width / _worldWidth;
    final close = _smooth(1.2, 2.8, p);

    Offset toScreen(Offset w, double depth) {
      final z = 1 + (cam.zoom - 1) * depth;
      final pan = depth.clamp(0.0, 1.0);
      return Offset(
        size.width / 2 + (w.dx - cam.x * pan) * base * z,
        size.height / 2 + (w.dy - cam.y * pan) * base * z,
      );
    }

    // A layer at [depth] zooms 1 + (zoom - 1) * depth around the focus.
    // Depth of field: layers far from the chariot's plane go soft when the
    // camera is close.
    void layer(double depth, void Function() draw, {double extraBlur = 0}) {
      final dof = (depth - 1).abs() * (1.5 + 5.5 * close);
      final blur = reduced ? 0.0 : math.min(dof, 9.0) + extraBlur;
      if (blur > 0.4) {
        canvas.saveLayer(
          Offset.zero & size,
          Paint()
            ..imageFilter = ui.ImageFilter.blur(
              sigmaX: blur,
              sigmaY: blur,
              tileMode: TileMode.decal,
            ),
        );
      }
      final z = 1 + (cam.zoom - 1) * depth;
      final pan = depth.clamp(0.0, 1.0);
      canvas
        ..save()
        ..translate(size.width / 2, size.height / 2)
        ..scale(base * z)
        ..translate(-cam.x * pan, -cam.y * pan);
      draw();
      canvas.restore();
      if (blur > 0.4) canvas.restore();
    }

    final sun = Offset(14, lerpDouble(12, -60, _smooth(0.3, 3, p))!);

    _sky(canvas, size, dawn);
    _stars(canvas, size, dawn, time);
    layer(0.05, () => _clouds(canvas, dawn, time));
    layer(0.04, () => _sun(canvas, sun, dawn, time));
    layer(0.12, () => _hills(canvas, dawn));
    layer(0.3, () => _ground(canvas, dawn));

    // The armies part as the camera moves in.
    final part = 70 * _smooth(0.2, 2.2, p);
    for (final row in _rows.where((r) => r.y < _chariot.dy)) {
      layer(row.depth, () => _army(canvas, row, part, time, dawn));
    }
    layer(0.9, () => _mist(canvas, dawn, p, time));
    layer(1, () => _chariotScene(canvas, p, time, dawn));
    for (final row in _rows.where((r) => r.y >= _chariot.dy)) {
      layer(row.depth, () => _army(canvas, row, part, time, dawn));
    }
    layer(2.4, () => _grass(canvas, time, dawn), extraBlur: 1.5);

    _flare(canvas, size, toScreen(sun, 0.04), dawn);
    _bokeh(canvas, size, time, dawn);
    _grade(canvas, size, dawn);
    _vignette(canvas, size);
    _grainOver(canvas, size, time);
  }

  void _sky(Canvas canvas, Size size, double dawn) {
    Color mix(Color a, Color b) => Color.lerp(a, b, dawn)!;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            mix(JourneyTokens.nightTop, JourneyTokens.dawnTop),
            mix(JourneyTokens.nightMid, JourneyTokens.dawnMid),
            mix(JourneyTokens.nightLow, JourneyTokens.dawnLow),
          ],
          stops: const [0, 0.5, 0.78],
        ).createShader(Offset.zero & size),
    );
  }

  void _stars(Canvas canvas, Size size, double dawn, double time) {
    final fade = 1 - _ease(dawn.clamp(0.0, 1.0));
    if (fade <= 0) return;
    final rng = math.Random(7);
    final paint = Paint();
    for (var i = 0; i < 90; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height * 0.5;
      final r = 0.3 + rng.nextDouble() * rng.nextDouble() * 1.3;
      final tw = 0.6 + 0.4 * math.sin(time * 1.4 + i);
      paint.color = JourneyTokens.star.withValues(
        alpha: fade * tw * (1 - y / (size.height * 0.55)),
      );
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  /// Long, soft clouds, dark at night, lit gold and rose from below at dawn.
  void _clouds(Canvas canvas, double dawn, double time) {
    final rng = math.Random(31);
    for (var i = 0; i < 9; i++) {
      final y = -60 - rng.nextDouble() * 220;
      final x = -500 + rng.nextDouble() * 1000 + time * (1 + i % 3);
      final w = 160 + rng.nextDouble() * 260;
      final h = 10 + rng.nextDouble() * 18;
      final c = Offset((x + 600) % 1200 - 600, y);
      final lit = Color.lerp(
        JourneyTokens.cloudNight,
        y > -150 ? JourneyTokens.cloudGold : JourneyTokens.cloudRose,
        dawn,
      )!;
      canvas
        ..drawOval(
          Rect.fromCenter(center: c, width: w, height: h),
          Paint()
            ..color = lit.withValues(alpha: 0.55)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.45),
        )
        // The lit underside.
        ..drawOval(
          Rect.fromCenter(
            center: c.translate(0, h * 0.25),
            width: w * 0.8,
            height: h * 0.35,
          ),
          Paint()
            ..color = JourneyTokens.sunCore.withValues(alpha: 0.35 * dawn)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.3),
        );
    }
  }

  void _sun(Canvas canvas, Offset c, double dawn, double time) {
    final glow = 0.2 + 0.8 * dawn;
    // Wide bloom.
    canvas.drawCircle(
      c,
      320,
      Paint()
        ..shader = RadialGradient(
          colors: [
            JourneyTokens.sunGlow.withValues(alpha: 0.65 * glow),
            JourneyTokens.sunGlow.withValues(alpha: 0.12 * glow),
            JourneyTokens.sunGlow.withValues(alpha: 0),
          ],
          stops: const [0, 0.35, 1],
        ).createShader(Rect.fromCircle(center: c, radius: 320)),
    );
    // Soft god rays.
    for (var i = 0; i < 11; i++) {
      final a = i * math.pi * 2 / 11 + time * 0.015 + 0.2;
      final spread = 0.035 + 0.02 * math.sin(time * 0.25 + i * 1.7);
      final len = 380.0 + 80 * math.sin(i * 2.3);
      final ray = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(
          c.dx + math.cos(a - spread) * len,
          c.dy + math.sin(a - spread) * len,
        )
        ..lineTo(
          c.dx + math.cos(a + spread) * len,
          c.dy + math.sin(a + spread) * len,
        )
        ..close();
      canvas.drawPath(
        ray,
        Paint()
          ..blendMode = BlendMode.screen
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
          ..shader = RadialGradient(
            colors: [
              JourneyTokens.sunCore.withValues(alpha: 0.22 * dawn),
              JourneyTokens.sunCore.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: len)),
      );
    }
    // The disc, with a soft edge.
    canvas
      ..drawCircle(
        c,
        26,
        Paint()
          ..color = JourneyTokens.sunCore.withValues(alpha: 0.6 * glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      )
      ..drawCircle(
        c,
        20,
        Paint()..color = JourneyTokens.sunWhite.withValues(alpha: glow),
      );
  }

  void _hills(Canvas canvas, double dawn) {
    final color = Color.lerp(
      JourneyTokens.hillNight,
      JourneyTokens.hillDawn,
      dawn,
    )!;
    for (final (lift, k, shade) in [
      (22.0, 1.3, 0.0),
      (16.0, 1.0, 0.25),
      (8.0, 0.6, 0.5),
    ]) {
      final hill = Path()..moveTo(-1600, 4);
      for (var x = -1600.0; x <= 1600; x += 24) {
        hill.lineTo(
          x,
          -lift * k -
              lift * 0.6 * math.sin(x / (110 * k + 40)) -
              lift * 0.3 * math.sin(x / 37) -
              lift * 0.08 * math.sin(x / 7.3),
        );
      }
      hill
        ..lineTo(1600, 40)
        ..lineTo(-1600, 40)
        ..close();
      canvas.drawPath(
        hill,
        Paint()..color = Color.lerp(color, JourneyTokens.groundFar, shade)!,
      );
    }
  }

  void _ground(Canvas canvas, double dawn) {
    const rect = Rect.fromLTRB(-5000, 0, 5000, 4000);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(JourneyTokens.groundFar, JourneyTokens.groundLit, dawn)!,
            Color.lerp(
              JourneyTokens.groundNear,
              JourneyTokens.groundMid,
              dawn,
            )!,
            JourneyTokens.groundNear,
          ],
          stops: const [0, 0.02, 0.07],
        ).createShader(rect),
    );
    // A sheen where the low sun skims the field.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(14, 6), width: 520, height: 26),
      Paint()
        ..color = JourneyTokens.sunGlow.withValues(alpha: 0.35 * dawn)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
  }

  /// Low mist and drifting dust over the field; the mist burns off as the
  /// sun rises, the dust stays.
  void _mist(Canvas canvas, double dawn, double p, double time) {
    final a = 0.55 * (1 - _smooth(0.8, 2.4, p));
    if (a > 0) {
      const rect = Rect.fromLTRB(-4000, -14, 4000, 46);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              JourneyTokens.haze.withValues(alpha: 0),
              JourneyTokens.haze.withValues(alpha: a),
              JourneyTokens.haze.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }
    final rng = math.Random(55);
    for (var i = 0; i < 14; i++) {
      final x = -300 + rng.nextDouble() * 600 + math.sin(time * 0.1 + i) * 8;
      final y = 14 + rng.nextDouble() * 40;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y),
          width: 40 + rng.nextDouble() * 80,
          height: 6 + rng.nextDouble() * 8,
        ),
        Paint()
          ..color = JourneyTokens.dustCloud.withValues(alpha: 0.18 + 0.2 * dawn)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
  }

  void _army(Canvas canvas, _Row row, double part, double time, double dawn) {
    final haze = (1 - row.near) * (1 - 0.35 * dawn);
    final body = Color.lerp(
      JourneyTokens.silhouette,
      JourneyTokens.haze,
      haze * 0.8,
    )!;
    final fill = Paint()..color = body;
    final spear = Paint()
      ..color = body
      ..strokeCap = StrokeCap.round
      ..strokeWidth = row.size * 0.05;
    final glow = Paint()
      ..color = JourneyTokens.rim.withValues(alpha: 0.5 * dawn * row.near)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, row.size * 0.05);
    for (final s in row.soldiers) {
      final x = s.x + s.x.sign * part * row.depth;
      final y = row.y;
      final h = s.size;
      // Shoulders, a helmeted head and a skirt; a shield on some.
      final soldier = Path()
        ..moveTo(x - h * 0.22, y)
        ..lineTo(x - h * 0.2, y - h * 0.38)
        ..quadraticBezierTo(
          x - h * 0.26,
          y - h * 0.72,
          x - h * 0.14,
          y - h * 0.8,
        )
        ..lineTo(x + h * 0.14, y - h * 0.8)
        ..quadraticBezierTo(
          x + h * 0.26,
          y - h * 0.72,
          x + h * 0.2,
          y - h * 0.38,
        )
        ..lineTo(x + h * 0.22, y)
        ..close()
        ..addOval(
          Rect.fromCircle(center: Offset(x, y - h * 0.93), radius: h * 0.13),
        )
        ..moveTo(x - h * 0.13, y - h * 0.98)
        ..lineTo(x, y - h * 1.18)
        ..lineTo(x + h * 0.13, y - h * 0.98)
        ..close();
      if (s.shield) {
        soldier.addOval(
          Rect.fromCenter(
            center: Offset(x - h * 0.22, y - h * 0.45),
            width: h * 0.38,
            height: h * 0.5,
          ),
        );
      }
      final top = Offset(x + h * 0.3, y - (s.banner ? 2.5 : 1.6) * h);
      canvas.drawLine(top, Offset(x + h * 0.3, y), spear);
      if (dawn > 0 && row.near > 0.4) {
        canvas.drawPath(soldier.shift(Offset(-h * 0.03, -h * 0.04)), glow);
      }
      canvas.drawPath(soldier, fill);
      // Spear tip.
      canvas.drawPath(
        Path()
          ..moveTo(top.dx - h * 0.05, top.dy + h * 0.12)
          ..lineTo(top.dx, top.dy - h * 0.08)
          ..lineTo(top.dx + h * 0.05, top.dy + h * 0.12)
          ..close(),
        fill,
      );
      if (s.banner) {
        final wave = math.sin(time * 2.2 + s.phase);
        final wave2 = math.sin(time * 2.2 + s.phase + 1.4);
        final flag = Path()
          ..moveTo(top.dx, top.dy + h * 0.1)
          ..cubicTo(
            top.dx + h * 0.35,
            top.dy + h * (0.02 + 0.1 * wave),
            top.dx + h * 0.7,
            top.dy + h * (0.2 + 0.1 * wave2),
            top.dx + h * 1.05,
            top.dy + h * (0.22 + 0.12 * wave2),
          )
          ..cubicTo(
            top.dx + h * 0.7,
            top.dy + h * (0.5 + 0.1 * wave2),
            top.dx + h * 0.35,
            top.dy + h * (0.45 + 0.1 * wave),
            top.dx,
            top.dy + h * 0.62,
          )
          ..close();
        final color = Color.lerp(
          s.phase > math.pi
              ? JourneyTokens.bannerSaffron
              : JourneyTokens.bannerCrimson,
          JourneyTokens.haze,
          haze * 0.8,
        )!;
        canvas.drawPath(
          flag,
          Paint()
            ..shader = LinearGradient(
              colors: [
                Color.lerp(color, JourneyTokens.silhouette, 0.45)!,
                color,
                Color.lerp(color, JourneyTokens.sunCore, 0.25 * dawn)!,
              ],
            ).createShader(flag.getBounds()),
        );
      }
    }
  }

  /// Tall grass right in front of the lens, out of focus.
  void _grass(Canvas canvas, double time, double dawn) {
    final rng = math.Random(77);
    final paint = Paint()..color = JourneyTokens.silhouetteDeep;
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 16; i++) {
        final x = side * (70 + rng.nextDouble() * 160);
        const y = 260.0;
        final h = 40 + rng.nextDouble() * 70;
        final lean =
            side * (6 + rng.nextDouble() * 14) + math.sin(time * 0.9 + i) * 2.5;
        final w = 1.4 + rng.nextDouble() * 1.6;
        canvas.drawPath(
          Path()
            ..moveTo(x - w, y)
            ..quadraticBezierTo(x - w * 0.4, y - h * 0.6, x + lean, y - h)
            ..quadraticBezierTo(x + w * 0.4, y - h * 0.6, x + w, y)
            ..close(),
          paint,
        );
      }
    }
  }

  void _chariotScene(Canvas canvas, double p, double time, double dawn) {
    final close = _smooth(1.4, 2.6, p);
    final conch = _smooth(2.35, 3, p) * (1 - _smooth(3.3, 3.95, p));
    final light = 0.4 + 0.6 * dawn;
    canvas
      ..save()
      ..translate(_chariot.dx, _chariot.dy);

    // From far away, a soft light on the chariot so the eye finds it.
    final beacon = 1 - _smooth(0.7, 1.9, p);
    if (beacon > 0) {
      const c = Offset(-14, -34);
      canvas.drawCircle(
        c,
        48,
        Paint()
          ..shader = RadialGradient(
            colors: [
              JourneyTokens.halo.withValues(alpha: 0.5 * beacon),
              JourneyTokens.halo.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: 48)),
      );
    }

    // Long shadows cast toward the viewer.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-8, 1.5), width: 92, height: 5),
      Paint()
        ..color = JourneyTokens.silhouetteDeep.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );

    // Krishna's light, warming as the user comes close.
    const head = Offset(-0.6, -45);
    if (close > 0) {
      canvas.drawCircle(
        head,
        16,
        Paint()
          ..shader = RadialGradient(
            colors: [
              JourneyTokens.halo.withValues(alpha: 0.9 * close),
              JourneyTokens.halo.withValues(alpha: 0.25 * close),
              JourneyTokens.halo.withValues(alpha: 0),
            ],
            stops: const [0, 0.4, 1],
          ).createShader(Rect.fromCircle(center: head, radius: 16)),
      );
    }

    // Two horses, the far one in deeper shadow, then the pole.
    _horse(
      canvas,
      const Offset(-40, -0.8),
      0.97,
      light * 0.55,
      time,
      1.1,
      body: JourneyTokens.silhouetteFar,
    );
    _horse(canvas, const Offset(-46, 0.6), 1.0, light, time, 0);
    _lit(
      canvas,
      Path()
        ..moveTo(-27, -17.2)
        ..quadraticBezierTo(-15, -18.6, -3, -18.4)
        ..lineTo(-3, -17.4)
        ..quadraticBezierTo(-15, -17.6, -27, -16.4)
        ..close(),
      light * 0.6,
      glow: 0.3,
    );

    _chariotBody(canvas, light, time);
    _arjuna(canvas, light, time);
    _krishna(canvas, light, conch, time);
    canvas.restore();
  }

  void _glint(Canvas canvas, Offset at, double r, double a) {
    if (a <= 0) return;
    canvas
      ..drawCircle(
        at,
        r * 3,
        Paint()
          ..color = JourneyTokens.rimHot.withValues(alpha: 0.35 * a)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.5),
      )
      ..drawCircle(
        at,
        r,
        Paint()..color = JourneyTokens.sunWhite.withValues(alpha: a),
      );
  }

  void _chariotBody(Canvas canvas, double light, double time) {
    // Wheel: rim, spokes and hub.
    const hub = Offset(14, -9);
    final wheel = Path()
      ..addOval(Rect.fromCircle(center: hub, radius: 9))
      ..addOval(Rect.fromCircle(center: hub, radius: 7.9))
      ..fillType = PathFillType.evenOdd;
    final spokes = Path();
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8;
      final d = Offset(math.cos(a), math.sin(a));
      final n = Offset(-d.dy, d.dx);
      spokes.addPolygon([
        hub + n * 0.28,
        hub + d * 8 + n * 0.16,
        hub + d * 8 - n * 0.16,
        hub - n * 0.28,
      ], true);
    }
    spokes.addOval(Rect.fromCircle(center: hub, radius: 1.6));
    _lit(canvas, wheel, light, glow: 0.4);
    _lit(canvas, spokes, light * 0.7, glow: 0.25);
    _glint(canvas, hub, 0.35, 0.8 * light);

    // The car: a curved, bow-fronted body on the axle.
    final car = Path()
      ..moveTo(-7, -21.6)
      ..quadraticBezierTo(-9.5, -27.5, -5.5, -29.5)
      ..quadraticBezierTo(-6.6, -26, -4.4, -22.4)
      ..lineTo(33, -22.4)
      ..quadraticBezierTo(34.6, -18, 31, -13.4)
      ..lineTo(-2, -13.4)
      ..quadraticBezierTo(-6, -16, -7, -21.6)
      ..close();
    _lit(canvas, car, light);
    // Carved gold bands and studs along the car.
    final gold = Paint()
      ..color = JourneyTokens.rim.withValues(alpha: 0.6 * light)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.28;
    canvas
      ..drawLine(const Offset(-4.4, -20.4), const Offset(32.6, -20.4), gold)
      ..drawLine(const Offset(-3.4, -15.6), const Offset(31.6, -15.6), gold);
    for (var x = -2.0; x < 32; x += 3.4) {
      canvas.drawCircle(
        Offset(x, -18),
        0.35,
        Paint()..color = JourneyTokens.rim.withValues(alpha: 0.5 * light),
      );
    }

    // Posts, a scalloped canopy with tassels, its finial and the flag.
    final frame = Path()
      ..addRect(const Rect.fromLTWH(-3.6, -63, 0.8, 41))
      ..addRect(const Rect.fromLTWH(30.2, -63, 0.8, 41));
    final canopy = Path()..moveTo(-7, -62);
    canopy.quadraticBezierTo(13.5, -76, 34, -62);
    for (var i = 0; i < 8; i++) {
      final x0 = 34 - i * 41 / 8;
      canopy.quadraticBezierTo(x0 - 2.6, -58.6, x0 - 5.1, -62);
    }
    canopy.close();
    frame
      ..addPath(canopy, Offset.zero)
      ..addOval(Rect.fromCircle(center: const Offset(13.5, -70.6), radius: 1.6))
      ..addRect(const Rect.fromLTWH(13.1, -92, 0.8, 22));
    for (var i = 0; i < 9; i++) {
      final x = -7 + i * 41 / 8;
      final sway = math.sin(time * 1.6 + i) * 0.3;
      frame
        ..addRect(Rect.fromLTWH(x - 0.1 + sway * 0.2, -62, 0.2, 2.4))
        ..addOval(
          Rect.fromCenter(
            center: Offset(x + sway, -59.2),
            width: 0.8,
            height: 1.3,
          ),
        );
    }
    _lit(canvas, frame, light);
    _glint(canvas, const Offset(13.2, -71.4), 0.4, light);
    final wave = math.sin(time * 2.4);
    final flag = Path()
      ..moveTo(13.9, -92)
      ..cubicTo(17, -92 + wave, 21, -90 + wave, 25, -89 + 1.6 * wave)
      ..cubicTo(21, -87.4 + wave, 17, -86 + wave, 13.9, -84.6)
      ..close();
    canvas.drawPath(
      flag,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(
              JourneyTokens.bannerSaffron,
              JourneyTokens.silhouette,
              0.4,
            )!,
            JourneyTokens.bannerSaffron,
            Color.lerp(
              JourneyTokens.bannerSaffron,
              JourneyTokens.sunCore,
              0.4,
            )!,
          ],
        ).createShader(flag.getBounds()),
    );
  }

  void _horse(
    Canvas canvas,
    Offset at,
    double s,
    double light,
    double time,
    double phase, {
    Color body = JourneyTokens.silhouette,
  }) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(s);
    final nod = math.sin(time * 1.5 + phase) * 0.5;
    final shape = Path()
      ..moveTo(-7, -22)
      ..cubicTo(-10, -26 + nod, -13, -31 + nod, -15.5, -33.2 + nod)
      ..lineTo(-15.9, -34.4 + nod)
      ..lineTo(-16.8, -33.4 + nod)
      ..cubicTo(-19, -32.6 + nod, -21, -30.4 + nod, -22.3, -28.4 + nod)
      ..quadraticBezierTo(-22.6, -26.9 + nod, -21, -26.8 + nod)
      ..cubicTo(-19.2, -27 + nod, -17.8, -27.5 + nod, -16.8, -28 + nod)
      ..cubicTo(-15, -25, -13.2, -21, -11.4, -17.6)
      ..quadraticBezierTo(-10.6, -14.2, -8, -13.3)
      ..cubicTo(-2, -12.2, 6, -12.2, 10.6, -13.3)
      ..cubicTo(14.2, -14.2, 16.3, -16.6, 15.7, -19.6)
      ..quadraticBezierTo(15.1, -22.5, 12, -22.7)
      ..cubicTo(6, -22.2, 0, -21.2, -7, -22)
      ..close();
    // Legs with knees and hocks, tapering to the hooves.
    for (final (x, fwd, hind) in [
      (-9.6, 1.2, false),
      (-6.6, 0.0, false),
      (9.0, 0.0, true),
      (12.4, -0.8, true),
    ]) {
      final knee = Offset(x + (hind ? 1.6 : 0.2) + fwd * 0.4, -7.6);
      final foot = Offset(x + fwd, -0.2);
      shape
        ..addPolygon([
          Offset(x - 1.2, -14),
          Offset(x + 1.2, -14),
          knee + const Offset(0.6, 0),
          knee - const Offset(0.6, 0),
        ], true)
        ..addPolygon([
          knee + const Offset(0.5, 0),
          knee - const Offset(0.5, 0),
          foot - const Offset(0.6, 0.4),
          foot + const Offset(0.8, -0.4),
        ], true);
    }
    _lit(canvas, shape, light, body: body, glow: 0.5);

    // Mane and tail in strands, moving in the wind.
    final strand = Paint()
      ..color = body
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 0.35;
    final hot = Paint()
      ..color = JourneyTokens.rimHot.withValues(alpha: 0.6 * light)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.18;
    for (var i = 0; i < 9; i++) {
      final t = i / 8;
      final root = Offset(
        lerpDouble(-8, -15, t)!,
        lerpDouble(-22.6, -32.8, t)! + nod * t,
      );
      final wind = math.sin(time * 2 + i + phase) * 0.6;
      final tip = root + Offset(2.6 + wind, 1.6 - t);
      final path = Path()
        ..moveTo(root.dx, root.dy)
        ..quadraticBezierTo(root.dx + 1.4, root.dy - 0.8, tip.dx, tip.dy);
      canvas
        ..drawPath(path.shift(_toSun * 0.5), hot)
        ..drawPath(path, strand);
    }
    for (var i = 0; i < 7; i++) {
      final swish = math.sin(time * 1.1 + phase + i * 0.3) * 1.4;
      final path = Path()
        ..moveTo(15.2, -20)
        ..cubicTo(
          18.5 + i * 0.2,
          -18,
          18.6 + swish + i * 0.25,
          -13,
          17.4 + swish + i * 0.35,
          -8.6 + i * 0.3,
        );
      canvas.drawPath(path, strand..strokeWidth = 0.5);
    }
    // Harness: a gold strap and a bell.
    canvas.drawPath(
      Path()
        ..moveTo(-11.6, -19)
        ..quadraticBezierTo(-9.4, -16.4, -6.8, -17.8),
      Paint()
        ..color = JourneyTokens.rim.withValues(alpha: 0.7 * light)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.35,
    );
    _glint(canvas, Offset(-9.8, -16.8 + nod * 0.2), 0.3, 0.7 * light);
    canvas.restore();
  }

  /// Arjuna: seated at the back, slumped, head bowed into his hand; his
  /// bow laid down and his quiver set aside.
  void _arjuna(Canvas canvas, double light, double time) {
    final figure = Path()
      // Legs: knees drawn up, feet on the floor.
      ..moveTo(26.4, -22.4)
      ..cubicTo(23, -22.6, 19.6, -23.2, 17.6, -26.6)
      ..quadraticBezierTo(16.2, -27.4, 15.4, -25.8)
      ..lineTo(14.8, -22.4)
      ..close()
      // Back, slumped forward, and an armoured shoulder.
      ..moveTo(27.6, -22.4)
      ..cubicTo(28.4, -27, 26.6, -31.6, 22.8, -33.6)
      ..quadraticBezierTo(21.6, -34.6, 20.2, -33.8)
      ..quadraticBezierTo(19.2, -32.6, 19.8, -31.2)
      ..cubicTo(20.6, -28.6, 21.4, -25.6, 21.8, -22.4)
      ..close()
      // Head bowed low: crown of the head toward Krishna.
      ..moveTo(21.4, -33.2)
      ..cubicTo(21.8, -35.6, 20.6, -37.2, 18.8, -37)
      ..cubicTo(17.2, -36.8, 16.4, -35.4, 16.8, -33.8)
      ..quadraticBezierTo(17.6, -32.2, 19.4, -31.8)
      ..close()
      // Hair falling forward, curls.
      ..moveTo(20.8, -36.4)
      ..cubicTo(22.6, -35.2, 22.8, -33, 22.2, -31.4)
      ..lineTo(21.2, -32.6)
      ..close()
      // Small crown, tipped forward with the head.
      ..moveTo(17.4, -36.6)
      ..quadraticBezierTo(17.8, -39.6, 19.8, -39.4)
      ..quadraticBezierTo(21.4, -38.8, 21, -36.8)
      ..close()
      // The arm: elbow on the knee, hand to the forehead.
      ..moveTo(21.6, -31.6)
      ..lineTo(17.8, -27)
      ..lineTo(16.9, -27.8)
      ..lineTo(16.8, -33.2)
      ..lineTo(17.9, -33.2)
      ..lineTo(18.6, -28.4)
      ..lineTo(20.8, -32.4)
      ..close()
      // The quiver with arrows, leaning at the back.
      ..addPolygon(const [
        Offset(29.4, -33),
        Offset(30.8, -32.6),
        Offset(31.6, -22.4),
        Offset(30.2, -22.4),
      ], true);
    for (var i = 0; i < 4; i++) {
      final x = 29.6 + i * 0.35;
      figure.addPolygon([
        Offset(x, -33),
        Offset(x - 0.6, -35.6 - i * 0.2),
        Offset(x - 0.1, -35.8 - i * 0.2),
        Offset(x + 0.25, -33),
      ], true);
    }
    _lit(canvas, figure, light);
    _glint(canvas, const Offset(19.2, -39.2), 0.25, 0.7 * light);
    // The bow, laid down along the floor of the car, with its string.
    final bow = Path()
      ..moveTo(1.6, -22.6)
      ..quadraticBezierTo(4, -24, 6, -23.4)
      ..quadraticBezierTo(14, -26.8, 22, -23.4)
      ..quadraticBezierTo(24, -24, 26.6, -22.6);
    canvas
      ..drawPath(
        bow.shift(_toSun * 0.6),
        Paint()
          ..color = JourneyTokens.rimHot.withValues(alpha: 0.8 * light)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5,
      )
      ..drawPath(
        bow,
        Paint()
          ..color = JourneyTokens.silhouette
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7,
      )
      ..drawLine(
        const Offset(1.6, -22.6),
        const Offset(26.6, -22.6),
        Paint()
          ..color = JourneyTokens.rim.withValues(alpha: 0.5 * light)
          ..strokeWidth = 0.08,
      );
  }

  /// A ribbon of cloth lifting in the wind from [root], toward [dir].
  Path _ribbon(Offset root, Offset dir, double width, double time, double ph) {
    const n = 14;
    final left = <Offset>[];
    final right = <Offset>[];
    final len = dir.distance;
    final u = dir / len;
    final nrm = Offset(-u.dy, u.dx);
    for (var i = 0; i <= n; i++) {
      final s = i / n;
      final wave = math.sin(time * 2.1 + ph - s * 4.2) * 0.9 * s * len * 0.12;
      final c = root + u * (s * len) + nrm * wave;
      final w = width * (1 - s * 0.65);
      left.add(c + nrm * w);
      right.add(c - nrm * w);
    }
    return Path()..addPolygon([...left, ...right.reversed], true);
  }

  /// Krishna: standing at the front, turned to Arjuna in profile, tall
  /// crown and peacock feather, scarf lifting in the wind, one hand raised
  /// in teaching; on the conch beat he lifts the conch to his lips.
  void _krishna(Canvas canvas, double light, double conch, double t) {
    final figure = Path()
      // Dhoti: falls in a soft flare to the feet.
      ..moveTo(-3.9, -31.4)
      ..cubicTo(-4.4, -27, -5.6, -24, -6.4, -22.4)
      ..lineTo(4, -22.4)
      ..cubicTo(3, -24.6, 2.2, -28, 1.9, -31.4)
      ..close()
      // Torso: back, shoulders and chest, turned toward Arjuna.
      ..moveTo(-3.9, -31.2)
      ..cubicTo(-4.7, -34, -5.4, -37.4, -4.6, -39.4)
      ..quadraticBezierTo(-3.6, -40.2, -2.4, -40.3)
      ..lineTo(-0.2, -40.3)
      ..quadraticBezierTo(1.9, -40.1, 2.9, -39.1)
      ..cubicTo(3.3, -37.4, 2.6, -35.6, 2.4, -34.6)
      ..cubicTo(2.3, -33.4, 2, -32.2, 1.9, -31.2)
      ..close()
      // Head in profile, facing Arjuna: nape, skull, brow, nose, lips, chin.
      ..moveTo(-3.2, -41.4)
      ..cubicTo(-4.1, -43.6, -3.6, -46.2, -1.6, -46.9)
      ..cubicTo(0.3, -47.4, 1.4, -46.4, 1.5, -45.2)
      ..lineTo(1.6, -44.6)
      ..lineTo(2.35, -43.7)
      ..lineTo(1.7, -43.45)
      ..lineTo(1.85, -43.05)
      ..lineTo(1.55, -42.85)
      ..lineTo(1.75, -42.45)
      ..quadraticBezierTo(1.3, -41.7, 0.3, -41.8)
      ..lineTo(0.0, -40.2)
      ..lineTo(-2.2, -40.2)
      ..close()
      // Long curls down the back, lifting a little in the wind.
      ..moveTo(-3.3, -45.4)
      ..cubicTo(
        -5.4,
        -44.2,
        -5.8 + math.sin(t * 1.7) * 0.3,
        -41,
        -5.2 + math.sin(t * 1.7) * 0.4,
        -38.2,
      )
      ..quadraticBezierTo(-4.6, -39.6, -3.6, -40.6)
      ..close()
      // Crown: a band, then a tall tapering mukut with side points.
      ..moveTo(-3.5, -46.3)
      ..lineTo(1.3, -46.7)
      ..lineTo(1.1, -47.6)
      ..cubicTo(0.6, -49.6, -0.2, -51.8, -1.0, -54)
      ..cubicTo(-1.8, -51.8, -2.8, -49.6, -3.3, -47.4)
      ..close()
      ..moveTo(-3.4, -47.2)
      ..lineTo(-4.4, -49.4)
      ..lineTo(-2.9, -48.4)
      ..close()
      ..moveTo(1.1, -47.4)
      ..lineTo(2.1, -49.6)
      ..lineTo(0.7, -48.6)
      ..close();

    // The reins arm, down toward the horses, with a bracelet.
    void limb(Offset a, Offset b, double wa, double wb) {
      final d = b - a;
      final n = Offset(-d.dy, d.dx) / d.distance;
      figure.addPolygon([a + n * wa, b + n * wb, b - n * wb, a - n * wa], true);
      figure.addOval(Rect.fromCircle(center: b, radius: wb));
    }

    limb(const Offset(-4, -38.8), const Offset(-8.4, -33.6), 0.85, 0.65);
    limb(const Offset(-8.4, -33.6), const Offset(-12, -31), 0.65, 0.5);

    // The teaching arm: hand raised, palm out; or the conch to the lips.
    final elbow = Offset.lerp(
      const Offset(5.6, -35.4),
      const Offset(4.6, -38.4),
      conch,
    )!;
    final hand = Offset.lerp(
      const Offset(6.4, -42.2),
      const Offset(2.3, -43.6),
      conch,
    )!;
    limb(const Offset(2.2, -38.6), elbow, 0.85, 0.65);
    limb(elbow, hand, 0.65, 0.55);
    // Fingers of the raised palm.
    if (conch < 0.5) {
      for (var i = 0; i < 4; i++) {
        final base = hand + Offset(-0.35 + i * 0.25, -0.4);
        figure.addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              base.dx - 0.1,
              base.dy - 1.1 + (i - 1.5).abs() * 0.2,
              0.22,
              1.1,
            ),
            const Radius.circular(0.1),
          ),
        );
      }
    }

    // The scarf (angavastram), lifting behind him in the wind.
    final scarf =
        _ribbon(
          const Offset(-4.2, -39.2),
          const Offset(-13, 6),
          0.8,
          t,
          0,
        )..addPath(
          _ribbon(const Offset(-3.6, -31.6), const Offset(-10, 4), 0.6, t, 1.6),
          Offset.zero,
        );
    // Sash ends at the waist.
    final sash = _ribbon(
      const Offset(-1, -31.4),
      const Offset(-2.2, 7),
      0.45,
      t * 0.6,
      0.8,
    );

    _lit(canvas, scarf, light, body: JourneyTokens.scarf, glow: 0.4);
    _lit(canvas, figure, light);
    _lit(canvas, sash, light, body: JourneyTokens.scarf, glow: 0.3);

    // Pleats of the dhoti catching the light.
    final pleat = Paint()
      ..color = JourneyTokens.rim.withValues(alpha: 0.28 * light)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.12;
    for (var i = 0; i < 4; i++) {
      final x = -2.6 + i * 1.2;
      canvas.drawPath(
        Path()
          ..moveTo(x, -31)
          ..quadraticBezierTo(x - 0.6, -26.6, x - 1.2 + i * 0.3, -22.6),
        pleat,
      );
    }

    // The garland (vaijayanti): a strand of small flowers across the chest.
    final garland = Path()
      ..moveTo(-3.4, -39.4)
      ..quadraticBezierTo(-0.9, -27.6, 1.9, -39.2);
    canvas.drawPath(
      garland,
      Paint()
        ..color = JourneyTokens.garland.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.32
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      garland.shift(_toSun * 0.25),
      Paint()
        ..color = JourneyTokens.rim.withValues(alpha: 0.35 * light)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.1,
    );

    // Jewels: the crown, the ear, the armlets and bracelets.
    _glint(canvas, const Offset(-1.6, -52.2), 0.16, 0.8 * light);
    _glint(canvas, elbow, 0.2, 0.7 * light);
    _glint(canvas, hand + const Offset(-0.4, 0.8), 0.18, 0.7 * light);

    // Reins.
    canvas.drawLine(
      const Offset(-12, -30.8),
      const Offset(-29, -22.4),
      Paint()
        ..color = JourneyTokens.rim.withValues(alpha: 0.35 * light)
        ..strokeWidth = 0.14,
    );

    _feather(canvas, light, t);

    if (conch > 0) {
      // The conch: a pale spiral shell held to the lips.
      final shell = Path()
        ..moveTo(hand.dx - 0.4, hand.dy - 0.6)
        ..cubicTo(
          hand.dx + 1.6,
          hand.dy - 2.6,
          hand.dx + 4.6,
          hand.dy - 1.8,
          hand.dx + 5.6,
          hand.dy - 0.2,
        )
        ..cubicTo(
          hand.dx + 4.4,
          hand.dy + 1.6,
          hand.dx + 1.6,
          hand.dy + 1.8,
          hand.dx - 0.4,
          hand.dy + 0.6,
        )
        ..close();
      canvas
        ..drawPath(
          shell,
          Paint()
            ..color = JourneyTokens.conch.withValues(alpha: 0.5 * conch)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8),
        )
        ..drawPath(
          shell,
          Paint()
            ..shader = LinearGradient(
              colors: [
                JourneyTokens.conch.withValues(alpha: conch),
                JourneyTokens.conchShade.withValues(alpha: conch),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(shell.getBounds()),
        );
      for (var i = 0; i < 3; i++) {
        canvas.drawArc(
          Rect.fromCircle(
            center: Offset(hand.dx + 1.4 + i * 1.1, hand.dy - 0.1),
            radius: 0.6,
          ),
          0.4,
          2.4,
          false,
          Paint()
            ..color = JourneyTokens.conchShade.withValues(alpha: 0.7 * conch)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.1,
        );
      }
      // Rings of light opening from the conch.
      final at = Offset(hand.dx + 5.6, hand.dy - 0.2);
      for (var i = 0; i < 4; i++) {
        final k = reduced ? 0.35 : ((t / 2.6) + i / 4) % 1;
        canvas.drawCircle(
          at,
          3 + 34 * k,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.5 * (1 - k) + 0.1
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.4)
            ..color = JourneyTokens.rimHot.withValues(
              alpha: 0.75 * conch * (1 - k),
            ),
        );
      }
    }
  }

  /// The peacock feather in Krishna's crown: a curved quill, fine barbs
  /// and the eye, catching the light.
  void _feather(Canvas canvas, double light, double t) {
    final sway = math.sin(t * 1.3) * 0.4;
    const root = Offset(-0.8, -52.6);
    final tip = Offset(4.4 + sway, -59.6);
    final ctrl = Offset(0.6 + sway * 0.5, -57.4);
    Offset at(double s) {
      final a = Offset.lerp(root, ctrl, s)!;
      final b = Offset.lerp(ctrl, tip, s)!;
      return Offset.lerp(a, b, s)!;
    }

    final barb = Paint()
      ..color = JourneyTokens.featherBarb.withValues(alpha: 0.85)
      ..strokeWidth = 0.07
      ..strokeCap = StrokeCap.round;
    for (var i = 2; i < 30; i++) {
      final s = i / 30;
      final c = at(s);
      final d = at(math.min(1, s + 0.02)) - c;
      final n = Offset(-d.dy, d.dx) / d.distance;
      final len = 0.3 + 1.4 * s * s;
      final droop = d / d.distance * len * 0.4;
      canvas
        ..drawLine(c, c + n * len + droop, barb)
        ..drawLine(c, c - n * len + droop, barb);
    }
    canvas.drawPath(
      Path()
        ..moveTo(root.dx, root.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy),
      Paint()
        ..color = JourneyTokens.silhouette
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.18,
    );
    // The eye: gold-green, teal, a deep blue heart.
    final eye = at(0.9);
    for (final (w, h, color) in [
      (3.2, 2.2, JourneyTokens.featherGold),
      (2.4, 1.6, JourneyTokens.feather),
      (1.2, 0.9, JourneyTokens.featherEye),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(center: eye, width: w, height: h),
        Paint()..color = color,
      );
    }
    _glint(canvas, eye + const Offset(-0.2, -0.2), 0.12, 0.6 * light);
  }

  void _flare(Canvas canvas, Size size, Offset sun, double dawn) {
    if (dawn <= 0.05) return;
    final centre = Offset(size.width / 2, size.height / 2);
    final axis = centre - sun;
    for (final (t, r, tint) in [
      (0.45, 10.0, JourneyTokens.flareWarm),
      (0.8, 22.0, JourneyTokens.flareTeal),
      (1.15, 6.0, JourneyTokens.flareWarm),
      (1.5, 40.0, JourneyTokens.flareRose),
      (1.8, 14.0, JourneyTokens.flareTeal),
    ]) {
      canvas.drawCircle(
        sun + axis * t,
        r,
        Paint()
          ..blendMode = BlendMode.screen
          ..color = tint.withValues(alpha: 0.1 * dawn)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.25),
      );
    }
  }

  /// Dust in the light: small motes and a few large, soft, out-of-focus
  /// discs close to the lens.
  void _bokeh(Canvas canvas, Size size, double time, double dawn) {
    final rng = math.Random(108);
    for (var i = 0; i < 46; i++) {
      final x0 = rng.nextDouble();
      final y0 = rng.nextDouble();
      final big = i % 9 == 0;
      final speed = (big ? 0.004 : 0.008) + rng.nextDouble() * 0.015;
      final phase = rng.nextDouble() * math.pi * 2;
      final r = big ? 10 + rng.nextDouble() * 16 : 0.6 + rng.nextDouble() * 1.8;
      final y = (y0 - time * speed) % 1;
      final x = x0 + math.sin(time * 0.4 + phase) * 0.012;
      final a =
          (big ? 0.07 : 0.4) *
          (0.25 + 0.75 * dawn) *
          (0.55 + 0.45 * math.sin(time * 0.8 + phase));
      canvas.drawCircle(
        Offset(x * size.width, y * size.height),
        r,
        Paint()
          ..blendMode = BlendMode.screen
          ..color = JourneyTokens.dust.withValues(alpha: a)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, big ? r * 0.3 : 0.6),
      );
    }
  }

  /// Colour grade: warm light from above, cool teal in the shadows.
  void _grade(Canvas canvas, Size size, double dawn) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.softLight
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            JourneyTokens.gradeWarm.withValues(alpha: 0.35 * dawn),
            JourneyTokens.gradeCool.withValues(alpha: 0.45),
          ],
        ).createShader(rect),
    );
  }

  void _vignette(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 0.95,
          colors: [
            JourneyTokens.vignette.withValues(alpha: 0),
            JourneyTokens.vignette.withValues(alpha: 0.6),
          ],
          stops: const [0.55, 1],
        ).createShader(rect),
    );
  }

  void _grainOver(Canvas canvas, Size size, double time) {
    final g = grain;
    if (g == null) return;
    // The grain shifts every frame, like film.
    final shift = reduced ? 0.0 : (time * 997) % 128;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..blendMode = BlendMode.overlay
        ..color = JourneyTokens.grain
        ..shader = ImageShader(
          g,
          TileMode.repeated,
          TileMode.repeated,
          Matrix4.translationValues(shift, shift * 0.7, 0).storage,
        ),
    );
  }

  @override
  bool shouldRepaint(JourneyPainter old) =>
      old.reduced != reduced || old.grain != grain;
}
