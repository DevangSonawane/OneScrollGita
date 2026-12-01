import 'dart:math' as math;

import 'local_date.dart';

/// Smart Stack timing (docs/PRD_v17.md section 2): when the verse of the
/// day and Listen widgets should rise in an iOS Smart Stack. Pure Dart.

/// How many recent verses opened count towards the usual reading time.
const smartStackReadSamples = 20;

/// How many recent listening starts count towards the usual listening time.
const smartStackListenSamples = 14;

/// Fewer times than this and there is no "usual" time yet.
const smartStackMinSamples = 3;

/// The reading moment when nothing better is known: 07:00.
const smartStackDefaultRead = 7 * 60;

const _minutesPerDay = 24 * 60;

/// Minutes after local midnight of [t].
int minuteOfDay(DateTime t) => t.hour * 60 + t.minute;

/// The usual time of day of [minutes] (minutes after midnight): their
/// circular mean, so 23:50 and 00:10 give 00:00. Null with fewer than
/// [smartStackMinSamples] times, or when they cancel out (no usual time).
int? usualMinute(Iterable<int> minutes) {
  final list = minutes.toList();
  if (list.length < smartStackMinSamples) return null;
  var x = 0.0, y = 0.0;
  for (final m in list) {
    final a = 2 * math.pi * (m % _minutesPerDay) / _minutesPerDay;
    x += math.cos(a);
    y += math.sin(a);
  }
  if (math.sqrt(x * x + y * y) / list.length < 1e-6) return null;
  var a = math.atan2(y, x);
  if (a < 0) a += 2 * math.pi;
  return (a * _minutesPerDay / (2 * math.pi)).round() % _minutesPerDay;
}

/// The reading moment: the usual time of the [recentReads] (newest first;
/// only the first [smartStackReadSamples] count), else the [reminder] time
/// when reminders are on, else [smartStackDefaultRead].
int readMoment(List<DateTime> recentReads, {TimeOfDayHm? reminder}) =>
    usualMinute(recentReads.take(smartStackReadSamples).map(minuteOfDay)) ??
    (reminder == null
        ? smartStackDefaultRead
        : reminder.hour * 60 + reminder.minute);

/// The listening moment from the recent listening starts (minutes after
/// midnight, newest first), or null: the Listen widget never asks to rise.
int? listenMoment(List<int> recentStarts) =>
    usualMinute(recentStarts.take(smartStackListenSamples));

/// [starts] with [minute] added at the front, kept to
/// [smartStackListenSamples].
List<int> addListenStart(List<int> starts, int minute) =>
    [minute, ...starts].take(smartStackListenSamples).toList();
