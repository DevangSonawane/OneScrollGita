import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/platform/store_review.dart';
import '../domain/local_date.dart';
import '../domain/review_prompt.dart';
import 'core_providers.dart';
import 'scripture_providers.dart';
import 'streak_providers.dart';

/// Overridden in tests.
final storeReviewProvider = Provider<StoreReview>((_) => StoreReview());

final reviewPromptRuleProvider = Provider<ReviewPromptRule>(
  (_) => const ReviewPromptRule(),
);

final reviewPromptProvider = Provider<ReviewPromptController>(
  ReviewPromptController.new,
);

/// Asks for a store review after a happy moment (PRD_v12): called when the
/// daily "Good work" popup closes.
class ReviewPromptController {
  ReviewPromptController(this._ref);

  final Ref _ref;
  bool _busy = false;

  /// Returns true if the store sheet was requested.
  Future<bool> maybeAsk() async {
    if (_busy) return false;
    _busy = true;
    try {
      final settings = _ref.read(settingsRepositoryProvider);
      final today = dateKey(_ref.read(todayProvider));
      final ask = _ref
          .read(reviewPromptRuleProvider)
          .shouldAsk(
            stats: _ref.read(streakStatsProvider),
            today: today,
            timesAsked: settings.reviewAskCount,
            lastAskedDate: settings.reviewAskedDate,
          );
      if (!ask) return false;
      // Record first, so a crash or a store refusal never leads to nagging.
      await settings.recordReviewAsked(today);
      return await _ref.read(storeReviewProvider).request();
    } finally {
      _busy = false;
    }
  }
}
