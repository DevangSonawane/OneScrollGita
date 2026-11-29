import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/domain/verse_navigation.dart';

/// PRD_v16: the reference in shared links, both ways.
void main() {
  test('ids to link references', () {
    expect(linkLabelOfId('bg-02-047'), '2.47');
    expect(linkLabelOfId('bg-01-016-018'), '1.16-18');
    expect(linkLabelOfId('bg-18-078'), '18.78');
    expect(linkLabelOfId('summary-2'), isNull);
  });

  test('link references to ids', () {
    expect(verseIdFromLinkLabel('2.47'), 'bg-02-047');
    expect(verseIdFromLinkLabel('1.16-18'), 'bg-01-016-018');
    expect(verseIdFromLinkLabel(' 18.78 '), 'bg-18-078');
  });

  test('anything else is refused', () {
    for (final bad in [
      '',
      '2',
      '0.1',
      '19.1',
      '2.0',
      '2.47-40',
      '2.47-47',
      'bg-02-047',
      '2.47?x=1',
      '../2.47',
    ]) {
      expect(verseIdFromLinkLabel(bad), isNull, reason: bad);
    }
  });

  test('round trip', () {
    for (final id in ['bg-02-047', 'bg-01-016-018', 'bg-10-012-013']) {
      expect(verseIdFromLinkLabel(linkLabelOfId(id)!), id);
    }
  });
}
