import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/core_providers.dart';
import '../../application/review_providers.dart';
import '../../application/streak_providers.dart';
import '../../core/design/glass.dart';
import '../../core/design/motion.dart';
import '../../core/design/native_glass.dart';
import '../../core/design/tokens.dart';
import '../../core/design/typography.dart';

/// Shows the "Good work" pill at the top of the screen (PRD_v2 section 4;
/// owner, 2026-11-29: a glass pill like the system banners). It never
/// blocks swiping or scrolling.
class StreakPopupHost extends ConsumerStatefulWidget {
  const StreakPopupHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<StreakPopupHost> createState() => _StreakPopupHostState();
}

class _StreakPopupHostState extends ConsumerState<StreakPopupHost> {
  Timer? _timer;
  StreakPopupData? _shown;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(streakPopupProvider, (_, next) {
      _timer?.cancel();
      if (next == null) {
        final wasShown = _visible;
        if (mounted) setState(() => _visible = false);
        // A calm, happy moment: maybe ask for a store review (PRD_v12).
        if (wasShown) ref.read(reviewPromptProvider).maybeAsk();
        return;
      }
      // First launch lights its own flame in the Read panel (PRD_v15
      // section 3), so the top pill would only repeat it.
      if (!ref.read(settingsProvider).firstLaunchDone) return;
      HapticFeedback.lightImpact();
      setState(() {
        _shown = next;
        _visible = true;
      });
      _timer = Timer(AppDurations.streakPopup, _dismiss);
    });
  }

  void _dismiss() => ref.read(streakPopupProvider.notifier).dismiss();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = Motion.of(context);
    final top = MediaQuery.paddingOf(context).top + ToastMetrics.topGap;
    final data = _shown;
    return Stack(
      children: [
        widget.child,
        if (data != null)
          Positioned(
            left: Space.s16,
            right: Space.s16,
            top: top,
            child: IgnorePointer(
              ignoring: !_visible,
              child: AnimatedSlide(
                offset: _visible || motion.reduced
                    ? Offset.zero
                    : const Offset(0, -1.5),
                duration: motion.sheet,
                curve: AppCurves.standard,
                child: AnimatedOpacity(
                  opacity: _visible ? 1 : 0,
                  duration: motion.crossFade,
                  onEnd: () {
                    if (!_visible && mounted) setState(() => _shown = null);
                  },
                  child: Center(
                    child: StreakPill(data: data, onTap: _dismiss),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// "Good work · 4-day streak" in a glass capsule at the top, like the
/// system's own banners (owner, 2026-11-29). Apple's glass on iOS 26+.
class StreakPill extends ConsumerWidget {
  const StreakPill({super.key, required this.data, required this.onTap});

  final StreakPopupData data;
  final VoidCallback onTap;

  static String streakText(int days) =>
      days <= 1 ? 'Streak started' : '$days-day streak';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtitle = streakText(data.stats.currentStreak);
    final label = '${data.title}. $subtitle. ${data.body}';
    if (useNativeGlass(context, ref)) {
      return Semantics(
        liveRegion: true,
        button: true,
        label: label,
        child: NativePlatformView(
          viewType: 'native_toast',
          size: const Size(ToastMetrics.maxWidth, ToastMetrics.height),
          sizeFromNative: (width: true, height: false),
          params: {
            'title': data.title,
            'subtitle': subtitle,
            'symbol': 'flame.fill',
            'label': label,
            'maxWidth': ToastMetrics.maxWidth,
          },
          onEvent: (method, _) {
            if (method == 'tap') onTap();
          },
        ),
      );
    }
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: ToastMetrics.maxTextScale,
      child: Semantics(
        liveRegion: true,
        container: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ToastMetrics.maxWidth),
          child: GlassLayer(
            child: GlassShape(
              radius: ToastMetrics.height / 2,
              child: Pressable(
                onTap: onTap,
                semanticLabel: label,
                radius: ToastMetrics.height / 2,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: ToastMetrics.height,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.s16,
                      vertical: Space.s8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.flame,
                          size: ToastMetrics.icon,
                          color: c.accent,
                        ),
                        const SizedBox(width: Space.s8),
                        Flexible(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: data.title,
                                  style: ui.label(size: ToastMetrics.text),
                                ),
                                TextSpan(
                                  text: '  $subtitle',
                                  style: ui.body(size: ToastMetrics.text),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
