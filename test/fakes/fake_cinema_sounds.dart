import 'package:versescroll/data/platform/cinema_sounds.dart';

/// Records the first-launch sounds the app asks for.
class FakeCinemaSounds implements CinemaSounds {
  FakeCinemaSounds({this.files = true});

  /// Whether the owner's sound files are "bundled".
  final bool files;
  final played = <CinemaSound>[];
  int releases = 0;

  @override
  Future<bool> available() async => files;

  @override
  Future<void> play(CinemaSound sound) async => played.add(sound);

  @override
  Future<void> release() async => releases++;
}
