import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/domain/review_prompt.dart';
import 'package:versescroll/domain/streak.dart';

StreakStats streak(int n, {int verses = 20, int? streakDays}) => StreakStats(
  currentStreak: streakDays ?? n,
  longestStreak: streakDays ?? n,
  totalDays: n,
  totalVerses: verses,
  todayCounted: true,
  lastSevenDays: const [false, false, false, false, false, false, true],
);

void main() {
  const rule = ReviewPromptRule();
  const today = '2026-12-20';

  test('not on the first reading day', () {
    expect(
      rule.shouldAsk(stats: streak(1, verses: 50), today: today, timesAsked: 0),
      isFalse,
    );
  });

  test('asks on the second reading day when never asked', () {
    expect(
      rule.shouldAsk(stats: streak(2), today: today, timesAsked: 0),
      isTrue,
    );
  });

  test('the reading days need not be in a row', () {
    expect(
      rule.shouldAsk(
        stats: streak(2, streakDays: 1),
        today: today,
        timesAsked: 0,
      ),
      isTrue,
    );
  });

  test('not before 10 verses read', () {
    expect(
      rule.shouldAsk(stats: streak(3, verses: 9), today: today, timesAsked: 0),
      isFalse,
    );
    expect(
      rule.shouldAsk(stats: streak(3, verses: 10), today: today, timesAsked: 0),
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

  test('waits 90 days between asks', () {
    expect(
      rule.shouldAsk(
        stats: streak(10),
        today: today,
        timesAsked: 1,
        lastAskedDate: '2026-09-22',
      ),
      isFalse,
    );
    expect(
      rule.shouldAsk(
        stats: streak(10),
        today: today,
        timesAsked: 1,
        lastAskedDate: '2026-09-21',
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
