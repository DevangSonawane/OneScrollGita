import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Chapter covers for the system media session (lock screen, Control
/// Center, Dynamic Island). The system can only show a file or a web image,
/// not a Flutter asset, so each cover is copied once into the app's support
/// folder and reused from there.
class NowPlayingArt {
  NowPlayingArt({AssetBundle? bundle, Future<Directory> Function()? folder})
    : _bundle = bundle ?? rootBundle,
      _folder = folder ?? getApplicationSupportDirectory;

  final AssetBundle _bundle;
  final Future<Directory> Function() _folder;
  final _cache = <int, Uri?>{};

  static final _chapterOf = RegExp(r'^(?:bg-(\d{2})|summary-(\d+)$)');

  /// The chapter a track belongs to ("bg-02-047" or "summary-2" → 2).
  static int? chapterOf(String verseId) {
    final m = _chapterOf.firstMatch(verseId);
    return m == null ? null : int.parse(m.group(1) ?? m.group(2)!);
  }

  /// A file:// link to [chapter]'s cover, or null if it cannot be made.
  Future<Uri?> forChapter(int chapter) async {
    if (_cache.containsKey(chapter)) return _cache[chapter];
    Uri? uri;
    try {
      final name = 'ch${chapter.toString().padLeft(2, '0')}.jpg';
      final dir = Directory('${(await _folder()).path}/now_playing');
      final file = File('${dir.path}/$name');
      if (!file.existsSync()) {
        final data = await _bundle.load('assets/chapter_art/$name');
        await dir.create(recursive: true);
        await file.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          flush: true,
        );
      }
      uri = file.uri;
    } catch (_) {
      // No cover is better than no audio.
      uri = null;
    }
    return _cache[chapter] = uri;
  }
}
