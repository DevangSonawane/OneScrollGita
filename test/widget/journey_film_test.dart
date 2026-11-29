import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/features/first_launch/journey_film.dart';
import 'package:versescroll/features/first_launch/kurukshetra_journey.dart';

/// PRD_v13 revision 3: the film when its frames are bundled, the painted
/// scene when they are not.
void main() {
  testWidgets('frames bundled: the film shows; otherwise the painted scene', (
    tester,
  ) async {
    final frames = await tester.runAsync(() => JourneyFilm.frames(rootBundle));
    final progress = ValueNotifier<double>(0);
    await tester.pumpWidget(MaterialApp(home: JourneyFilm(progress: progress)));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    if (frames!.isEmpty) {
      expect(find.byType(KurukshetraJourney), findsOneWidget);
      return;
    }
    expect(find.byType(KurukshetraJourney), findsNothing);
    // The film and its blurred ambience.
    expect(find.byType(RawImage), findsNWidgets(2));
    // Scrolling to the conch reaches the last frame.
    progress.value = 3;
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(
      tester.widget<RawImage>(find.byType(RawImage).last).image,
      isNotNull,
    );
    expect(tester.takeException(), isNull);
  });
}
