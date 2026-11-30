import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:versescroll/application/core_providers.dart';
import 'package:versescroll/application/review_providers.dart';
import 'package:versescroll/application/scripture_providers.dart';
import 'package:versescroll/application/streak_providers.dart';
import 'package:versescroll/data/settings/settings_repository.dart';
import 'package:versescroll/domain/streak.dart';

import '../fakes/fake_store_review.dart';

StreakStats streak(int n) => StreakStats(
  currentStreak: n,
  longestStreak: n,
  totalDays: n,
  totalVerses: n * 10,
  todayCounted: true,
  lastSevenDays: const [false, false, false, false, false, false, true],
);

class _FixedToday extends TodayNotifier {
  @override
  DateTime build() => DateTime(2026, 12, 20);
}

Future<(ProviderContainer, FakeStoreReview, SettingsRepository)> setUpWith(
  int streakDays, {
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final repo = SettingsRepository(await SharedPreferences.getInstance());
  final store = FakeStoreReview();
  final c = ProviderContainer(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(repo),
      storeReviewProvider.overrideWithValue(store),
      todayProvider.overrideWith(_FixedToday.new),
      streakStatsProvider.overrideWithValue(streak(streakDays)),
    ],
  );
  addTearDown(c.dispose);
  return (c, store, repo);
}

void main() {
  test('asks on the second reading day and records the ask', () async {
    final (c, store, repo) = await setUpWith(2);
    expect(await c.read(reviewPromptProvider).maybeAsk(), isTrue);
    expect(store.requests, 1);
    expect(repo.reviewAskCount, 1);
    expect(repo.reviewAskedDate, '2026-12-20');
  });

  test('does not ask on the first reading day', () async {
    final (c, store, repo) = await setUpWith(1);
    expect(await c.read(reviewPromptProvider).maybeAsk(), isFalse);
    expect(store.requests, 0);
    expect(repo.reviewAskCount, 0);
  });

  test('does not ask again the same day', () async {
    final (c, store, _) = await setUpWith(5);
    await c.read(reviewPromptProvider).maybeAsk();
    expect(await c.read(reviewPromptProvider).maybeAsk(), isFalse);
    expect(store.requests, 1);
  });

  test('stops after three asks', () async {
    final (c, store, _) = await setUpWith(
      40,
      prefs: {
        SettingsRepository.kReviewAskCount: 3,
        SettingsRepository.kReviewAskedDate: '2025-01-01',
      },
    );
    expect(await c.read(reviewPromptProvider).maybeAsk(), isFalse);
    expect(store.requests, 0);
  });
}
