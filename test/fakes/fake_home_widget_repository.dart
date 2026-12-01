import 'package:versescroll/data/widgets/home_widget_repository.dart';

/// Records what the app would write for the home-screen widgets.
class FakeHomeWidgetRepository extends HomeWidgetRepository {
  final listen = <Map<String, Object>>[];
  final streak = <List<String>>[];
  final smartStack = <({int read, int? listen})>[];
  List<int> starts = [];
  String? clipVerse;

  @override
  Future<String?> dailyStamp() async => null;

  @override
  Future<void> saveDaily(List<Map<String, String>> items, String stamp) async {}

  @override
  Future<void> saveHistory(List<Map<String, String>> items) async {}

  @override
  Future<void> saveListen(Map<String, Object> state) async => listen.add(state);

  @override
  Future<void> saveStreak(List<String> days) async => streak.add(days);

  @override
  Future<void> saveSmartStack({required int read, int? listen}) async =>
      smartStack.add((read: read, listen: listen));

  @override
  Future<List<int>> listenStarts() async => starts;

  @override
  Future<void> saveListenStarts(List<int> starts) async => this.starts = starts;

  @override
  Future<String?> takeClipVerse() async {
    final id = clipVerse;
    clipVerse = null;
    return id;
  }
}
