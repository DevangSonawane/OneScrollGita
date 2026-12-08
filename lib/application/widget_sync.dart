import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/platform/widgets_channel.dart';
import '../data/widgets/home_widget_repository.dart';
import '../domain/verse_navigation.dart';
import '../domain/daily_verse.dart';
import '../domain/models/user_items.dart';
import '../domain/local_date.dart';
import '../domain/smart_stack.dart';
import '../domain/streak.dart';
import 'audio_providers.dart';
import 'core_providers.dart';
import 'library_providers.dart';
import 'reminder_providers.dart';
import 'scripture_providers.dart';
import 'streak_providers.dart';

final homeWidgetRepositoryProvider = Provider<HomeWidgetRepository>(
  (_) => HomeWidgetRepository(),
);

final widgetsChannelProvider = Provider<WidgetsChannel>(
  (_) => WidgetsChannel(),
);

/// The streak control in Control Center (ios/VerseWidgets).
const streakControlKind = 'com.onescrollgita.app.control.streak';

/// Keeps the home-screen widgets (Android and iOS) up to date: the verse of the day
/// (the next [dailyDays] days, so it changes at midnight without the app)
/// and the recently read verses.
final widgetSyncProvider = Provider<void>((ref) {
  // The Mac (PRD_v18) answers home_widget's channel itself
  // (macos/Runner/Mac/WidgetStore.swift) for its widgets, menu bar and notch.
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS &&
          defaultTargetPlatform != TargetPlatform.macOS)) {
    return;
  }
  final sync = _WidgetSync(ref);
  ref.listen(todayProvider, (_, _) => sync.daily(), fireImmediately: true);
  ref.listen(languageProvider, (_, _) {
    sync.daily();
    sync.history(ref.read(historyProvider).value);
    sync.listen();
  });
  // The Listen widgets (PRD_v11) show where listening stopped.
  ref.listen(
    audioControllerProvider.select(
      (s) => (
        s.track?.verseId,
        s.kind == AudioKind.chapter && s.active,
        s.playing,
      ),
    ),
    (_, _) => sync.listen(),
    fireImmediately: true,
  );
  // The widget's play/pause button (PRD_v14 section 5): only for audio the
  // app has already loaded, so access was checked here, never in the widget.
  ref.read(widgetsChannelProvider).onToggle(() async {
    final s = ref.read(audioControllerProvider);
    if (s.kind != AudioKind.chapter || !s.active) return false;
    await ref.read(audioControllerProvider.notifier).toggle();
    return true;
  });
  ref.listen(historyProvider, (_, next) {
    sync.history(next.value);
    sync.smartStack();
  }, fireImmediately: true);
  // Smart Stack timing (PRD_v17 section 2): the reminder time is the
  // reading moment until there is a usual time; each chapter play start
  // counts towards the usual listening time.
  ref.listen(
    reminderControllerProvider.select(
      (s) => (s.settings.remindersEnabled, s.settings.reminderTime),
    ),
    (_, _) => sync.smartStack(),
  );
  ref.listen(
    audioControllerProvider.select(
      (s) => s.kind == AudioKind.chapter && s.active && s.playing,
    ),
    (was, now) {
      if (now && was == false) sync.listenStarted();
    },
  );
  // The streak widget (PRD_v14): the days read.
  ref.listen(
    readDaysProvider,
    (_, next) => sync.streak(next.value),
    fireImmediately: true,
  );
  // "Continue reading" starts at the exact place the reader stopped
  // (PRD_v6 section 5), which can change without a new history entry.
  ref.listen(
    settingsProvider.select((s) => s.lastVerseId),
    (_, _) => sync.history(ref.read(historyProvider).value),
  );
});

const dailyDays = 30;
const _historyCount = 4;

class _WidgetSync {
  _WidgetSync(this.ref);

  final Ref ref;
  Future<void>? _dailyRun;

  HomeWidgetRepository get _widgets => ref.read(homeWidgetRepositoryProvider);

  void daily() => _dailyRun = (_dailyRun ?? Future.value()).then(
    (_) => _syncDaily().catchError((Object _) {}),
  );

  Future<void> _syncDaily() async {
    final today = ref.read(todayProvider);
    final lang = ref.read(languageProvider);
    final stamp = '${_date(today)}|$lang|$dailyDays';
    if (await _widgets.dailyStamp() == stamp) return;
    final scripture = ref.read(scriptureRepositoryProvider);
    final total = (await scripture.chapters()).totalEntries;
    final items = <Map<String, String>>[];
    for (var d = 0; d < dailyDays; d++) {
      final day = DateTime(today.year, today.month, today.day + d);
      final entry = await scripture.entryAtGlobalIndex(
        dailyEntryIndex(day, total),
      );
      items.add({
        'date': _date(day),
        'id': entry.id,
        'label': entry.label,
        'text': entry.translation(lang),
      });
    }
    await _widgets.saveDaily(items, stamp);
  }

  Future<void> history(List<SavedItem>? items) async {
    if (items == null) return;
    try {
      final scripture = ref.read(scriptureRepositoryProvider);
      final lang = ref.read(languageProvider);
      final out = <Map<String, String>>[];
      // The resume position first, then recent history without repeats.
      final resume = ref.read(settingsProvider).lastVerseId;
      final ids = <String>{?resume, for (final i in items) i.verseId};
      for (final id in ids) {
        final entry = await scripture.entryById(id);
        if (entry == null) continue;
        out.add({
          'id': entry.id,
          'label': entry.label,
          'text': entry.translation(lang),
        });
        if (out.length == _historyCount) break;
      }
      await _widgets.saveHistory(out);
    } catch (_) {
      // A widget that is a little out of date is fine.
    }
  }

  String? _listenSent;

  /// The last place listened to (or chapter 1): chapter, its title in the
  /// reading language (from the dataset) and the verse label.
  Future<void> listen() async {
    try {
      // What is loaded now (the saved place can lag a moment behind),
      // else where listening last stopped.
      final now = ref.read(audioControllerProvider);
      final saved = ref.read(audioControllerProvider.notifier).lastPlace;
      final live = now.kind == AudioKind.chapter && now.track != null;
      final verseId = live ? now.track!.verseId : saved?.verseId;
      final lang = ref.read(languageProvider);
      final v = verseId == null ? null : parseVerseId(verseId);
      final chapter = v?.chapter ?? saved?.chapter ?? 1;
      final index = await ref.read(scriptureRepositoryProvider).chapters();
      final state = <String, Object>{
        'chapter': chapter,
        'title': index.chapter(chapter).title(lang),
        'label': v == null
            ? ''
            : formatLabel(v.chapter, v.verseStart, v.verseEnd),
        'lang': lang,
        // Loaded in the app: the widget may play and pause in place.
        'active': live && now.active,
        'playing': live && now.active && now.playing,
      };
      final key = state.toString();
      if (key == _listenSent) return;
      _listenSent = key;
      await _widgets.saveListen(state);
    } catch (_) {
      // A widget that is a little out of date is fine.
    }
  }

  String? _smartStackSent;

  /// The reading and listening moments for the Smart Stack (PRD_v17).
  Future<void> smartStack() async {
    try {
      final history = ref.read(historyProvider).value ?? const <SavedItem>[];
      final reminders = ref.read(reminderControllerProvider).settings;
      final read = readMoment([
        for (final i in history) i.at,
      ], reminder: reminders.remindersEnabled ? reminders.reminderTime : null);
      final listen = listenMoment(await _widgets.listenStarts());
      final key = '$read|$listen';
      if (key == _smartStackSent) return;
      _smartStackSent = key;
      await _widgets.saveSmartStack(read: read, listen: listen);
    } catch (_) {
      // A widget that is a little out of date is fine.
    }
  }

  /// Chapter audio started playing: one more listening time.
  Future<void> listenStarted() async {
    try {
      final now = ref.read(clockProvider)();
      final starts = addListenStart(
        await _widgets.listenStarts(),
        minuteOfDay(now),
      );
      await _widgets.saveListenStarts(starts);
      await smartStack();
    } catch (_) {
      // A widget that is a little out of date is fine.
    }
  }

  String? _streakSent;

  Future<void> streak(List<ReadDay>? days) async {
    if (days == null) return;
    try {
      final list = streakWidgetDays(days, dateKey(ref.read(todayProvider)));
      final key = list.join(',');
      if (key == _streakSent) return;
      _streakSent = key;
      await _widgets.saveStreak(list);
      await ref.read(widgetsChannelProvider).reloadControl(streakControlKind);
    } catch (_) {
      // A widget that is a little out of date is fine.
    }
  }

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
