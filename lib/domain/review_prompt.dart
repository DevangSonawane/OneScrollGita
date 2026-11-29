import 'local_date.dart';
import 'streak.dart';

/// When to show the store's own "rate this app" sheet (PRD_v12).
///
/// Only at a calm, happy moment: the reader has a streak of at least
/// [minStreak] days, has been asked fewer than [maxAsks] times, and at
/// least [minDaysBetween] days have passed since the last ask. The store
/// may still decide not to show its sheet; that is fine.
class ReviewPromptRule {
  const ReviewPromptRule({
    this.minStreak = 3,
    this.maxAsks = 3,
    this.minDaysBetween = 120,
  });

  final int minStreak;
  final int maxAsks;
  final int minDaysBetween;

  bool shouldAsk({
    required StreakStats stats,
    required String today,
    required int timesAsked,
    String? lastAskedDate,
  }) {
    if (stats.currentStreak < minStreak) return false;
    if (timesAsked >= maxAsks) return false;
    if (lastAskedDate == null) return true;
    if (parseDateKey(lastAskedDate) == null) return true;
    // A last-asked date in the future (clock moved back) counts as recent.
    final gap = daysBetween(lastAskedDate, today);
    return gap >= minDaysBetween;
  }
}
