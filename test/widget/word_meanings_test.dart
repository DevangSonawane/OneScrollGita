import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/application/ui_providers.dart';
import 'package:versescroll/core/design/reading_views.dart';
import 'package:versescroll/data/settings/settings_repository.dart';
import 'package:versescroll/features/gita/reader_screen.dart';

import '../helpers.dart';

Future<void> tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(RegExp('^$label, tab')));
  await settle(tester);
}

Future<void> openMeanings(WidgetTester tester) async {
  final row = find.text('Word meanings').first;
  // Centre it, so it is never under the reader's top bar.
  await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
  await settle(tester);
  await tester.tap(row);
  await settle(tester);
  expect(find.bySemanticsLabel('Hide word meanings'), findsOneWidget);
}

// Words and meanings below are read from the bundled dataset (1.1, 2.4).
void main() {
  testWidgets('reader shows word meanings from the dataset on demand', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapTab(tester, 'Gita');
    expect(find.byType(WordMeaningsSection), findsWidgets);
    expect(find.textContaining('King Dhṛtarāṣṭra'), findsNothing);

    await openMeanings(tester);
    expect(find.textContaining('King Dhṛtarāṣṭra'), findsOneWidget);

    await tester.tap(find.text('Word meanings').first);
    await settle(tester);
    expect(find.textContaining('King Dhṛtarāṣṭra'), findsNothing);
  });

  testWidgets('stays open across verses and shows the Hindi list', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      prefs: const {
        SettingsRepository.kFirstLaunch: true,
        SettingsRepository.kLanguage: 'hi',
      },
    );
    await tapTab(tester, 'Gita');
    await openMeanings(tester);
    expect(find.textContaining('राजा धृतराष्ट्र ने'), findsOneWidget);
    expect(app.container.read(wordMeaningsOpenProvider), isTrue);

    // 2.4 has no usable Hindi list in the source: English, with a note.
    app.container.read(readerJumpProvider.notifier).request('bg-02-004');
    await settle(tester);
    expect(
      find.textContaining('Hindi word meanings are not available'),
      findsOneWidget,
    );
  });

  testWidgets('open list fits at text scale 2.0 on a 360 px screen', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(360, 740), textScale: 2.0);
    await tapTab(tester, 'Gita');
    await openMeanings(tester);
    expect(find.textContaining('King Dhṛtarāṣṭra'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final row = tester.getSize(find.text('Word meanings').first);
    expect(row.width, lessThanOrEqualTo(360));
  });

  testWidgets('closing a long list never leaves the reader between verses', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      size: const Size(360, 740),
      textScale: 2.0,
    );
    await tapTab(tester, 'Gita');
    await openMeanings(tester);

    final pages = find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == '_EntryPage',
    );
    final view = find.descendant(
      of: find.byKey(const ValueKey('reader-scroll')),
      matching: find.byType(CustomScrollView),
    );
    final scroll = tester.state<ScrollableState>(
      find.descendant(of: view, matching: find.byType(Scrollable)),
    );
    final reader = tester.state<ReaderScreenState>(find.byType(ReaderScreen));
    final reading = reader.current!.id;
    // Rest at the end of the first verse, its list open.
    final viewport = tester.getRect(view);
    final first = tester.getRect(pages.first);
    scroll.position.jumpTo(
      scroll.position.pixels + first.bottom - viewport.bottom,
    );
    await settle(tester);

    app.container.read(wordMeaningsOpenProvider.notifier).toggle();
    await tester.pump(); // the frame right after the tap starts the close
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);

    // Still on the same verse, its end at the bottom of the screen.
    final mine = find.byWidgetPredicate(
      (w) =>
          w.runtimeType.toString() == '_EntryPage' &&
          // ignore: avoid_dynamic_calls
          (w as dynamic).entry.id == reading,
    );
    expect(mine, findsOneWidget);
    expect(tester.getRect(mine).bottom, closeTo(viewport.bottom, 1));
  });

  testWidgets('toggle is at least 48 dp and labelled', (tester) async {
    await pumpApp(tester);
    await tapTab(tester, 'Gita');
    final label = find.bySemanticsLabel('Show word meanings').first;
    expect(label, findsOneWidget);
    final size = tester.getSize(label);
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.width, greaterThanOrEqualTo(48));
  });
}
