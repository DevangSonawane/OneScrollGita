import 'models/written_content.dart';

/// "What brings you here?" on first launch (PRD_v15 section 1). Stored on
/// the phone only.
///
/// Each answer points at a situation-search theme from the bundled dataset
/// (`assets/search/themes.json`); the first verse is that theme's top-ranked
/// verse. "Just curious" is no answer (null): the first verse stays 2.47.
/// The wording and the answer-to-theme choice are written content:
/// reviewed:false until the owner checks them (docs/review-needed.md).
enum FirstIntent {
  anxious('Feeling anxious', 'stress'),
  lost('Lost my way', 'confusion'),
  grief('Grieving someone', 'loss-of-loved'),
  purpose('Looking for purpose', 'purpose');

  const FirstIntent(this.label, this.themeId);

  final String label;
  final String themeId;

  static const reviewed = false;

  static FirstIntent? byName(String? name) =>
      values.where((v) => v.name == name).firstOrNull;
}

/// The theme for [intent], or null when there is none (or it is missing).
SearchTheme? firstThemeFor(FirstIntent? intent, List<SearchTheme> themes) {
  if (intent == null) return null;
  final t = themes.where((t) => t.id == intent.themeId).firstOrNull;
  return t == null || t.verseIds.isEmpty ? null : t;
}

/// The first verse for [intent]: the top verse of its theme, or null when the
/// theme is missing (2.47 is used instead).
String? firstVerseFor(FirstIntent? intent, List<SearchTheme> themes) =>
    firstThemeFor(intent, themes)?.verseIds.first;
