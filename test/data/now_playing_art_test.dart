import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/data/audio/now_playing_art.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('chapter from verse and summary ids', () {
    expect(NowPlayingArt.chapterOf('bg-02-047'), 2);
    expect(NowPlayingArt.chapterOf('bg-01-016-018'), 1);
    expect(NowPlayingArt.chapterOf('summary-18'), 18);
    expect(NowPlayingArt.chapterOf('x'), isNull);
  });

  test('copies the bundled cover to a file once', () async {
    final dir = await Directory.systemTemp.createTemp('art');
    addTearDown(() => dir.delete(recursive: true));
    final art = NowPlayingArt(folder: () async => dir);
    final uri = await art.forChapter(2);
    expect(uri, isNotNull);
    final file = File.fromUri(uri!);
    final bundled = await rootBundle.load('assets/chapter_art/ch02.jpg');
    expect(file.lengthSync(), bundled.lengthInBytes);
    expect(file.path, endsWith('now_playing/ch02.jpg'));
    expect(await art.forChapter(2), uri);
  });

  test('a missing cover gives no art, not an error', () async {
    final dir = await Directory.systemTemp.createTemp('art');
    addTearDown(() => dir.delete(recursive: true));
    final art = NowPlayingArt(folder: () async => dir);
    expect(await art.forChapter(99), isNull);
  });
}
