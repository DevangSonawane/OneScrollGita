import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/features/first_launch/kurukshetra_journey.dart';

/// PRD_v13 revision 2: the painted journey at each beat.
///
/// `SCREENSHOTS=1 flutter test --update-goldens test/widget/journey_art_test.dart`
/// writes test/widget/screenshots/journey/beat_N.png.
final _shots = Platform.environment.containsKey('SCREENSHOTS');

void main() {
  testWidgets('every beat paints without errors', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final progress = ValueNotifier<double>(0);
    await tester.pumpWidget(
      MaterialApp(home: KurukshetraJourney(progress: progress)),
    );
    // Let the film grain tile decode (real async).
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
    for (final beat in [0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 4.0]) {
      progress.value = beat;
      await tester.pump(const Duration(milliseconds: 1200));
      expect(tester.takeException(), isNull);
      if (_shots) {
        await expectLater(
          find.byType(KurukshetraJourney),
          matchesGoldenFile('screenshots/journey/beat_$beat.png'),
        );
      }
    }
  });
}
