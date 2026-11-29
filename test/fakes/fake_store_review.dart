import 'package:versescroll/data/platform/store_review.dart';

/// Records store review requests instead of calling the store.
class FakeStoreReview extends StoreReview {
  FakeStoreReview({this.available = true}) : super();

  final bool available;
  int requests = 0;

  @override
  Future<bool> request() async {
    requests++;
    return available;
  }
}
