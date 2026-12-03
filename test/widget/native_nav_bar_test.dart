import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/core/design/native_glass.dart';
import 'package:versescroll/core/design/theme.dart';

/// Apple's iOS 26 UINavigationBar (purport, feeling player, library pages).
void main() {
  const viewType = '${nativeViewPrefix}native_nav_bar';

  testWidgets('sends its items and reports back and item taps', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    Map<Object?, Object?>? params;
    var id = -1;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        final args = call.arguments as Map<Object?, Object?>;
        if (args['viewType'] == viewType) {
          id = args['id']! as int;
          params = const StandardMessageCodec().decodeMessage(
            ByteData.sublistView(args['params']! as Uint8List),
          ) as Map<Object?, Object?>;
        }
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        null,
      ),
    );

    var backs = 0;
    final taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: NativeNavBar(
            onBack: () => backs++,
            dark: true,
            items: const [
              NativeNavBarItem(
                id: 'favourite',
                label: 'Remove from favourites',
                symbol: 'heart',
                selectedSymbol: 'heart.fill',
                selected: true,
              ),
              NativeNavBarItem(id: 'textSize', label: 'Text size', title: 'Aa'),
            ],
            onItem: taps.add,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(params, isNotNull);
    expect(params!['back'], isTrue);
    expect(params!['dark'], isTrue); // forced over artwork
    final items = params!['items']! as List<Object?>;
    expect(items, hasLength(2));
    expect((items.first! as Map)['selected'], isTrue);
    expect((items.last! as Map)['title'], 'Aa');

    Future<void> send(String method, [Object? args]) =>
        messenger.handlePlatformMessage(
          '${viewType}_$id',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(method, args),
          ),
          (_) {},
        );
    await send('back');
    await send('item', 'textSize');
    expect(backs, 1);
    expect(taps, ['textSize']);
  });
}
