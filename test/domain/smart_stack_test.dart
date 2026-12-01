import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/domain/local_date.dart';
import 'package:versescroll/domain/smart_stack.dart';

void main() {
  group('usualMinute', () {
    test('needs at least three times', () {
      expect(usualMinute([]), isNull);
      expect(usualMinute([420, 430]), isNull);
      expect(usualMinute([420, 430, 440]), 430);
    });

    test('averages across midnight', () {
      // 23:50, 00:00 and 00:10.
      expect(usualMinute([1430, 0, 10]), 0);
      // 23:40, 23:50 and 00:10: about 23:53.
      expect(usualMinute([1420, 1430, 10]), 1433);
    });

    test('times that cancel out have no usual time', () {
      expect(usualMinute([0, 480, 960]), isNull);
    });
  });

  group('readMoment', () {
    DateTime at(int h, int m) => DateTime(2026, 12, 1, h, m);

    test('the usual reading time of recent verses', () {
      expect(readMoment([at(21, 0), at(21, 20), at(20, 40)]), 21 * 60);
    });

    test('only the latest verses count', () {
      final reads = [
        for (var i = 0; i < smartStackReadSamples; i++) at(6, 0),
        for (var i = 0; i < 50; i++) at(22, 0),
      ];
      expect(readMoment(reads), 6 * 60);
    });

    test('falls back to the reminder time, then 07:00', () {
      expect(
        readMoment([at(9, 0)], reminder: const TimeOfDayHm(5, 30)),
        5 * 60 + 30,
      );
      expect(readMoment([]), smartStackDefaultRead);
      expect(smartStackDefaultRead, 7 * 60);
    });
  });

  test('listenMoment: none until three starts', () {
    expect(listenMoment([1200, 1210]), isNull);
    expect(listenMoment([1200, 1210, 1220]), 1210);
  });

  test('addListenStart keeps the newest times', () {
    var starts = <int>[];
    for (var i = 0; i < smartStackListenSamples + 5; i++) {
      starts = addListenStart(starts, i);
    }
    expect(starts.length, smartStackListenSamples);
    expect(starts.first, smartStackListenSamples + 4);
  });

  test('minuteOfDay', () {
    expect(minuteOfDay(DateTime(2026, 12, 1, 18, 45)), 18 * 60 + 45);
  });
}
