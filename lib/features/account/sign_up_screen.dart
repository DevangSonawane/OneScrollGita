import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/core_providers.dart';
import '../../core/config/app_links.dart';
import '../../core/design/motion.dart';
import '../../core/design/tokens.dart';
import '../../core/utils/open_link.dart';
import '../../core/design/typography.dart';
import '../common/common_widgets.dart';
import '../first_launch/onboarding_parts.dart';
import '../premium/sadhak_art.dart';
import 'sign_in_buttons.dart';

/// The last step of first launch (its own page after the journey, PRD_v13
/// revision 3): sign in with Apple or Google (PRD_v9
/// section 3). Owner decision (2026-12-09, replacing 2026-11-22): the step
/// has a "Not now" so the app can be used without an account (Play review
/// and the Families policy). Sign-in stays in Profile.
class SignUpScreen extends ConsumerWidget {
  const SignUpScreen({super.key});

  static const notNowKey = Key('signUpNotNow');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    void done() => ref.read(settingsProvider.notifier).finishAccountStep();

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: OnboardingBackdrop(visible: true),
            ),
            SafeArea(
              child: ContentWidth(
                child: Column(
                  children: [
                    const SizedBox(height: Touch.minTarget),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) =>
                            SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Space.readingSide,
                              ),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: Center(
                                  child: StaggeredEntrance(
                                    children: [
                                      const SizedBox(height: Space.s16),
                                      const Center(child: _BreathingLotus()),
                                      const SizedBox(height: Space.s16),
                                      Text(
                                        'ONE LAST STEP',
                                        textAlign: TextAlign.center,
                                        style: ui.overline,
                                      ),
                                      const SizedBox(height: Space.s8),
                                      Semantics(
                                        header: true,
                                        child: Text(
                                          'Keep your journey safe',
                                          textAlign: TextAlign.center,
                                          style: ui.title.copyWith(
                                            fontSize: OnboardingMetrics.title,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: Space.s12),
                                      Text(
                                        'Create your free account in one tap.',
                                        textAlign: TextAlign.center,
                                        style: ui.body(),
                                      ),
                                      const SizedBox(height: Space.s32),
                                      const OnboardingBenefit(
                                        icon: LucideIcons.shield_check,
                                        title: 'Your plans stay with you',
                                        sentence:
                                            'Sadhak and Shravan are linked '
                                            'to your account and restore on '
                                            'a new phone.',
                                      ),
                                      const SizedBox(height: Space.s16),
                                      const OnboardingBenefit(
                                        icon: LucideIcons.book_open,
                                        title: 'Reading stays free',
                                        sentence:
                                            'Every verse, translation and '
                                            'purport, with or without '
                                            'internet.',
                                      ),
                                      const SizedBox(height: Space.s16),
                                      const OnboardingBenefit(
                                        icon: LucideIcons.lock_keyhole,
                                        title: 'Private by design',
                                        sentence:
                                            'Only your name, email and '
                                            'purchase record. No tracking, '
                                            'no ads.',
                                      ),
                                      const SizedBox(height: Space.s24),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.readingSide,
                        Space.s12,
                        Space.readingSide,
                        Space.s8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SignInButtons(onSignedIn: done),
                          TextButton(
                            key: SignUpScreen.notNowKey,
                            onPressed: done,
                            child: const Text('Not now'),
                          ),
                          Text(
                            'You can delete your account at any time in '
                            'Profile.',
                            textAlign: TextAlign.center,
                            style: ui.body(size: 12, color: c.textTertiary),
                          ),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              // Android has no terms page yet (app_links.dart).
                              if (AppLinks.termsUrl.isNotEmpty) ...[
                                TextButton(
                                  onPressed: () =>
                                      openLink(Uri.parse(AppLinks.termsUrl)),
                                  child: const Text('Terms'),
                                ),
                                Text(
                                  '·',
                                  style: ui.body(color: c.textTertiary),
                                ),
                              ],
                              TextButton(
                                onPressed: () =>
                                    openLink(Uri.parse(AppLinks.privacyUrl)),
                                child: const Text('Privacy'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The lotus, breathing slowly in a warm glow (still with reduced motion).
class _BreathingLotus extends StatefulWidget {
  const _BreathingLotus();

  @override
  State<_BreathingLotus> createState() => _BreathingLotusState();
}

class _BreathingLotusState extends State<_BreathingLotus>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: OnboardingMetrics.breath,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.of(context).reduced) {
      _breath
        ..stop()
        ..value = 0.5;
    } else if (!_breath.isAnimating) {
      unawaited(_breath.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = PremiumColors.of(context);
    return AnimatedBuilder(
      animation: _breath,
      builder: (context, child) {
        final t = AppCurves.standard.transform(_breath.value);
        return Container(
          padding: const EdgeInsets.all(Space.s16),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: p.glow.withValues(alpha: 0.25 + 0.35 * t),
                blurRadius: Space.s24 + Space.s16 * t,
              ),
            ],
          ),
          child: Transform.scale(scale: 1 + 0.06 * t, child: child),
        );
      },
      child: const LotusMark(size: OnboardingMetrics.lotus),
    );
  }
}
