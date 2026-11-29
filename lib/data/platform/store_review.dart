import 'package:in_app_review/in_app_review.dart';

/// The store's own "rate this app" sheet (Google Play In-App Review,
/// SKStoreReviewController on iOS). The store decides whether to show it
/// and rate-limits it; the app never learns whether a review was left.
class StoreReview {
  StoreReview([InAppReview? api]) : _api = api ?? InAppReview.instance;

  final InAppReview _api;

  /// Asks the store to show its sheet. Returns false if the store says it
  /// is not available here, or if the request fails. Never throws.
  Future<bool> request() async {
    try {
      if (!await _api.isAvailable()) return false;
      await _api.requestReview();
      return true;
    } catch (_) {
      return false;
    }
  }
}
