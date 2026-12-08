import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:versescroll/data/settings/mac_prefs_repository.dart';
import 'package:versescroll/domain/mac_prefs.dart';

void main() {
  test('Mac settings start off and survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = MacPrefsRepository(prefs);
    expect(repo.load().menuBar, isFalse);
    expect(repo.load().notch, isFalse);
    expect(repo.load().hotKey, isNull);

    await repo.save(
      const MacPrefs(
        menuBar: true,
        hideDock: true,
        notch: true,
        hotKey: MacHotKey(keyCode: 5, modifiers: 2304, label: '⌥⌘G'),
      ),
    );
    final again = MacPrefsRepository(prefs).load();
    expect(again.menuBar, isTrue);
    expect(again.dockHidden, isTrue);
    expect(again.notch, isTrue);
    expect(again.hotKey?.label, '⌥⌘G');

    await repo.save(again.copyWith(clearHotKey: true));
    expect(MacPrefsRepository(prefs).load().hotKey, isNull);
  });

  test('a damaged shortcut is ignored', () async {
    SharedPreferences.setMockInitialValues({MacPrefsRepository.kHotKey: '{'});
    final prefs = await SharedPreferences.getInstance();
    expect(MacPrefsRepository(prefs).load().hotKey, isNull);
  });
}
