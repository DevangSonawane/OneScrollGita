import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/app/router.dart';
import 'package:versescroll/features/gita/reader_screen.dart';

import '../helpers.dart';

/// PRD_v16: https://onescrollgita.asynk.in/v/2.47 opens the reader there.
String _location(TestApp app) => app.container
    .read(routerProvider)
    .routerDelegate
    .currentConfiguration
    .uri
    .toString();

String? _readerVerse(WidgetTester tester) {
  final f = find.byType(ReaderScreen);
  if (f.evaluate().isEmpty) return null;
  return tester.state<ReaderScreenState>(f).current?.id;
}

void main() {
  testWidgets('/v/2.47 opens the reader on 2.47', (tester) async {
    final app = await pumpApp(tester);
    app.container.read(routerProvider).go('/v/2.47');
    await settle(tester, 5);
    expect(_location(app), startsWith('/gita'));
    expect(_readerVerse(tester), 'bg-02-047');
  });

  testWidgets('a range link opens the range', (tester) async {
    final app = await pumpApp(tester);
    app.container.read(routerProvider).go('/v/1.16-18');
    await settle(tester, 5);
    expect(_readerVerse(tester), 'bg-01-016-018');
  });

  testWidgets('a verse inside a range opens that range', (tester) async {
    final app = await pumpApp(tester);
    app.container.read(routerProvider).go('/v/1.17');
    await settle(tester, 5);
    expect(_readerVerse(tester), 'bg-01-016-018');
  });

  testWidgets('a broken link just shows Home', (tester) async {
    final app = await pumpApp(tester);
    app.container.read(routerProvider).go('/v/99.1');
    await settle(tester, 5);
    expect(_location(app), '/home');
  });

  testWidgets('before first launch the verse waits for the welcome flow', (
    tester,
  ) async {
    final app = await pumpApp(tester, prefs: const {});
    app.container.read(routerProvider).go('/v/2.47');
    await settle(tester, 5);
    expect(_location(app), startsWith('/welcome'));
  });

  testWidgets('Share goes straight to sharing, with no Story/Post choice', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    app.container.read(routerProvider).go('/v/2.47');
    await settle(tester, 5);
    final share = find.byWidgetPredicate(
      (w) =>
          w is Icon &&
          (w.icon == Icons.ios_share_rounded || w.icon == Icons.share_rounded),
    );
    expect(share, findsWidgets);
    await tester.ensureVisible(share.first);
    await tester.pump(const Duration(milliseconds: 500));
    await Scrollable.ensureVisible(tester.element(share.first), alignment: 0.5);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(share.first);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Share verse'), findsNothing);
    expect(find.text('Story'), findsNothing);
    expect(find.text('Post'), findsNothing);
  });
}
