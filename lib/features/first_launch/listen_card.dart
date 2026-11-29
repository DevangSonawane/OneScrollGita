import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/audio_providers.dart';
import '../../application/scripture_providers.dart';
import '../../core/design/components.dart';
import '../../core/design/glass.dart';
import '../../core/design/motion.dart';
import '../../core/design/tokens.dart';
import '../../core/design/typography.dart';

/// "Hear" on the first-launch journey (PRD_v13): the free recording of the
/// preview verse (Krishna's words), Sanskrit then translation, as one play
/// button. Compact, so the panel needs no scrolling. Needs internet;
/// offline it says so.
class ListenDemo extends ConsumerWidget {
  const ListenDemo({super.key});

  static const playKey = ValueKey('listenDemoPlay');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    final p = PremiumColors.of(context);
    final motion = Motion.of(context);
    final preview = ref.watch(versePreviewProvider);
    final entry = ref.watch(entryProvider(previewVerseId)).value;

    final status = switch (preview.status) {
      VersePreviewStatus.idle => 'Tap to listen',
      VersePreviewStatus.loading => 'Sanskrit, then the translation',
      VersePreviewStatus.playing => 'Sanskrit, then the translation',
      VersePreviewStatus.paused => 'Paused',
      VersePreviewStatus.done => 'Tap to hear it again',
      VersePreviewStatus.failed =>
        'Could not play. Check your internet connection and try again.',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.s8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (entry != null) ...[
            ReferenceChip(label: 'Bhagavad-gītā ${entry.label}'),
            const SizedBox(height: Space.s16),
          ],
          Pressable(
            key: playKey,
            onTap: () {
              unawaited(HapticFeedback.lightImpact());
              ref.read(versePreviewProvider.notifier).toggle();
            },
            semanticLabel: preview.playing
                ? 'Pause'
                : 'Play verse ${entry?.label ?? ''}',
            child: SizedBox.square(
              dimension: OnboardingMetrics.playButton,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: preview.status == VersePreviewStatus.loading
                          ? null
                          : preview.progress,
                      strokeWidth: OnboardingMetrics.playRing,
                      color: p.gold,
                      backgroundColor: c.hairline,
                    ),
                  ),
                  AnimatedContainer(
                    duration: motion.crossFade,
                    width: OnboardingMetrics.playButton - Space.s16,
                    height: OnboardingMetrics.playButton - Space.s16,
                    decoration: BoxDecoration(
                      color: c.accent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: p.glow,
                          blurRadius: preview.playing
                              ? PaywallMetrics.glowBlur
                              : Space.s12,
                        ),
                      ],
                    ),
                    child: Icon(
                      preview.playing ? LucideIcons.pause : LucideIcons.play,
                      color: c.onAccent,
                      size: IconSizes.large,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.s12),
          Semantics(
            liveRegion: true,
            child: AnimatedSwitcher(
              duration: motion.crossFade,
              child: Text(
                status,
                key: ValueKey(preview.status),
                textAlign: TextAlign.center,
                style: ui.body(
                  size: 14,
                  color: preview.status == VersePreviewStatus.failed
                      ? c.danger
                      : c.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
