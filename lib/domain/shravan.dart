/// What the Shravan package unlocks (PRD_v4 section 7): the Listen section
/// beyond the free chapter. Pure Dart.
///
/// Reading is always free; only listening to recordings is paid.
library;

import 'premium.dart';

enum ListenFeature {
  /// Shloka recitations: chapters, the player, continue listening.
  recitation,

  /// Saving chapters on the phone.
  download,

  /// The chapter narrations on the summary screen.
  narration,
}

extension ListenFeatureCopy on ListenFeature {
  String get reason => switch (this) {
    ListenFeature.recitation => 'The audio library is part of Shravan',
    ListenFeature.download => 'Downloading chapters is part of Shravan',
    ListenFeature.narration => 'Chapter narrations are part of Shravan',
  };
}

/// The chapter anyone may listen to, recitation and narration, so they can
/// hear what Shravan gives (owner, 2026-11-29).
const freeListenChapter = 1;

/// Whether [feature] may be used for [chapter] with the Shravan
/// [entitlement]. The free chapter is open to everyone; the rest of Listen
/// needs Shravan.
bool canListen(
  ListenFeature feature,
  Entitlement entitlement, {
  required int chapter,
}) => entitlement == Entitlement.premium || chapter == freeListenChapter;

/// Whether all of Listen is open, every chapter.
bool hasFullListen(Entitlement entitlement) =>
    entitlement == Entitlement.premium;
