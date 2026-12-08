import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/audio_providers.dart';
import '../application/core_providers.dart';
import '../core/config/audio_config.dart';
import '../core/design/tokens.dart';
import '../core/utils/apple_platform.dart';
import '../domain/models/app_settings.dart';
import '../domain/quick_action.dart';
import 'router.dart';

/// The Mac's native menu bar (PRD_v18 section 3). Every item is a route the
/// app already has, or an existing setting; shortcuts are shown in the
/// menus so they can be found. Elsewhere this adds nothing.
class MacMenus extends ConsumerWidget {
  const MacMenus({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isMacOS) return child;
    final ready = ref.watch(settingsProvider.select((s) => s.firstLaunchDone));
    final step = ref.watch(settingsProvider.select((s) => s.textScaleStep));
    final settings = ref.read(settingsProvider.notifier);
    final listen = AudioConfig.enabled;
    final playing =
        listen &&
        ref.watch(audioControllerProvider.select((s) => s.active && s.playing));

    // Until first launch is done the welcome flow owns the window.
    VoidCallback? go(String route) =>
        ready ? () => ref.read(routerProvider).go(route) : null;
    VoidCallback? quick(QuickAction a) => go('/quick?type=${a.type}');
    VoidCallback? audio(void Function(AudioController c) f) => ready
        ? () {
            final s = ref.read(audioControllerProvider);
            if (s.kind == AudioKind.chapter && s.active) {
              f(ref.read(audioControllerProvider.notifier));
            } else {
              // Nothing loaded: Start Listening decides (paywall without
              // Shravan), as everywhere else.
              quick(QuickAction.startListening)?.call();
            }
          }
        : null;

    const cmd = true;
    return PlatformMenuBar(
      menus: [
        PlatformMenu(
          label: 'One Scroll Gita',
          menus: [
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: 'About One Scroll Gita',
                  onSelected: go('/profile/about'),
                ),
              ],
            ),
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: 'Settings…',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.comma,
                    meta: cmd,
                  ),
                  onSelected: go('/profile'),
                ),
              ],
            ),
            const PlatformMenuItemGroup(
              members: [
                PlatformProvidedMenuItem(
                  type: PlatformProvidedMenuItemType.servicesSubmenu,
                ),
              ],
            ),
            const PlatformMenuItemGroup(
              members: [
                PlatformProvidedMenuItem(
                  type: PlatformProvidedMenuItemType.hide,
                ),
                PlatformProvidedMenuItem(
                  type: PlatformProvidedMenuItemType.hideOtherApplications,
                ),
                PlatformProvidedMenuItem(
                  type: PlatformProvidedMenuItemType.showAllApplications,
                ),
              ],
            ),
            const PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.quit,
            ),
          ],
        ),
        PlatformMenu(
          label: 'File',
          menus: [
            PlatformMenuItem(
              label: 'Export Notebook as PDF…',
              shortcut: const SingleActivator(
                LogicalKeyboardKey.keyE,
                meta: cmd,
                shift: true,
              ),
              onSelected: go('/notebook'),
            ),
          ],
        ),
        PlatformMenu(
          label: 'View',
          menus: [
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: 'Bigger Text',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.equal,
                    meta: cmd,
                  ),
                  onSelected: step < readingScaleSteps.length - 1
                      ? () => settings.setTextScaleStep(step + 1)
                      : null,
                ),
                PlatformMenuItem(
                  label: 'Smaller Text',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.minus,
                    meta: cmd,
                  ),
                  onSelected: step > 0
                      ? () => settings.setTextScaleStep(step - 1)
                      : null,
                ),
                PlatformMenuItem(
                  label: 'Default Text Size',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.digit0,
                    meta: cmd,
                  ),
                  onSelected: step != defaultTextScaleStep
                      ? () => settings.setTextScaleStep(defaultTextScaleStep)
                      : null,
                ),
              ],
            ),
            const PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.toggleFullScreen,
            ),
          ],
        ),
        PlatformMenu(
          label: 'Go',
          menus: [
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: 'Home',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.digit1,
                    meta: cmd,
                  ),
                  onSelected: go('/home'),
                ),
                PlatformMenuItem(
                  label: 'Gita',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.digit2,
                    meta: cmd,
                  ),
                  onSelected: go('/gita'),
                ),
                if (listen)
                  PlatformMenuItem(
                    label: 'Listen',
                    shortcut: const SingleActivator(
                      LogicalKeyboardKey.digit3,
                      meta: cmd,
                    ),
                    onSelected: go('/listen'),
                  ),
                PlatformMenuItem(
                  label: 'Profile',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.digit4,
                    meta: cmd,
                  ),
                  onSelected: go('/profile'),
                ),
              ],
            ),
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: "Today's Verse",
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.keyT,
                    meta: cmd,
                  ),
                  onSelected: quick(QuickAction.todaysVerse),
                ),
                PlatformMenuItem(
                  label: 'Continue Reading',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.keyR,
                    meta: cmd,
                  ),
                  onSelected: quick(QuickAction.continueReading),
                ),
                PlatformMenuItem(
                  label: 'Random Verse',
                  onSelected: quick(QuickAction.randomVerse),
                ),
                PlatformMenuItem(
                  label: 'Bookmarks',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.keyB,
                    meta: cmd,
                    shift: true,
                  ),
                  onSelected: quick(QuickAction.bookmarks),
                ),
              ],
            ),
            PlatformMenuItem(
              label: 'Search',
              shortcut: const SingleActivator(
                LogicalKeyboardKey.keyF,
                meta: cmd,
              ),
              onSelected: go('/search'),
            ),
          ],
        ),
        if (listen)
          PlatformMenu(
            label: 'Listen',
            menus: [
              PlatformMenuItem(
                label: playing ? 'Pause' : 'Play',
                shortcut: const SingleActivator(
                  LogicalKeyboardKey.keyP,
                  meta: cmd,
                  alt: true,
                ),
                onSelected: audio((c) => c.toggle()),
              ),
              PlatformMenuItem(
                label: 'Next Verse',
                shortcut: const SingleActivator(
                  LogicalKeyboardKey.arrowRight,
                  meta: cmd,
                  alt: true,
                ),
                onSelected: audio((c) => c.nextVerse()),
              ),
              PlatformMenuItem(
                label: 'Previous Verse',
                shortcut: const SingleActivator(
                  LogicalKeyboardKey.arrowLeft,
                  meta: cmd,
                  alt: true,
                ),
                onSelected: audio((c) => c.previousVerse()),
              ),
            ],
          ),
        const PlatformMenu(
          label: 'Window',
          menus: [
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.minimizeWindow,
            ),
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.zoomWindow,
            ),
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.arrangeWindowsInFront,
            ),
          ],
        ),
      ],
      child: child,
    );
  }
}

/// Room for the Mac's traffic lights: the window's content runs under its
/// see-through title bar (PRD_v18 section 3), so pages get it as top
/// padding. The sidebar layout uses its own space instead.
class MacTitleBarInset extends StatelessWidget {
  const MacTitleBarInset({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!isMacOS) return child;
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(
          top: media.padding.top + DesktopMetrics.titleBarInset,
        ),
        viewPadding: media.viewPadding.copyWith(
          top: media.viewPadding.top + DesktopMetrics.titleBarInset,
        ),
      ),
      child: child,
    );
  }
}
