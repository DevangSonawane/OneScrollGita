import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/core/design/tokens.dart';
import 'package:versescroll/features/first_launch/journey_film.dart';
import 'package:versescroll/features/first_launch/journey_parts.dart';
import 'package:versescroll/features/first_launch/welcome_screen.dart';

import '../helpers.dart';
import '../real_fonts.dart';

/// PRD_v13 revision 3: the film is never cropped, and the words and panels
/// fit below it, on every screen shape.
///
/// `SCREENSHOTS=1 flutter test --update-goldens
/// test/widget/journey_screens_test.dart` writes one screenshot per screen
/// and beat to test/widget/screenshots/screens/.
final _shots = Platform.environment.containsKey('SCREENSHOTS');

const _screens = {
  'small_phone': Size(320, 568), // iPhone SE (1st gen)
  'phone': Size(390, 844), // iPhone 14/15
  'tall_android': Size(360, 800), // 20:9 Android
  'foldable': Size(673, 841), // a foldable, open
  'tablet': Size(820, 1180), // iPad Air, portrait
  'tablet_landscape': Size(1180, 820), // iPad Air, landscape
};

void main() {
  group('the film window', () {
    for (final MapEntry(key: name, value: size) in _screens.entries) {
      test('$name: whole 16:9 frame, on screen, below the top bar', () {
        const padding = EdgeInsets.only(top: 47, bottom: 34);
        final r = JourneyFilm.frameRect(size, padding);
        expect(r.width / r.height, closeTo(CinemaTokens.filmAspect, 0.001));
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(size.width + 0.001));
        expect(r.top, greaterThanOrEqualTo(padding.top));
        expect(
          r.height,
          lessThanOrEqualTo(size.height * CinemaTokens.frameShare + 0.001),
        );
        // Centred.
        expect(r.left, closeTo(size.width - r.right, 0.001));
      });
    }
  });

  for (final MapEntry(key: name, value: size) in _screens.entries) {
    testWidgets('$name: every beat fits, panels below the film', (
      tester,
    ) async {
      if (_shots) await loadRealFonts();
      await pumpApp(tester, prefs: const {}, size: size);
      await settle(tester, 4);
      final frame = JourneyFilm.frameRect(size, EdgeInsets.zero);
      final storyFrame = JourneyFilm.frameRectAt(size, EdgeInsets.zero, 2);
      Future<void> shot(String beat) async {
        expect(tester.takeException(), isNull);
        if (!_shots) return;
        await expectLater(
          find.byType(WelcomeScreen),
          matchesGoldenFile('screenshots/screens/${name}_$beat.png'),
        );
      }

      await shot('0_far');
      await nextBeat(tester, 2);
      // The words sit below the film.
      expect(
        tester.getTopLeft(find.text('And Krishna begins to speak.')).dy,
        greaterThan(storyFrame.bottom),
      );
      await shot('2_teaching');
      await nextBeat(tester, 2);
      expect(find.text('Hear it.'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(JourneyPanel)).dy,
        greaterThanOrEqualTo(frame.bottom),
      );
      await shot('4_hear');
      await tapJourney(tester, find.text('Continue'));
      expect(find.text('What brings you here?'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(JourneyPanel)).dy,
        greaterThanOrEqualTo(frame.bottom),
      );
      await shot('5_feel');
      await tapInPanel(tester, find.text('Looking for purpose'));
      expect(find.text('Read it.'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(JourneyPanel)).dy,
        greaterThanOrEqualTo(frame.bottom),
      );
      await shot('6_read');
    });
  }

  testWidgets('small phone, text size 2.0: still fits', (tester) async {
    await pumpApp(
      tester,
      prefs: const {},
      size: _screens['small_phone']!,
      textScale: 2.0,
    );
    await settle(tester, 4);
    await nextBeat(tester, 4);
    expect(find.text('Hear it.'), findsOneWidget);
    await tapJourney(tester, find.text('Continue'));
    expect(find.text('What brings you here?'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tapInPanel(tester, find.text('Grieving someone'));
    await tapInPanel(tester, find.text('I have read it'));
    expect(find.text('Day 1. A beginning.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
