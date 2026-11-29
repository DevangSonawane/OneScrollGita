import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/application/spotlight.dart';

void main() {
  test('a Spotlight entry keeps the dataset text as it is', () {
    const text = 'You have a right to perform your prescribed duty.';
    final item = spotlightItem(
      id: 'bg-02-047',
      label: '2.47',
      chapterTitle: 'Contents of the Gītā Summarized',
      text: text,
    );
    expect(item['id'], 'bg-02-047');
    expect(item['title'], 'Bhagavad-gītā 2.47');
    expect(item['text'], text);
    expect(item['keywords'], containsAll(['2.47', 'BG 2.47', 'Gita 2.47']));
  });
}
