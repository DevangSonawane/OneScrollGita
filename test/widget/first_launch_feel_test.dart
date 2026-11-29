import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/data/platform/cinema_sounds.dart';

import '../fakes/fake_cinema_sounds.dart';
import '../helpers.dart';

/// PRD_v13 revision 2: haptics, sound and the reduced-motion paths.
void main() {
  /// Records every haptic the app asks for.
  List<String> recordHaptics(WidgetTester tester) {
    final log = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          log.add(call.arguments as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    return log;
  }

  const heavy = 'HapticFeedbackType.heavyImpact';
  const tick = 'HapticFeedbackType.selectionClick';

  testWidgets('haptics: a tick per beat, the conch once', (tester) async {
    final log = recordHaptics(tester);
    await pumpApp(tester, prefs: const {});
    await settle(tester);
    expect(log, isEmpty);

    await nextBeat(tester, 2);
    expect(log, [tick, tick]);
    await nextBeat(tester);
    expect(log, [tick, tick, tick, heavy], reason: 'the conch');

    // Back and forward again: the conch is felt only once.
    await tester.drag(
      find.byKey(const ValueKey('journeyPages')),
      const Offset(0, 500),
    );
    await settle(tester, 4);
    await nextBeat(tester);
    expect(log.where((e) => e == heavy), hasLength(1));
  });

  /// The opacity the opening title is drawn with right now.
  double titleOpacity(WidgetTester tester) => tester
      .widget<Opacity>(
        find
            .ancestor(
              of: find.text('Kurukshetra.'),
              matching: find.byType(Opacity),
            )
            .first,
      )
      .opacity;

  testWidgets('reduced motion: the words are simply there', (tester) async {
    await pumpApp(tester, prefs: const {}, reducedMotion: true);
    await tester.pump();
    expect(titleOpacity(tester), 1);
  });

  group('sound', () {
    testWidgets('no files bundled: no speaker toggle', (tester) async {
      final sounds = FakeCinemaSounds(files: false);
      await pumpApp(tester, prefs: const {}, cinemaSounds: sounds);
      await settle(tester);
      expect(find.byTooltip('Sound off'), findsNothing);
    });

    testWidgets('off by default; with sound on the conch plays', (
      tester,
    ) async {
      final sounds = FakeCinemaSounds();
      await pumpApp(tester, prefs: const {}, cinemaSounds: sounds);
      await settle(tester);
      expect(find.byTooltip('Sound off'), findsOneWidget);
      await tester.tap(find.byTooltip('Sound off'));
      await settle(tester);
      expect(sounds.played, isEmpty, reason: 'nothing until the conch');
      await nextBeat(tester, 3);
      expect(sounds.played, [CinemaSound.conch]);
    });

    testWidgets('sound left off: the conch is silent', (tester) async {
      final sounds = FakeCinemaSounds();
      await pumpApp(tester, prefs: const {}, cinemaSounds: sounds);
      await nextBeat(tester, 3);
      expect(find.text('The song of God.'), findsOneWidget);
      expect(sounds.played, isEmpty);
      // Turning it on at the conch plays it.
      await tester.tap(find.byTooltip('Sound off'));
      await settle(tester);
      expect(sounds.played, [CinemaSound.conch]);
    });

    testWidgets('leaving first launch releases the sounds', (tester) async {
      final sounds = FakeCinemaSounds();
      await pumpApp(tester, prefs: const {}, cinemaSounds: sounds);
      await journeyToRead(tester);
      await tester.tap(find.text('I have read it'));
      await settle(tester);
      await tester.tap(find.text('Continue'));
      await settle(tester, 4);

      expect(sounds.releases, 1);
    });
  });
}
