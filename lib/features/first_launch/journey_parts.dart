import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/design/typography.dart';

/// The paper sheet that rises over the foot of the Kurukshetra art (PRD_v13
/// revision 2) for Hear, Read, the reminder and sign-in. Reading text only
/// ever sits on this solid paper, never on the art or on glass.
class JourneyPanel extends StatelessWidget {
  const JourneyPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: [
          // A warm glow where the paper meets the light.
          BoxShadow(
            color: JourneyTokens.sunGlow.withValues(alpha: 0.28),
            blurRadius: Space.s32,
            offset: const Offset(0, -Space.s4),
          ),
        ],
      ),
      child: Material(
        color: c.bg,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(Radii.sheet),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          // Only as tall as its contents (ContentWidth would centre and
          // stretch to the full allowed height).
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: Space.contentMaxWidth,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: Space.s8),
                  Center(
                    child: Container(
                      width: Space.s32,
                      height: Space.s4,
                      decoration: BoxDecoration(
                        color: c.hairline,
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                    ),
                  ),
                  Flexible(child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A panel's contents: heading, a sentence, anything else (scrolls when
/// tall or at large text), and the action pinned at the foot. Sized to
/// its content, so the panel is only as tall as it needs to be.
class JourneyPanelBody extends StatelessWidget {
  const JourneyPanelBody({
    super.key,
    required this.title,
    this.overline,
    this.sentence,
    this.content = const [],
    required this.footer,
    this.pinFooter = true,
  });

  final String title;
  final String? overline;
  final String? sentence;
  final List<Widget> content;
  final Widget footer;

  /// Keep [footer] pinned below the scrolling part. Off when it is too tall
  /// to pin (large text): then it scrolls with the rest.
  final bool pinFooter;

  @override
  Widget build(BuildContext context) {
    final ui = UiStyles(AppColors.of(context));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              Space.readingSide,
              Space.s16,
              Space.readingSide,
              Space.s8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (overline != null) ...[
                  Text(
                    overline!,
                    textAlign: TextAlign.center,
                    style: ui.overline,
                  ),
                  const SizedBox(height: Space.s8),
                ],
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: ui.title.copyWith(fontSize: OnboardingMetrics.title),
                  ),
                ),
                if (sentence != null) ...[
                  const SizedBox(height: Space.s8),
                  Text(
                    sentence!,
                    textAlign: TextAlign.center,
                    style: ui.body(),
                  ),
                ],
                if (content.isNotEmpty) const SizedBox(height: Space.s16),
                ...content,
                if (!pinFooter) ...[const SizedBox(height: Space.s16), footer],
              ],
            ),
          ),
        ),
        if (pinFooter)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.readingSide,
              Space.s8,
              Space.readingSide,
              Space.s16,
            ),
            child: footer,
          ),
      ],
    );
  }
}
