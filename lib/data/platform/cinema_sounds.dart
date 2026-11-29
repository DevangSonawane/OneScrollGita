import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The short sound of first launch (PRD_v13 section 5), bundled so
/// they work offline. Recordings come from the owner (D8).
enum CinemaSound {
  conch('assets/sounds/conch.m4a');

  const CinemaSound(this.asset);
  final String asset;
}

/// Plays first-launch sounds. Kept apart from Shravan's player
/// (just_audio_background allows one player, and these are not tracks).
abstract class CinemaSounds {
  /// True when every sound file is bundled. Without them, first launch
  /// shows no speaker toggle.
  Future<bool> available();

  Future<void> play(CinemaSound sound);

  /// Called when first launch ends: stops playback and gives the audio
  /// session back to normal playback, as Shravan expects.
  Future<void> release();
}

/// Through the `audioplayers` package (owner decision, 2026-11-29). No
/// network: asset sources only.
class AudioplayersCinemaSounds implements CinemaSounds {
  AudioPlayer? _player;

  /// Mixes with other audio, so a conch never stops the user's music.
  static final _mixing = AudioContext(
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: const {AVAudioSessionOptions.mixWithOthers},
    ),
    android: const AudioContextAndroid(
      audioFocus: AndroidAudioFocus.none,
      usageType: AndroidUsageType.assistanceSonification,
      contentType: AndroidContentType.sonification,
    ),
  );

  @override
  Future<bool> available() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final assets = manifest.listAssets().toSet();
      return CinemaSound.values.every((s) => assets.contains(s.asset));
    } catch (e) {
      debugPrint('First-launch sounds unavailable: $e');
      return false;
    }
  }

  @override
  Future<void> play(CinemaSound sound) async {
    try {
      final p = _player ??= AudioPlayer();
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setAudioContext(_mixing);
      await p.stop();
      // AssetSource paths are relative to assets/.
      await p.play(AssetSource(sound.asset.substring('assets/'.length)));
    } catch (e) {
      // A sound is decoration; first launch never fails over it.
      debugPrint('First-launch sound failed: $e');
    }
  }

  @override
  Future<void> release() async {
    final p = _player;
    _player = null;
    if (p == null) return;
    try {
      await p.dispose();
      // Back to plain playback (no mixing), so Shravan keeps its lock
      // screen and Now Playing controls.
      await AudioPlayer.global.setAudioContext(AudioContext());
    } catch (e) {
      debugPrint('First-launch sound release failed: $e');
    }
  }
}
