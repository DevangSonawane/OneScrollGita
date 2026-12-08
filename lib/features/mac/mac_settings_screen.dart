import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/mac_providers.dart';
import '../../core/design/components.dart';
import '../../core/design/glass_nav_bar.dart';
import '../../core/design/tokens.dart';
import '../../core/design/typography.dart';
import '../reminders/reminders_screen.dart' show ContentWidthList;

/// Profile > Mac (PRD_v18 section 2). Everything is off until turned on
/// here (owner, 2026-12-08). Mac only.
class MacSettingsScreen extends ConsumerStatefulWidget {
  const MacSettingsScreen({super.key});

  @override
  ConsumerState<MacSettingsScreen> createState() => _MacSettingsScreenState();
}

class _MacSettingsScreenState extends ConsumerState<MacSettingsScreen> {
  bool _recording = false;

  Future<void> _record() async {
    setState(() => _recording = true);
    await ref.read(macPrefsProvider.notifier).recordHotKey();
    if (mounted) setState(() => _recording = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    final p = ref.watch(macPrefsProvider);
    final ctl = ref.read(macPrefsProvider.notifier);

    Widget note(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.readingSide,
        Space.s8,
        Space.readingSide,
        Space.s8,
      ),
      child: Text(text, style: ui.body(size: 13)),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Mac')),
      body: ContentWidthList(
        bottom: navBarInset(context),
        children: [
          SettingsRow(
            title: 'Menu bar icon',
            subtitle:
                "Today's verse, your streak and listening, from the "
                'menu bar',
            trailing: AppSwitch(
              label: 'Menu bar icon',
              value: p.menuBar,
              onChanged: ctl.setMenuBar,
            ),
            onTap: () => ctl.setMenuBar(!p.menuBar),
            showChevron: false,
          ),
          if (p.menuBar)
            SettingsRow(
              title: 'Hide Dock icon',
              subtitle: 'Keep One Scroll Gita in the menu bar only',
              trailing: AppSwitch(
                label: 'Hide Dock icon',
                value: p.hideDock,
                onChanged: ctl.setHideDock,
              ),
              onTap: () => ctl.setHideDock(!p.hideDock),
              showChevron: false,
            ),
          SettingsRow(
            title: 'Notch panel',
            subtitle:
                "Point at the notch to see today's verse; shows what "
                'is playing',
            trailing: AppSwitch(
              label: 'Notch panel',
              value: p.notch,
              onChanged: ctl.setNotch,
            ),
            onTap: () => ctl.setNotch(!p.notch),
            showChevron: false,
          ),
          note(
            'The notch panel appears only on Macs with a notch, on the '
            'built-in display.',
          ),
          SettingsRow(
            title: 'Search shortcut',
            subtitle: _recording
                ? 'Press the keys now (Esc to cancel)'
                : p.hotKey == null
                ? 'Off. Set one to search the Gita from any app'
                : p.hotKey!.label,
            onTap: _recording ? null : _record,
            trailing: p.hotKey == null || _recording
                ? null
                : TextButton(
                    onPressed: ctl.clearHotKey,
                    child: const Text('Clear'),
                  ),
            showChevron: false,
            divider: false,
          ),
          note('Use at least one of ⌘, ⌥ or ⌃, for example ⌥⌘G.'),
        ],
      ),
    );
  }
}
