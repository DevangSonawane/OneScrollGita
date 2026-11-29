import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design/motion.dart';
import '../../core/design/tokens.dart';

/// The only haptics of first launch (PRD_v13 revision 2): a light tick as
/// each beat settles, and the conch. The system's haptics setting turns
/// them off.
abstract final class CinemaHaptics {
  /// A beat of the journey settles.
  static Future<void> beat() => HapticFeedback.selectionClick();

  /// Krishna blows the conch: one low, heavy pulse.
  static Future<void> conch() => HapticFeedback.heavyImpact();

  /// The first streak lights (PRD_v15 section 3).
  static Future<void> flame() => HapticFeedback.mediumImpact();
}

/// Lines that appear one after another, like film titles: each fades in
/// and rises a little. With reduced motion they are simply there.
class SlowReveal extends StatefulWidget {
  const SlowReveal({super.key, required this.children});

  final List<Widget> children;

  @override
  State<SlowReveal> createState() => _SlowRevealState();
}

class _SlowRevealState extends State<SlowReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final n = widget.children.length;
    _c.duration = CinemaTokens.lineDelay * (n - 1) + CinemaTokens.lineFade;
    if (Motion.of(context).reduced) {
      _c.value = 1;
    } else if (_c.value == 0 && !_c.isAnimating) {
      unawaited(_c.forward());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _c.duration!.inMilliseconds;
    final fade = CinemaTokens.lineFade.inMilliseconds / total;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _Line(
            animation: CurvedAnimation(
              parent: _c,
              curve: Interval(
                (CinemaTokens.lineDelay.inMilliseconds * i / total).clamp(
                  0.0,
                  1 - fade,
                ),
                ((CinemaTokens.lineDelay.inMilliseconds * i / total) + fade)
                    .clamp(fade, 1.0),
                curve: AppCurves.standard,
              ),
            ),
            child: widget.children[i],
          ),
      ],
    );
  }
}

class _Line extends AnimatedWidget {
  const _Line({required Animation<double> animation, required this.child})
    : super(listenable: animation);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = (listenable as Animation<double>).value;
    return Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, (1 - t) * CinemaTokens.lineRise),
        child: child,
      ),
    );
  }
}
