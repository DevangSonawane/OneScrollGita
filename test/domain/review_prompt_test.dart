import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/domain/review_prompt.dart';
import 'package:versescroll/domain/streak.dart';

StreakStats streak(int n) => StreakStats(
  currentStreak: n,
  longestStreak: n,
  totalDays: n,
  totalVerses: n,
  todayCounted: true,
  lastSevenDays: const [false, false, false, false, false, false, true],
);

void main() {
  const rule = ReviewPromptRule();
  const today = '2026-12-20';

  test('not before a 3-day streak', () {
    expect(
      rule.shouldAsk(stats: streak(2), today: today, timesAsked: 0),
      isFalse,
    );
  });

  test('asks on a 3-day streak when never asked', () {
    expect(
      rule.shouldAsk(stats: streak(3), today: today, timesAsked: 0),
      isTrue,
    );
  });

  test('never more than 3 times', () {
    expect(
      rule.shouldAsk(
        stats: streak(30),
        today: today,
        timesAsked: 3,
        lastAskedDate: '2025-01-01',
      ),
      isFalse,
    );
  });

  test('waits 120 days between asks', () {
    expect(
      rule.shouldAsk(
        stats: streak(10),
        today: today,
        timesAsked: 1,
        lastAskedDate: '2026-09-01',
      ),
      isFalse,
    );
    expect(
      rule.shouldAsk(
        stats: streak(10),
        today: today,
        timesAsked: 1,
        lastAskedDate: '2026-08-22',
      ),
      isTrue,
    );
  });

  test('a last-asked date in the future counts as recent', () {
    expect(
      rule.shouldAsk(
        stats: streak(10),
        today: today,
        timesAsked: 1,
        lastAskedDate: '2027-01-05',
      ),
      isFalse,
    );
  });

  test('a malformed last-asked date is ignored', () {
    expect(
      rule.shouldAsk(
        stats: streak(5),
        today: today,
        timesAsked: 1,
        lastAskedDate: 'garbage',
      ),
      isTrue,
    );
  });
}
