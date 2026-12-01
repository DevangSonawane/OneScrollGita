import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/application/ui_providers.dart';
import 'package:versescroll/main.dart' show openSharedVerse;

import '../helpers.dart';

void main() {
  // The App Clip's verse (PRD_v17) and the Play referrer (PRD_v16) both
  // open through openSharedVerse.
  testWidgets('a shared verse opens in the reader', (tester) async {
    final app = await pumpApp(tester);
    openSharedVerse(app.container, 'bg-02-047');
    await settle(tester);
    expect(app.container.read(readerJumpProvider)?.verseId, 'bg-02-047');
  });

  testWidgets('anything that is not a verse id is ignored', (tester) async {
    final app = await pumpApp(tester);
    openSharedVerse(app.container, 'not-a-verse');
    await settle(tester);
    expect(app.container.read(readerJumpProvider), isNull);
  });
}
