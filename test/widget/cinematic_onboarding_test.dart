import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/application/core_providers.dart';
import 'package:versescroll/application/reminder_providers.dart';
import 'package:versescroll/data/settings/settings_repository.dart';
import 'package:versescroll/features/account/sign_up_screen.dart';
import 'package:versescroll/features/first_launch/journey_parts.dart';
import 'package:versescroll/features/first_launch/journey_film.dart';
import 'package:versescroll/features/first_launch/welcome_screen.dart';

import '../fakes/fake_auth_gateway.dart';
import '../fakes/fake_notification_service.dart';
import '../helpers.dart';
import '../real_fonts.dart';

/// PRD_v13 revision 2: the Kurukshetra journey.
///
/// Screenshots: `SCREENSHOTS=1 flutter test --update-goldens
/// test/widget/cinematic_onboarding_test.dart` writes them to
/// test/widget/screenshots/. Off by default (pixels differ by machine).
final _shots = Platform.environment.containsKey('SCREENSHOTS');

// The journey is a PageView: ensureVisible would scroll it to another beat,
// so taps go straight to the widget.
Future<void> _tapVisible(WidgetTester tester, Finder f) =>
    tapJourney(tester, f);

Future<void> _scroll(WidgetTester tester, double dy) async {
  await tester.drag(find.byKey(WelcomeScreen.pagesKey), Offset(0, dy));
  await settle(tester, 4);
}

Future<void> _shot(
  WidgetTester tester,
  String name, {
  Type of = WelcomeScreen,
}) async {
  if (!_shots) return;
  await expectLater(
    find.byType(of),
    matchesGoldenFile('screenshots/$name.png'),
  );
}

void main() {
  testWidgets('scrolling moves through the story; scrolling up goes back', (
    tester,
  ) async {
    await pumpApp(tester, prefs: const {});
    // The film when its frames are bundled, else the painted scene.
    expect(find.byType(JourneyFilm), findsOneWidget);
    expect(find.text('Kurukshetra.'), findsOneWidget);
    expect(find.text('Scroll to begin'), findsOneWidget);

    await _scroll(tester, -500);
    expect(find.text('Between them, one chariot.'), findsOneWidget);
    await _scroll(tester, -500);
    expect(find.text('And Krishna begins to speak.'), findsOneWidget);
    await _scroll(tester, 500);
    expect(find.text('Between them, one chariot.'), findsOneWidget);
  });

  testWidgets('read 2.47 counts the day; Continue asks for notifications', (
    tester,
  ) async {
    // Real fonts: the test font's square glyphs would wrap far more.
    await loadRealFonts();
    final notifications = FakeNotificationService();
    final app = await pumpApp(
      tester,
      prefs: const {},
      notifications: notifications,
    );
    await journeyToRead(tester);
    expect(find.text('Read it.'), findsOneWidget);
    expect(find.text('Bhagavad-gītā 2.47'), findsWidgets);
    await settle(tester, 3); // the panel finishes easing to its new size
    // Compact: the Read panel fits without scrolling on a phone.
    final scroll = find.descendant(
      of: find.byType(JourneyPanel),
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scroll.first).position;
    expect(position.maxScrollExtent, 0);
    await _tapVisible(tester, find.text('I have read it'));
    await _tapVisible(tester, find.text('Continue'));
    // The reminder is on (permission granted by the fake); the schedule
    // rebuild then hangs under the widget-test clock (see the skipped
    // 'reminders' group in v5_polish_test), so it is not awaited here.
    expect(
      app.container.read(reminderControllerProvider).settings.remindersEnabled,
      isTrue,
    );
    expect(app.container.read(settingsProvider).firstLaunchDone, isTrue);
  });

  testWidgets('hear: the play button for 2.47, no scrolling', (tester) async {
    // Real fonts: the test font's square glyphs would wrap far more.
    await loadRealFonts();
    await pumpApp(tester, prefs: const {});
    await nextBeat(tester, 4);
    expect(find.text('Hear it.'), findsOneWidget);
    expect(find.bySemanticsLabel('Play verse 2.47'), findsOneWidget);
    final scroll = find.descendant(
      of: find.byType(JourneyPanel),
      matching: find.byType(Scrollable),
    );
    expect(
      tester.state<ScrollableState>(scroll.first).position.maxScrollExtent,
      0,
    );
  });

  testWidgets('reduced motion and large text: every beat still fits', (
    tester,
  ) async {
    await pumpApp(tester, prefs: const {}, reducedMotion: true, textScale: 2.0);
    expect(find.text('Kurukshetra.'), findsOneWidget);
    for (final title in [
      'Between them, one chariot.',
      'And Krishna begins to speak.',
      'The song of God.',
      'Hear it.',
    ]) {
      await nextBeat(tester);
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await _tapVisible(tester, find.text('Continue'));
    expect(find.text('Read it.'), findsOneWidget);
    await _tapVisible(tester, find.text('I have read it'));
    expect(find.text('Continue'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('screenshots of every beat', (tester) async {
    await loadRealFonts();
    await pumpApp(tester, prefs: const {});
    await settle(tester, 6);
    await _shot(tester, 'journey_0_far');
    for (final name in ['1_approach', '2_teaching', '3_conch', '4_hear']) {
      await nextBeat(tester);
      await _shot(tester, 'journey_$name');
    }
    await _tapVisible(tester, find.text('Continue'));
    expect(find.text('Read it.'), findsOneWidget);
    expect(find.text('Hear it.'), findsNothing);
    await _shot(tester, 'journey_5_read');
  }, skip: !_shots);

  testWidgets('screenshot of sign-in', (tester) async {
    await loadRealFonts();
    await pumpApp(
      tester,
      prefs: const {
        SettingsRepository.kFirstLaunch: true,
        SettingsRepository.kAccountStepPending: true,
      },
      auth: FakeAuthGateway(),
    );
    await settle(tester, 6);
    expect(find.byType(SignUpScreen), findsOneWidget);
    await _shot(tester, 'journey_7_signin', of: SignUpScreen);
  }, skip: !_shots);
}
