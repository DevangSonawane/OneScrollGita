import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/auth_providers.dart';
import '../../application/core_providers.dart';
import '../../application/library_providers.dart';
import '../../application/premium_providers.dart';
import '../../application/study_providers.dart';
import '../../application/reminder_providers.dart';
import '../../application/ui_providers.dart';
import '../../core/design/components.dart';
import '../../core/design/glass_nav_bar.dart';
import '../../core/design/tokens.dart';
import '../../core/design/typography.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/premium.dart';
import '../../domain/trainer/trainer.dart';
import '../../application/streak_providers.dart';
import '../account/account_screen.dart';
import '../common/common_widgets.dart';
import '../../app/desktop_layout.dart';
import '../home/home_extras.dart' show PlanBanners, PlanBannerRow;
import '../study/journal_screens.dart';
import '../study/notebook_export.dart';
import '../trainer/trainer_entry.dart';
import '../streak/streak_card.dart';
import '../purport/purport_screen.dart' show TextSizeSlider;
import '../../core/config/build_flags.dart';
import '../../core/utils/apple_platform.dart';

/// Profile (PRD 5.7): a quiet local library plus settings, and the
/// optional account (PRD_v9).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    ref.listenManual(tabReselectProvider, (_, next) {
      if (next.tab == 2 && _scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: AppDurations.base,
          curve: AppCurves.position,
        );
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _clearHistory() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Clear your reading history?',
      message: 'Favourites and bookmarks are kept.',
      confirmLabel: 'Clear',
    );
    if (ok) await ref.read(libraryControllerProvider.notifier).clearHistory();
  }

  Future<void> _clearSearchHistory() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Clear your search history?',
      message: 'Recent searches are removed from this phone.',
      confirmLabel: 'Clear',
    );
    if (ok) await ref.read(activityRepositoryProvider).clearSearchHistory();
  }

  String _trainerSubtitle(WidgetRef ref) {
    final due = ref.watch(dueReviewsProvider).length;
    final learned = (ref.watch(shlokaProgressProvider).value ?? const [])
        .where((s) => s.status != ShlokaStatus.learning)
        .length;
    if (due > 0) return due == 1 ? '1 review due' : '$due reviews due';
    if (learned > 0) {
      return learned == 1 ? '1 verse learned' : '$learned verses learned';
    }
    return 'Learn verses by heart';
  }

  Widget? _lockIf(bool locked, AppColors c) => locked
      ? Icon(LucideIcons.lock, size: IconSizes.small - 2, color: c.textTertiary)
      : null;

  Future<void> _setPretend(bool v) =>
      ref.read(entitlementProvider.notifier).setPretendPremium(v);

  Future<void> _resetAll() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Reset all saved data?',
      message:
          'This removes your favourites, bookmarks, reading history, '
          'reading streak, reminders, search history, notes, highlights, '
          'journal, learning progress, settings and resume position from '
          'this phone. It cannot be undone. A Sadhak purchase is kept.',
      confirmLabel: 'Reset',
      destructive: true,
    );
    if (ok) await ref.read(libraryControllerProvider.notifier).resetAll();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    int count(AsyncValue<List<Object>> v) => v.value?.length ?? 0;
    // Rebuilds when the entitlement changes, so the debug switch follows it.
    ref.watch(entitlementProvider);
    final isPremium = ref.watch(isPremiumProvider);
    ref.watch(shravanEntitlementProvider);
    final pretendShravan =
        previewBuild &&
        ref.read(settingsRepositoryProvider).pretendFor(Package.shravan);
    final pretendPremium =
        previewBuild && ref.read(settingsRepositoryProvider).pretendPremium;

    final top = <Widget>[
      const TabHeading(
        title: 'Your library',
        subtitle: 'Saved on this device only',
      ),
      const SizedBox(height: Space.s12),
      const StreakCard(),
      const SizedBox(height: Space.s12),
      // Owner, 2026-11-24: the same plan banners as Home.
      const PlanBanners(),
      const SizedBox(height: Space.s8),
      const ContinueRow(),
      const SizedBox(height: Space.s8),
    ];
    final library = <Widget>[
      for (final (label, path, n) in [
        ('Favourites', 'favourites', count(ref.watch(favouritesProvider))),
        ('Bookmarks', 'bookmarks', count(ref.watch(bookmarksProvider))),
        ('History', 'history', count(ref.watch(historyProvider))),
      ])
        SettingsRow(
          title: label,
          trailing: Text('$n', style: ui.label(color: c.textSecondary)),
          onTap: () => context.go('/profile/$path'),
        ),
      const _ProfileSectionHeader('STUDY'),
      SettingsRow(
        title: 'Shloka trainer',
        subtitle: _trainerSubtitle(ref),
        onTap: () => openTrainerHome(context),
      ),
      SettingsRow(
        title: 'Highlights',
        trailing: Text(
          '${count(ref.watch(highlightsProvider))}',
          style: ui.label(color: c.textSecondary),
        ),
        onTap: () => context.go('/profile/highlights'),
      ),
      SettingsRow(
        title: 'My notes',
        trailing: Text(
          '${count(ref.watch(notesProvider))}',
          style: ui.label(color: c.textSecondary),
        ),
        onTap: () => context.go('/profile/notes'),
      ),
      SettingsRow(
        title: 'Journal',
        trailing: _lockIf(!isPremium, c),
        onTap: () => openJournal(context, ref),
      ),
      SettingsRow(
        title: 'Export my Gita notebook',
        subtitle: 'Notes, highlights and journal as a PDF',
        trailing: _lockIf(!isPremium, c),
        onTap: () => openNotebookExport(context, ref),
        divider: false,
      ),
    ];
    final settingsList = <Widget>[
      const _ProfileSectionHeader('READING'),
      SettingsRow(
        title: 'Translation',
        below: SegmentedChoice<String>(
          value: settings.languageCode,
          choices: const [
            Choice('en', 'English'),
            Choice('hi', 'हिन्दी', semanticLabel: 'Hindi'),
          ],
          onChanged: notifier.setLanguage,
        ),
      ),
      SettingsRow(
        title: 'Theme',
        below: SegmentedChoice<AppThemeMode>(
          value: settings.themeMode,
          choices: const [
            Choice(AppThemeMode.system, 'System'),
            Choice(AppThemeMode.light, 'Light'),
            Choice(AppThemeMode.dark, 'Dark'),
          ],
          onChanged: notifier.setThemeMode,
        ),
      ),
      SettingsRow(
        title: 'Text size',
        below: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextSizeSlider(
              step: settings.textScaleStep,
              onChanged: notifier.setTextScaleStep,
            ),
            Text(
              'Reading text will look like this.',
              style: ReadingStyles(c, settings.readingScale).translation('en'),
            ),
          ],
        ),
      ),
      SettingsRow(
        title: 'Reminders',
        subtitle:
            ref.watch(
              reminderControllerProvider.select(
                (r) => r.settings.remindersEnabled,
              ),
            )
            ? 'On'
            : 'Off',
        onTap: () => context.go('/profile/reminders'),
      ),
      if (isMacOS)
        SettingsRow(
          title: 'Mac',
          subtitle: 'Menu bar, notch panel and search shortcut',
          onTap: () => context.go('/profile/mac'),
        ),
      SettingsRow(
        title: 'Simplified glass',
        subtitle: 'Solid controls instead of glass',
        trailing: AppSwitch(
          label: 'Simplified glass',
          value: settings.simplifiedGlass,
          onChanged: notifier.setSimplifiedGlass,
        ),
        onTap: () => notifier.setSimplifiedGlass(!settings.simplifiedGlass),
        showChevron: false,
        divider: false,
      ),
      if (ref.watch(authGatewayProvider).available) ...[
        const _ProfileSectionHeader('ACCOUNT'),
        if (ref.watch(currentUserProvider) case final user?) ...[
          SettingsRow(
            title: 'Account',
            subtitle: user.displayName,
            onTap: () => context.go('/profile/account'),
          ),
          SettingsRow(
            title: 'Sign out',
            onTap: () => confirmSignOut(context, ref),
            showChevron: false,
          ),
          SettingsRow(
            title: 'Delete account',
            destructive: true,
            onTap: () => confirmDeleteAccount(context, ref),
            showChevron: false,
            divider: false,
          ),
        ] else
          SettingsRow(
            title: 'Sign in',
            subtitle: 'With Apple or Google',
            onTap: () => context.go('/profile/account'),
            divider: false,
          ),
      ],
      const _ProfileSectionHeader('ABOUT'),
      SettingsRow(
        title: 'About and credits',
        subtitle: 'Source text, privacy and licences',
        onTap: () => context.go('/profile/about'),
        divider: previewBuild,
      ),
      if (previewBuild) ...[
        if (ownerPreview)
          const SettingsRow(
            title: 'Owner preview build',
            subtitle:
                'Listen and test switches are on. Never upload '
                'this build to a store.',
            destructive: true,
          ),
        SettingsRow(
          title: 'Show the streak pill (test)',
          subtitle: 'The glass pill that drops in from the top',
          onTap: () {
            final stats = ref.read(streakStatsProvider);
            final n = stats.currentStreak < 1 ? 1 : stats.currentStreak;
            ref
                .read(streakPopupProvider.notifier)
                .show(
                  StreakPopupData(
                    // A fresh serial each tap, so it shows again.
                    serial: DateTime.now().millisecondsSinceEpoch,
                    title: 'Good work',
                    body: '',
                    streakLine: streakLine(n),
                    stats: stats,
                  ),
                );
          },
        ),
        SettingsRow(
          title: 'Test sign-up again (debug)',
          subtitle:
              'Signs out and restarts first launch. Your '
              'reading and notes stay.',
          onTap: () async {
            await ref.read(authControllerProvider.notifier).signOut();
            await ref.read(settingsProvider.notifier).restartFirstLaunch();
          },
        ),
        if (kDebugMode)
          SettingsRow(
            title: 'Typography specimen (debug)',
            onTap: () => context.go('/profile/specimen'),
          ),
        SettingsRow(
          title: 'Pretend Shravan (debug)',
          subtitle: 'Unlocks Listen in debug builds only.',
          trailing: AppSwitch(
            label: 'Pretend Shravan (debug)',
            value: pretendShravan,
            onChanged: (v) => ref
                .read(shravanEntitlementProvider.notifier)
                .setPretendPremium(v),
          ),
          onTap: () => ref
              .read(shravanEntitlementProvider.notifier)
              .setPretendPremium(!pretendShravan),
          showChevron: false,
        ),
        SettingsRow(
          title: 'Pretend premium (debug)',
          subtitle: 'Debug builds only. Never in release.',
          trailing: AppSwitch(
            label: 'Pretend premium (debug)',
            value: pretendPremium,
            onChanged: _setPretend,
          ),
          onTap: () => _setPretend(!pretendPremium),
          showChevron: false,
          divider: false,
        ),
      ],
      const _ProfileSectionHeader('YOUR DATA'),
      SettingsRow(
        title: 'Clear reading history',
        subtitle: 'Your reading streak is kept',
        onTap: _clearHistory,
        showChevron: false,
      ),
      SettingsRow(
        title: 'Clear search history',
        onTap: _clearSearchHistory,
        showChevron: false,
      ),
      SettingsRow(
        title: 'Reset all saved data',
        destructive: true,
        onTap: _resetAll,
        divider: false,
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.readingSide,
          Space.s8,
          Space.readingSide,
          Space.s24,
        ),
        child: Text(
          'Your favourites, bookmarks, history, streak and searches '
          'are stored only on this phone and are not synced. '
          'Uninstalling the app removes them.',
          style: ui.body(size: 13),
        ),
      ),
    ];

    if (useSidebar(context)) {
      return _desktop(context, library, settingsList);
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: NavHideOnScroll(
          child: ContentWidth(
            child: ListView(
              controller: _scroll,
              padding: EdgeInsets.only(bottom: navBarInset(context)),
              children: [...top, ...library, ...settingsList],
            ),
          ),
        ),
      ),
    );
  }

  /// The Mac (PRD_v18 section 3): the plan banners side by side, then the
  /// library and study on the left and the settings on the right, each
  /// section in its own card like the Mac's System Settings.
  Widget _desktop(
    BuildContext context,
    List<Widget> library,
    List<Widget> settingsList,
  ) {
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StreakCard(),
        const SizedBox(height: Space.s12),
        const ContinueRow(),
        ..._groups([const _ProfileSectionHeader('LIBRARY'), ...library]),
      ],
    );
    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _groups(settingsList),
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          controller: _scroll,
          child: DesktopPage(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const TabHeading(
                  title: 'Your library',
                  subtitle: 'Saved on this Mac only',
                ),
                const SizedBox(height: Space.s16),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: Space.readingSide),
                  child: PlanBannerRow(),
                ),
                const SizedBox(height: Space.s16),
                LayoutBuilder(
                  builder: (context, box) {
                    if (box.maxWidth < DesktopMetrics.twoColumnMinWidth) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [left, right],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: left),
                        const SizedBox(width: DesktopMetrics.columnGap),
                        Expanded(flex: 6, child: right),
                      ],
                    );
                  },
                ),
                const SizedBox(height: Space.s48),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Splits rows at their section headers; each section becomes a card.
List<Widget> _groups(List<Widget> rows) {
  final out = <Widget>[];
  var current = <Widget>[];
  void flush() {
    if (current.isEmpty) return;
    out.add(_SettingsCard(children: current));
    current = <Widget>[];
  }

  for (final w in rows) {
    if (w is _ProfileSectionHeader) {
      flush();
      out.add(w);
    } else {
      current.add(w);
    }
  }
  flush();
  return out;
}

/// One settings section on the Mac: a calm card (never glass).
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(
        Space.readingSide,
        Space.s4,
        Space.readingSide,
        0,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Radii.input),
        border: Border.all(color: c.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// Tighter section rhythm for the settings-heavy Profile screen.
class _ProfileSectionHeader extends StatelessWidget {
  const _ProfileSectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SectionHeader(
    text,
    padding: const EdgeInsets.fromLTRB(
      Space.readingSide,
      Space.s16,
      Space.readingSide,
      Space.s4,
    ),
  );
}
