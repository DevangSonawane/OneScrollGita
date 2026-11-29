import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/features/first_launch/journey_parts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:versescroll/application/widget_sync.dart';
import 'package:versescroll/data/widgets/home_widget_repository.dart';
import 'package:versescroll/app/app.dart';
import 'package:versescroll/features/gita/reader_screen.dart';
import 'package:versescroll/application/audio_providers.dart';
import 'package:versescroll/application/auth_providers.dart';
import 'package:versescroll/application/cinema_sound_providers.dart';
import 'package:versescroll/data/platform/cinema_sounds.dart';
import 'package:versescroll/data/auth/auth_gateway.dart';
import 'package:versescroll/application/core_providers.dart';
import 'package:versescroll/data/audio/audio_catalog.dart';
import 'package:versescroll/data/audio/audio_engine.dart';
import 'package:versescroll/data/audio/manifest_source.dart';
import 'package:versescroll/application/premium_providers.dart';
import 'package:versescroll/application/quick_actions.dart';
import 'package:versescroll/application/review_providers.dart';
import 'package:versescroll/data/platform/quick_actions_channel.dart';
import 'package:versescroll/application/reminder_providers.dart';
import 'package:versescroll/data/notifications/notification_service.dart';
import 'package:versescroll/application/scripture_providers.dart';
import 'package:versescroll/application/streak_providers.dart';
import 'package:versescroll/application/study_providers.dart';
import 'package:versescroll/application/ui_providers.dart';
import 'package:versescroll/data/scripture/scripture_repository.dart';
import 'package:versescroll/data/settings/settings_repository.dart';
import 'package:versescroll/data/content/content_repository.dart';
import 'package:versescroll/data/user/activity_repository.dart';
import 'package:versescroll/data/user/database.dart';
import 'package:versescroll/data/user/study_repository.dart';
import 'package:versescroll/domain/local_date.dart';
import 'package:versescroll/data/user/user_data_repository.dart';
import 'package:versescroll/data/purchases/purchase_gateway.dart';

import 'fakes/fake_purchase_gateway.dart';
import 'fakes/fake_quick_actions_channel.dart';
import 'fakes/fake_store_review.dart';

/// Reads assets straight from disk with synchronous futures, so widget
/// tests under fake time never wait on real I/O.
class DiskAssetBundle extends AssetBundle {
  @override
  Future<ByteData> load(String key) =>
      SynchronousFuture(ByteData.sublistView(File(key).readAsBytesSync()));

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      SynchronousFuture(File(key).readAsStringSync());
}

class TestApp {
  TestApp(this.container, this.db, this.prefs);

  final ProviderContainer container;
  final AppDatabase db;
  final SharedPreferences prefs;

  UserDataRepository get userData => container.read(userDataRepositoryProvider);
}

/// Pumps the full app with an in-memory database and mock preferences.
Future<TestApp> pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefs = const {SettingsRepository.kFirstLaunch: true},
  DateTime? now,
  Size size = const Size(390, 844),
  double textScale = 1.0,
  bool reducedMotion = false,

  /// Off: today's "Good work" popup counts as already shown, so it never
  /// covers buttons a test taps.
  bool streakPopup = false,
  Brightness brightness = Brightness.light,
  GlassMode? glass = GlassMode.solid,
  PurchaseGateway? purchases,

  /// A stand-in for the real manifest (null: the silent preview).
  ManifestSource? audioManifest,

  /// A stand-in for the platform notifications (null: does nothing).
  NotificationService? notifications,

  /// A stand-in for Supabase (null: no account features, as without keys).
  AuthGateway? auth,

  /// A stand-in for iOS Home Screen Quick Actions (null: none).
  QuickActionsChannel? quickActions,

  /// Pretend to be iOS 26+, where the nav is Apple's UIKit tab bar.
  bool nativeTabBar = false,

  /// A stand-in for the home-screen widget store (null: the real one, whose
  /// platform calls fail quietly in tests).
  HomeWidgetRepository? homeWidgets,

  /// A stand-in for the first-launch sounds (null: the real one; without
  /// the owner's files it reports none and plays nothing).
  CinemaSounds? cinemaSounds,
}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  if (reducedMotion) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  }
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  SharedPreferences.setMockInitialValues({
    if (!streakPopup)
      SettingsRepository.kStreakPopupShownDate: dateKey(now ?? DateTime.now()),
    ...prefs,
  });
  final sp = await tester.runAsync(SharedPreferences.getInstance);
  final db = AppDatabase.memory();
  final container = ProviderContainer(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(SettingsRepository(sp!)),
      userDataRepositoryProvider.overrideWithValue(UserDataRepository(db)),
      activityRepositoryProvider.overrideWithValue(
        ActivityRepository(db, clock: now == null ? null : () => now),
      ),
      studyRepositoryProvider.overrideWithValue(
        StudyRepository(db, clock: now == null ? null : () => now),
      ),
      contentRepositoryProvider.overrideWithValue(
        ContentRepository(bundle: DiskAssetBundle()),
      ),
      scriptureRepositoryProvider.overrideWithValue(
        ScriptureRepository(bundle: DiskAssetBundle(), parseInIsolate: false),
      ),
      if (glass != null) glassModeOverrideProvider.overrideWithValue(glass),
      nativeTabBarSupportedProvider.overrideWithValue(nativeTabBar),
      if (now != null) clockProvider.overrideWithValue(() => now),
      todayProvider.overrideWith(_TestToday.new),
      storeReviewProvider.overrideWithValue(FakeStoreReview()),
      // Tests never stream: the silent engine and estimated lengths.
      audioEngineProvider.overrideWith((ref) {
        final e = PretendAudioEngine();
        ref.onDispose(e.dispose);
        return e;
      }),
      audioCatalogProvider.overrideWith(
        (ref) => AudioCatalog(
          ref.watch(scriptureRepositoryProvider),
          manifest: audioManifest,
        ),
      ),
      purchaseGatewayProvider.overrideWithValue(
        purchases ?? FakePurchaseGateway(),
      ),
      if (notifications != null)
        notificationServiceProvider.overrideWithValue(notifications),
      quickActionsChannelProvider.overrideWithValue(
        quickActions ?? FakeQuickActionsChannel(),
      ),
      authGatewayProvider.overrideWithValue(
        auth ?? const DisabledAuthGateway(),
      ),
      if (homeWidgets != null)
        homeWidgetRepositoryProvider.overrideWithValue(homeWidgets),
      if (cinemaSounds != null)
        cinemaSoundsProvider.overrideWithValue(cinemaSounds),
    ],
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.runAsync(db.close);
  });

  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const GitaApp()),
  );
  await settle(tester);
  return TestApp(container, db, sp);
}

/// Lets database streams deliver (they complete on real microtasks) and
/// animations finish.
/// First launch (PRD_v13 revision 2): taps the journey's "next" chevron
/// [times] times (the story beats 0 to 3), letting each glide finish.
Future<void> nextBeat(WidgetTester tester, [int times = 1]) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(find.byTooltip('Next').hitTestable().first);
    await settle(tester, 4);
  }
}

/// First launch: taps [f] on the journey. No ensureVisible: on a PageView
/// it would scroll to another beat.
Future<void> tapJourney(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await settle(tester, 4);
}

/// First launch: taps [f] inside the paper panel, scrolling the panel's
/// own contents first when it is below the fold (small phones, large text).
Future<void> tapInPanel(WidgetTester tester, Finder f) async {
  final scroll = find.descendant(
    of: find.byType(JourneyPanel),
    matching: find.byType(Scrollable),
  );
  if (f.hitTestable().evaluate().isEmpty && scroll.evaluate().isNotEmpty) {
    await tester.scrollUntilVisible(f, 80, scrollable: scroll.first);
  }
  await tapJourney(tester, f);
}

/// First launch: from the opening beat to "Read it." with "Just curious"
/// (verse 2.47).
Future<void> journeyToRead(WidgetTester tester) async {
  await nextBeat(tester, 4);
  await tapJourney(tester, find.text('Continue'));
  await tapJourney(tester, find.text('Just curious'));
}

Future<void> settle(WidgetTester tester, [int rounds = 3]) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Swipes up to the next verse. A verse taller than the screen first
/// scrolls to its end; only a new swipe from there turns the page (PRD_v6),
/// so this swipes again (up to 6 times) until the page changes.
Future<void> swipeToNextVerse(
  WidgetTester tester,
  String Function() currentId,
) async {
  final start = currentId();
  for (var i = 0; i < 6 && currentId() == start; i++) {
    await tester.fling(
      find.byKey(ReaderScreen.scrollKey),
      const Offset(0, -400),
      1500,
    );
    await settle(tester);
  }
}

/// Runs [action] while advancing both real time (database work) and the
/// test clock (providers), so it can finish. Use instead of
/// `tester.runAsync` for controller calls that touch both.
Future<T> drive<T>(WidgetTester tester, Future<T> Function() action) async {
  var done = false;
  late T result;
  Object? error;
  unawaited(
    action().then(
      (v) {
        result = v;
        done = true;
      },
      onError: (Object e) {
        error = e;
        done = true;
      },
    ),
  );
  // Real time for isolates and the database, test time for providers.
  for (var i = 0; i < 400 && !done; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }
  if (error != null) throw error!;
  if (!done) throw StateError('drive: action did not finish');
  return result;
}

/// No midnight timer in tests.
class _TestToday extends TodayNotifier {
  @override
  void scheduleMidnight(DateTime now) {}
}
