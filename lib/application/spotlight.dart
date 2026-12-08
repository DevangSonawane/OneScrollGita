import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/router.dart';
import '../data/platform/spotlight_channel.dart';
import '../domain/verse_navigation.dart';
import 'core_providers.dart';

/// Overridden in tests.
final spotlightChannelProvider = Provider<SpotlightChannel>(
  (_) => SpotlightChannel(),
);

/// Every verse in iPhone search (PRD_v14 section 6): the dataset's own
/// translation, nothing generated. Rebuilt only when the dataset or the
/// reading language changes. Tapping a result opens it in the reader.
final spotlightProvider = Provider<void>((ref) {
  final channel = ref.watch(spotlightChannelProvider);

  void open(String? id) {
    if (id == null || parseVerseId(id) == null) return;
    if (!ref.read(settingsProvider).firstLaunchDone) return;
    ref.read(routerProvider).go('/gita?verse=${Uri.encodeQueryComponent(id)}');
  }

  final sub = channel.opens.listen(open);
  ref.onDispose(sub.cancel);
  unawaited(channel.takeInitialVerse().then(open));
  // Handoff to the Mac (PRD_v18): a verse opened from the Mac arrives as an
  // `open` above.
  ref.listen(
    settingsProvider.select((s) => s.lastVerseId),
    (_, id) => channel.reading(id),
    fireImmediately: true,
  );

  Future<void> index() async {
    try {
      final lang = ref.read(languageProvider);
      final scripture = ref.read(scriptureRepositoryProvider);
      final chapters = await scripture.chapters();
      // Placeholder data never goes into the phone's search.
      if (chapters.isPlaceholder) return;
      final stamp =
          '${chapters.source.datasetVersion}|$lang|${chapters.totalEntries}|1';
      if (await channel.stamp() == stamp) return;
      final items = <Map<String, Object>>[];
      for (var i = 0; i < chapters.totalEntries; i++) {
        final e = await scripture.entryAtGlobalIndex(i);
        items.add(
          spotlightItem(
            id: e.id,
            label: e.label,
            chapterTitle: chapters.chapter(e.chapter).title(lang),
            text: e.translation(lang),
          ),
        );
      }
      await channel.replace(stamp, items);
    } catch (_) {
      // Search is a nice extra; never get in the way of reading.
    }
  }

  ref.listen(languageProvider, (_, _) => unawaited(index()));
  unawaited(index());
});

/// One search entry. The text is the dataset translation as it is.
Map<String, Object> spotlightItem({
  required String id,
  required String label,
  required String chapterTitle,
  required String text,
}) => {
  'id': id,
  'title': 'Bhagavad-gītā $label',
  'text': text,
  'keywords': [
    label,
    'BG $label',
    'Gita $label',
    'Bhagavad Gita $label',
    chapterTitle,
  ],
};
