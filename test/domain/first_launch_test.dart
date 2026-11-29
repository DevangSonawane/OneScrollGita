import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/domain/first_launch.dart';
import 'package:versescroll/domain/models/written_content.dart';

/// PRD_v15 section 1: each answer's first verse comes from the bundled
/// themes, never from memory.
void main() {
  final themes = [
    for (final t
        in (jsonDecode(File('assets/search/themes.json').readAsStringSync())
                as Map<String, dynamic>)['themes']
            as List)
      SearchTheme.fromJson(t as Map<String, dynamic>),
  ];

  test('every answer has a theme with a first verse in the dataset', () {
    for (final i in FirstIntent.values) {
      final t = firstThemeFor(i, themes);
      expect(t, isNotNull, reason: i.name);
      expect(firstVerseFor(i, themes), t!.verseIds.first);
    }
  });

  test('the first verses, as listed for review', () {
    expect(
      {for (final i in FirstIntent.values) i.name: firstVerseFor(i, themes)},
      {
        'anxious': 'bg-02-014',
        'lost': 'bg-02-007',
        'grief': 'bg-02-011',
        'purpose': 'bg-07-019',
      },
    );
  });

  test('no answer, or a missing theme, gives null (2.47 is used)', () {
    expect(firstVerseFor(null, themes), isNull);
    expect(firstVerseFor(FirstIntent.anxious, const []), isNull);
  });

  test('the answers are not reviewed yet', () {
    expect(FirstIntent.reviewed, isFalse);
  });
}
