import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/audio_providers.dart';
import '../../application/auth_providers.dart';
import '../../application/cinema_sound_providers.dart';
import '../../application/core_providers.dart';
import '../../application/reminder_providers.dart';
import '../../application/scripture_providers.dart';
import '../../application/streak_providers.dart';
import '../../core/design/components.dart';
import '../../core/design/motion.dart';
import '../../core/design/tokens.dart';
import '../../core/design/typography.dart';
import '../../data/platform/cinema_sounds.dart';
import '../../domain/read_rule.dart';
import '../common/common_widgets.dart';
import '../common/qualifying_read.dart';
import 'cinema_feel.dart';
import 'journey_parts.dart';
import 'journey_film.dart';
import 'listen_card.dart';
import 'onboarding_parts.dart';

/// First launch: the Kurukshetra journey (PRD_v13 revision 2). One
/// vertical scroll moves the camera from a distant view of the field to
/// Krishna teaching Arjuna, then the conch; then Hear and Read (2.47,
/// counts day 1); "Continue" then asks for notifications with the system's
/// own pop-up (owner, 2026-11-29) and the account step (PRD_v9) follows
/// when this build has accounts and nobody is signed in. No Skip: every beat is reached by scrolling or
/// its own button, and the user can always scroll back.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  /// Beats in the journey; the sign-up page counts one more.
  static const ownSteps = _Beat.count;

  /// The page view, for tests.
  static const pagesKey = ValueKey('journeyPages');

  /// The "next" chevron on the story beats.
  static const nextKey = ValueKey('journeyNext');

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

abstract final class _Beat {
  static const far = 0;
  static const approach = 1;
  static const teaching = 2;
  static const conch = 3;
  static const hear = 4;
  static const read = 5;
  static const count = 6;
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final _pages = PageController();

  /// The beat position, fractional while the user scrolls: drives the art.
  final _progress = ValueNotifier<double>(0);

  /// The translation language follows the phone (Hindi phones get Hindi);
  /// it can be changed in Profile.
  late final String _lang =
      WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'hi'
      ? 'hi'
      : 'en';

  int _beat = _Beat.far;

  /// Where the film sits on this screen (text and panels go below it).
  Rect _frame = Rect.zero;
  Size _screen = Size.zero;
  EdgeInsets _padding = EdgeInsets.zero;

  /// The beat nearest the scroll position (the panel's contents).
  int _nearest = _Beat.far;
  bool _conchSounded = false;
  bool _read = false;
  bool _finishing = false;

  /// Sound is off until the user turns it on; for this first launch only.
  bool _soundOn = false;
  late final CinemaSounds _sounds;

  @override
  void initState() {
    super.initState();
    // Read now: dispose() must not touch ref.
    _sounds = ref.read(cinemaSoundsProvider);
    _pages.addListener(_onScroll);
    // Keep the 1.1 preview alive through first launch and load it early,
    // so Hear plays at once.
    ref.listenManual(versePreviewProvider, (_, _) {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(versePreviewProvider.notifier).prepare());
      unawaited(ref.read(settingsProvider.notifier).setLanguage(_lang));
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    _progress.dispose();
    unawaited(_sounds.release());
    super.dispose();
  }

  void _onScroll() {
    if (!_pages.hasClients || !_pages.position.haveDimensions) return;
    final page = _pages.page ?? 0;
    _progress.value = page;
    final settled = page.round();
    // The panel follows the nearest beat, so its contents change as soon
    // as the user is past halfway.
    if (settled != _nearest) setState(() => _nearest = settled);
    if ((page - settled).abs() < 0.02 && settled != _beat) _arrive(settled);
  }

  /// A beat has settled under the user's finger (or a button's glide).
  void _arrive(int beat) {
    final leavingHear = _beat == _Beat.hear;
    setState(() => _beat = beat);
    unawaited(CinemaHaptics.beat());
    if (leavingHear) unawaited(ref.read(versePreviewProvider.notifier).pause());
    if (beat == _Beat.conch && !_conchSounded) {
      _conchSounded = true;
      unawaited(CinemaHaptics.conch());
      if (_soundOn) unawaited(_sounds.play(CinemaSound.conch));
    }
  }

  void _toggleSound() {
    setState(() => _soundOn = !_soundOn);
    if (_soundOn && _beat == _Beat.conch) {
      unawaited(_sounds.play(CinemaSound.conch));
    }
  }

  Future<void> _goTo(int beat) async {
    if (!_pages.hasClients) return;
    final motion = Motion.of(context);
    if (motion.reduced) {
      _pages.jumpToPage(beat);
    } else {
      await _pages.animateToPage(
        beat,
        duration: CinemaTokens.beatGlide,
        curve: AppCurves.position,
      );
    }
  }

  void _next() => _goTo((_beat + 1).clamp(0, _Beat.count - 1));

  void _back() {
    if (_beat > 0 && !_finishing) _goTo(_beat - 1);
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    unawaited(ref.read(versePreviewProvider.notifier).pause());
    // Owner, 2026-11-29: ask for notifications with the system's own
    // pop-up, no reminder page. Allowing turns on the daily reminder (time
    // and switch in Profile). Not awaited: the pop-up sits over whatever
    // comes next, and finishing never waits on it.
    final reminders = ref.read(reminderControllerProvider.notifier);
    unawaited(() async {
      try {
        await reminders.setEnabled(true);
      } catch (e) {
        debugPrint('First launch: notification request failed: $e');
      }
    }());
    final settings = ref.read(settingsProvider.notifier);
    if (_read) await settings.setLastVerseId(previewVerseId);
    await settings.completeFirstLaunch(
      _lang,
      askAccount: ref.read(authGatewayProvider).available,
    );
  }

  @override
  Widget build(BuildContext context) {
    final motion = Motion.of(context);
    final soundFiles = ref.watch(cinemaSoundsAvailableProvider).value ?? false;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: JourneyTokens.nightTop,
        body: LayoutBuilder(
          builder: (context, c) {
            _screen = c.biggest;
            _padding = MediaQuery.paddingOf(context);
            // The film's place with the panels up (beats 4 to 6).
            _frame = JourneyFilm.frameRect(_screen, _padding);
            return _stage(context, motion, soundFiles);
          },
        ),
      ),
    );
  }

  Widget _stage(BuildContext context, Motion motion, bool soundFiles) => Stack(
    children: [
      // The film (or, until it is bundled, the scene painted in
      // code). Reduced motion: whole beats only, no scrubbing.
      Positioned.fill(child: JourneyFilm(progress: _progress)),
      PageView.builder(
        key: WelcomeScreen.pagesKey,
        controller: _pages,
        scrollDirection: Axis.vertical,
        itemCount: _Beat.count,
        itemBuilder: _page,
      ),
      // One paper panel for Hear, Read and the reminder: it rises with
      // the scroll, and resizes smoothly to whatever it holds.
      Align(
        alignment: Alignment.bottomCenter,
        child: ValueListenableBuilder<double>(
          valueListenable: _progress,
          builder: (context, p, panel) {
            final rise = motion.reduced
                ? (_beat >= _Beat.hear ? 1.0 : 0.0)
                : AppCurves.position.transform(
                    (p - _Beat.conch).clamp(0.0, 1.0),
                  );
            if (rise <= 0) return const SizedBox.shrink();
            return FractionalTranslation(
              translation: Offset(0, 1 - rise),
              child: panel,
            );
          },
          child: _panel(context),
        ),
      ),
      // A thin scrubber under the film: where the user is.
      ValueListenableBuilder<double>(
        valueListenable: _progress,
        builder: (context, p, scrubber) {
          final r = JourneyFilm.frameRectAt(
            _screen,
            _padding,
            motion.reduced ? p.roundToDouble() : p,
          );
          return Positioned(
            left: r.left,
            width: r.width,
            top: r.bottom + Space.s8,
            child: scrubber!,
          );
        },
        child: _Scrubber(progress: _progress),
      ),
      // The speaker, top right above the film.
      if (soundFiles)
        SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.only(right: Space.s8),
              child: IconButton(
                tooltip: _soundOn ? 'Sound on' : 'Sound off',
                isSelected: _soundOn,
                onPressed: _toggleSound,
                color: JourneyTokens.title,
                icon: Icon(
                  _soundOn ? LucideIcons.volume_2 : LucideIcons.volume_x,
                  size: IconSizes.regular,
                ),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _page(BuildContext context, int i) => switch (i) {
    _Beat.far => _story(
      context,
      i,
      reveal: true,
      title: 'Kurukshetra.',
      lines: const ['Before dawn, two armies wait.'],
      hint: 'Scroll to begin',
    ),
    _Beat.approach => _story(
      context,
      i,
      title: 'Between them, one chariot.',
      lines: const ['A warrior who cannot go on.'],
    ),
    _Beat.teaching => _story(
      context,
      i,
      title: 'And Krishna begins to speak.',
      lines: const [],
    ),
    _Beat.conch => _conchBeat(context),
    // Hear, Read and the reminder: open sky; the panel sits above.
    _Beat.hear || _Beat.read => const SizedBox.expand(),
    _ => const SizedBox.shrink(),
  };

  /// A story beat: words low over the art, a "next" chevron below.
  Widget _story(
    BuildContext context,
    int i, {
    required String title,
    required List<String> lines,
    bool reveal = false,
    String? hint,
  }) {
    final ui = UiStyles(AppColors.of(context));
    final words = <Widget>[
      Semantics(
        header: true,
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: ui.title.copyWith(
            fontSize: CinemaTokens.titleSize,
            color: JourneyTokens.title,
            height: 1.15,
          ),
        ),
      ),
      for (final l in lines)
        Padding(
          padding: const EdgeInsets.only(top: Space.s12),
          child: Text(
            l,
            textAlign: TextAlign.center,
            style: ui.body(
              size: CinemaTokens.subtitleSize,
              color: JourneyTokens.subtitle,
            ),
          ),
        ),
    ];
    final bottom = MediaQuery.paddingOf(context).bottom;
    return _Fade(
      progress: _progress,
      beat: i,
      child: ContentWidth(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            Space.readingSide,
            JourneyFilm.frameRectAt(_screen, _padding, i.toDouble()).bottom +
                Space.s32,
            Space.readingSide,
            bottom + Space.s16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The words, just below the film; they scroll if the text is
              // very large on a small screen.
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: reveal
                      ? SlowReveal(children: words)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: words,
                        ),
                ),
              ),
              const SizedBox(height: Space.s16),
              _NextChevron(
                key: i == _Beat.far ? WelcomeScreen.nextKey : null,
                hint: hint,
                onPressed: _next,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _conchBeat(BuildContext context) {
    final index = ref.watch(chaptersIndexProvider).value;
    final verses = index?.chapters.fold<int>(0, (s, ch) => s + ch.verseCount);
    return _story(
      context,
      _Beat.conch,
      title: 'The song of God.',
      // Counted from the dataset, never typed in.
      lines: [if (verses != null) '$verses verses, one conversation.'],
    );
  }

  /// The panel: its contents follow the beat (Hear until the user reaches
  /// Read); a cross-fade swaps them and the height eases to fit.
  Widget _panel(BuildContext context) {
    final motion = Motion.of(context);
    final mq = MediaQuery.of(context);
    final compact =
        mq.size.height < OnboardingMetrics.shortScreen ||
        mq.textScaler.scale(1) > 1.3;
    final beat = _nearest.clamp(_Beat.hear, _Beat.read);
    final body = switch (beat) {
      _Beat.hear => JourneyPanelBody(
        title: 'Hear it.',
        sentence: "Krishna's words to Arjuna.",
        content: const [ListenDemo()],
        footer: OnboardingCta(label: 'Continue', onPressed: _next),
      ),
      _ => _readBeat(context),
    };
    // Below the film, never over it: the contents scroll inside when the
    // space is short. Only when the space left is too small to use (tiny
    // screens at very large text) may the panel rise over the film's foot.
    final below = mq.size.height - _frame.bottom - Space.s16;
    final maxHeight = below >= CinemaTokens.panelMin
        ? below
        : math.max(
            below,
            mq.size.height *
                (compact
                    ? CinemaTokens.panelShareCompact
                    : CinemaTokens.panelShare),
          );
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: JourneyPanel(
        child: AnimatedSize(
          duration: motion.sheet,
          curve: AppCurves.standard,
          alignment: Alignment.bottomCenter,
          child: AnimatedSwitcher(
            duration: motion.crossFade,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.bottomCenter,
              children: [...previous, ?current],
            ),
            child: KeyedSubtree(key: ValueKey(beat), child: body),
          ),
        ),
      ),
    );
  }

  Widget _readBeat(BuildContext context) {
    final entry = ref.watch(entryProvider(previewVerseId)).value;
    final reading = ReadingStyles(AppColors.of(context), 0.95);
    return JourneyPanelBody(
      title: 'Read it.',
      content: [
        if (entry == null)
          const SizedBox(height: Touch.minTarget * 3)
        else
          QualifyingRead(
            verseId: entry.id,
            dwell: ReadRule.homeDwell,
            // Sanskrit and translation only, so the panel needs no
            // scrolling; the full verse is one tap away in the reader.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final line in entry.sanskrit)
                  Text(
                    line,
                    textAlign: TextAlign.center,
                    style: reading.sanskrit,
                  ),
                const SizedBox(height: Space.s12),
                Text(
                  entry.translation(_lang),
                  textAlign: TextAlign.center,
                  style: reading.translation(_lang),
                ),
                const SizedBox(height: Space.s12),
                Center(
                  child: ReferenceChip(label: 'Bhagavad-gītā ${entry.label}'),
                ),
              ],
            ),
          ),
      ],
      footer: OnboardingCta(
        label: _read ? 'Continue' : 'I have read it',
        busy: _finishing,
        onPressed: entry == null
            ? null
            : () {
                if (_read) {
                  unawaited(_finish());
                  return;
                }
                ref.read(readTrackerProvider.notifier).qualify(entry.id);
                setState(() => _read = true);
              },
      ),
    );
  }
}

/// A story beat's words fade as the user scrolls away from it.
class _Fade extends StatelessWidget {
  const _Fade({
    required this.progress,
    required this.beat,
    required this.child,
  });

  final ValueListenable<double> progress;
  final int beat;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: progress,
    builder: (context, p, child) => Opacity(
      opacity: (1 - (p - beat).abs() * 1.6).clamp(0.0, 1.0),
      child: child,
    ),
    child: child,
  );
}

/// "Next": a soft chevron that bobs (not with reduced motion), with an
/// optional hint the first time.
class _NextChevron extends StatefulWidget {
  const _NextChevron({super.key, this.hint, required this.onPressed});

  final String? hint;
  final VoidCallback onPressed;

  @override
  State<_NextChevron> createState() => _NextChevronState();
}

class _NextChevronState extends State<_NextChevron>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: AppDurations.slow * 3,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.of(context).reduced) {
      _bob.stop();
    } else if (!_bob.isAnimating) {
      unawaited(_bob.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ui = UiStyles(AppColors.of(context));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.hint != null)
          Text(
            widget.hint!,
            textAlign: TextAlign.center,
            style: ui.overline.copyWith(color: JourneyTokens.subtitle),
          ),
        AnimatedBuilder(
          animation: _bob,
          builder: (context, child) => Transform.translate(
            offset: Offset(
              0,
              Space.s4 * AppCurves.standard.transform(_bob.value),
            ),
            child: child,
          ),
          child: IconButton(
            tooltip: 'Next',
            onPressed: widget.onPressed,
            iconSize: IconSizes.large,
            color: JourneyTokens.title,
            constraints: const BoxConstraints.tightFor(
              width: CinemaTokens.chevron,
              height: CinemaTokens.chevron,
            ),
            icon: const Icon(LucideIcons.chevron_down),
          ),
        ),
      ],
    );
  }
}

/// A thin line under the film that fills as the journey goes on.
class _Scrubber extends StatelessWidget {
  const _Scrubber({required this.progress});

  final ValueListenable<double> progress;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(Radii.pill),
      child: SizedBox(
        height: CinemaTokens.scrubberHeight,
        child: ValueListenableBuilder<double>(
          valueListenable: progress,
          builder: (context, p, _) => Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(
                  color: JourneyTokens.title.withValues(alpha: 0.18),
                ),
              ),
              FractionallySizedBox(
                widthFactor: (p / (_Beat.count - 1)).clamp(0.0, 1.0),
                child: const ColoredBox(color: JourneyTokens.rim),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
