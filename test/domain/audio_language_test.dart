import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/domain/audio/audio.dart';

void main() {
  test('manifest reads Hindi narration next to English', () {
    Map<String, Object> track(String f) => {
      'file': f,
      'entries': [f.split('/').last.split('.').first],
      'ms': 1000,
      'bytes': 10,
      'sha256': 'x',
    };
    final m = AudioManifest.fromJson({
      'sa': {'bg-01-001': track('ch01/bg-01-001.sa.m4a')},
      'en': {'bg-01-001': track('ch01/bg-01-001.en.m4a')},
      'hi': {'bg-01-001': track('ch01/bg-01-001.hi.m4a')},
    });
    expect(m.hasHindi, isTrue);
    expect(
      m.translationFor(AudioLanguage.hi)['bg-01-001']!.file,
      'ch01/bg-01-001.hi.m4a',
    );
    expect(
      m.translationFor(AudioLanguage.en)['bg-01-001']!.file,
      'ch01/bg-01-001.en.m4a',
    );
    expect(AudioManifest.fromJson({'sa': {}, 'en': {}}).hasHindi, isFalse);
  });

  test('play mode labels name the narration language', () {
    expect(PlayMode.translationOnly.labelFor(AudioLanguage.en), 'English only');
    expect(PlayMode.translationOnly.labelFor(AudioLanguage.hi), 'Hindi only');
    expect(
      PlayMode.withTranslation.labelFor(AudioLanguage.hi),
      'Sanskrit + Hindi',
    );
    expect(AudioLanguage.fromCode('hi'), AudioLanguage.hi);
    expect(AudioLanguage.fromCode(null), AudioLanguage.en);
  });
}
