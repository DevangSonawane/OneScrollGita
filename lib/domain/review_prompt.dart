import 'local_date.dart';
import 'streak.dart';

/// When to show the store's own "rate this app" sheet (PRD_v12).
///
/// Only at a calm, happy moment: the reader has come back on at least
/// [minReadingDays] different days (not necessarily in a row), has read at
/// least [minVerses] verses, has been asked fewer than [maxAsks] times, and
/// at least [minDaysBetween] days have passed since the last ask. The store
/// may still decide not to show its sheet; that is fine.
///
/// Owner, 2026-11-30: the old 3-day-streak rule was reached by almost no
/// one, so a reader who returns on a second day is asked instead.
class ReviewPromptRule {
  const ReviewPromptRule({
    this.minReadingDays = 2,
    this.minVerses = 10,
    this.maxAsks = 3,
    this.minDaysBetween = 90,
  });

  final int minReadingDays;
  final int minVerses;
  final int maxAsks;
  final int minDaysBetween;

  bool shouldAsk({
    required StreakStats stats,
    required String today,
    required int timesAsked,
    String? lastAskedDate,
  }) {
    if (stats.totalDays < minReadingDays) return false;
    if (stats.totalVerses < minVerses) return false;
    if (timesAsked >= maxAsks) return false;
    if (lastAskedDate == null) return true;
    if (parseDateKey(lastAskedDate) == null) return true;
    // A last-asked date in the future (clock moved back) counts as recent.
    final gap = daysBetween(lastAskedDate, today);
    return gap >= minDaysBetween;
  }
}
