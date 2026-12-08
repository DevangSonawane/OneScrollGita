import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/application/ui_providers.dart';
import 'package:versescroll/features/common/common_widgets.dart';

void main() {
  testWidgets(
    'in the wide Mac layout the purport opens beside the verse (PRD_v18)',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: SplitScope(
              enabled: true,
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () => openPurport(context, 'bg-02-047'),
                  child: const Text('Purport'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Purport'));
      expect(container.read(sidePurportProvider), 'bg-02-047');

      // Following the reader to the next verse replaces it; close clears it.
      container.read(sidePurportProvider.notifier).open('bg-02-048');
      expect(container.read(sidePurportProvider), 'bg-02-048');
      container.read(sidePurportProvider.notifier).close();
      expect(container.read(sidePurportProvider), isNull);
    },
  );

  testWidgets('without the split scope nothing opens beside the verse', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(builder: (c) => Text('${splitPurportAvailable(c)}')),
      ),
    );
    expect(find.text('false'), findsOneWidget);
  });
}
