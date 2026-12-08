import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/domain/mac_prefs.dart';

void main() {
  group('MacPrefs (PRD_v18 D3-D5)', () {
    test('everything is off by default', () {
      const p = MacPrefs();
      expect(p.menuBar, isFalse);
      expect(p.notch, isFalse);
      expect(p.hotKey, isNull);
      expect(p.dockHidden, isFalse);
    });

    test('the Dock icon hides only while the menu bar icon is on', () {
      expect(const MacPrefs(hideDock: true).dockHidden, isFalse);
      expect(const MacPrefs(menuBar: true, hideDock: true).dockHidden, isTrue);
    });

    test('clearHotKey removes the shortcut', () {
      const k = MacHotKey(keyCode: 5, modifiers: 2304, label: '⌥⌘G');
      final p = const MacPrefs().copyWith(hotKey: k);
      expect(p.hotKey?.label, '⌥⌘G');
      expect(p.copyWith(clearHotKey: true).hotKey, isNull);
    });

    test('channel map carries every setting', () {
      const k = MacHotKey(keyCode: 5, modifiers: 2304, label: '⌥⌘G');
      final m = const MacPrefs(
        menuBar: true,
        notch: true,
        hotKey: k,
      ).toChannel();
      expect(m['menuBar'], isTrue);
      expect(m['notch'], isTrue);
      expect(m['hideDock'], isFalse);
      expect(m['hotKey'], {'keyCode': 5, 'modifiers': 2304, 'label': '⌥⌘G'});
    });
  });

  group('MacHotKey.fromMap', () {
    test('reads a recorded shortcut', () {
      final k = MacHotKey.fromMap({
        'keyCode': 5,
        'modifiers': 2304,
        'label': '⌥⌘G',
      });
      expect(k?.keyCode, 5);
      expect(k?.label, '⌥⌘G');
    });

    test('refuses junk and shortcuts without a modifier', () {
      expect(MacHotKey.fromMap(null), isNull);
      expect(MacHotKey.fromMap('x'), isNull);
      expect(MacHotKey.fromMap({'keyCode': 5}), isNull);
      expect(
        MacHotKey.fromMap({'keyCode': 5, 'modifiers': 0, 'label': 'G'}),
        isNull,
      );
    });
  });

  group('macRouteAllowed', () {
    test('allows the routes the native pieces use', () {
      for (final r in [
        '/home',
        '/search',
        '/search?q=karma',
        '/gita?verse=bg-02-047',
        '/gita?verse=bg-01-016-018',
        '/quick?type=com.onescrollgita.app.quick.start-listening',
        '/quick?type=com.onescrollgita.app.quick.todays-verse',
      ]) {
        expect(macRouteAllowed(r), isTrue, reason: r);
      }
    });

    test('refuses everything else', () {
      for (final r in [
        '',
        '/sadhak',
        '/shravan',
        '/player',
        '/profile/account',
        '/gita?verse=2.47',
        '/gita?verse=bg-02-047&x=1',
        '/quick?type=evil',
        'https://example.com',
      ]) {
        expect(macRouteAllowed(r), isFalse, reason: r);
      }
    });
  });
}
