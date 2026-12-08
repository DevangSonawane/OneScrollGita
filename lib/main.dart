import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:play_install_referrer/play_install_referrer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/router.dart';
import 'application/mac_providers.dart';
import 'application/core_providers.dart';
import 'application/library_providers.dart';
import 'application/reminder_providers.dart';
import 'application/streak_providers.dart';
import 'application/study_providers.dart';
import 'application/ui_providers.dart';
import 'application/widget_sync.dart';
import 'core/config/app_links.dart';
import 'core/config/audio_config.dart';
import 'core/config/auth_config.dart';
import 'core/design/glass.dart' show fullGlassSupported;
import 'data/auth/auth_gateway.dart';
import 'data/settings/settings_repository.dart';
import 'data/notifications/notification_service.dart';
import 'data/settings/mac_prefs_repository.dart';
import 'data/user/activity_repository.dart';
import 'data/user/database.dart';
import 'data/user/study_repository.dart';
import 'data/user/user_data_repository.dart';
import 'domain/verse_navigation.dart';
import 'core/utils/apple_platform.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  _registerFontLicences();

  // Shravan: lock-screen controls and background play (PRD_v4).
  if (AudioConfig.baseUrl.isNotEmpty &&
      (defaultTargetPlatform == TargetPlatform.android || isApplePlatform)) {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.onescrollgita.app.shravan',
      androidNotificationChannelName: 'Shravan playback',
      androidNotificationOngoing: true,
    );
  }

  // Optional account (PRD_v9): only when the build has a Supabase project.
  // Restores a saved session from the phone; works offline.
  if (AuthConfig.enabled) await SupabaseAuthGateway.initialize();

  final prefs = await SharedPreferences.getInstance();
  final db = await AppDatabase.open();
  final container = ProviderContainer(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(SettingsRepository(prefs)),
      macPrefsRepositoryProvider.overrideWithValue(MacPrefsRepository(prefs)),
      userDataRepositoryProvider.overrideWithValue(UserDataRepository(db)),
      activityRepositoryProvider.overrideWithValue(ActivityRepository(db)),
      studyRepositoryProvider.overrideWithValue(StudyRepository(db)),
      if (defaultTargetPlatform == TargetPlatform.android || isApplePlatform)
        notificationServiceProvider.overrideWithValue(
          LocalNotificationService(),
        ),
    ],
  );

  runApp(
    UncontrolledProviderScope(container: container, child: const GitaApp()),
  );

  // Not awaited: the first readable verse must not wait for these.
  if (fullGlassSupported) LiquidGlass.precache().ignore();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    container.read(libraryControllerProvider.notifier).purgeOrphans().ignore();
    _openSharedVerseAfterInstall(container, prefs).ignore();
  });
}

/// Someone who installed from a shared verse link lands on that verse.
/// Google Play hands the link's `referrer` to the app; read it once. On iOS
/// the App Clip leaves the verse in the App Group, read once and cleared.
Future<void> _openSharedVerseAfterInstall(
  ProviderContainer container,
  SharedPreferences prefs,
) async {
  const handledKey = 'installReferrerHandled';
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    // The App Clip (PRD_v17) leaves the verse it showed in the App Group.
    try {
      final id = await container
          .read(homeWidgetRepositoryProvider)
          .takeClipVerse();
      if (id != null) openSharedVerse(container, id);
    } catch (_) {
      // No App Group value: nothing to open.
    }
    return;
  }
  if (defaultTargetPlatform != TargetPlatform.android) return;
  if (prefs.getBool(handledKey) ?? false) return;
  await prefs.setBool(handledKey, true);
  try {
    final details = await PlayInstallReferrer.installReferrer;
    final id = AppLinks.verseFromReferrer(details.installReferrer);
    if (id != null) openSharedVerse(container, id);
  } catch (_) {
    // No Play services (sideloaded, emulator): nothing to open.
  }
}

/// Opens [id] in the reader: now, or when first launch ends (Begin goes to
/// the reader instead). Ignores anything that is not a verse id.
@visibleForTesting
void openSharedVerse(ProviderContainer container, String id) {
  if (parseVerseId(id) == null) return;
  container.read(readerJumpProvider.notifier).request(id);
  if (container.read(settingsProvider).firstLaunchDone) {
    container.read(routerProvider).go('/gita');
  }
}

void _registerFontLicences() {
  const fonts = {
    'Literata': 'Literata-OFL.txt',
    'Noto Serif Devanagari': 'NotoSerifDevanagari-OFL.txt',
    'Inter': 'Inter-OFL.txt',
    'Tiro Devanagari Sanskrit': 'TiroDevanagariSanskrit-OFL.txt',
  };
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(:key, :value) in fonts.entries) {
      final text = await rootBundle.loadString('assets/fonts/licences/$value');
      yield LicenseEntryWithLineBreaks([key], text);
    }
  });
}
