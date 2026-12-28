import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Lightweight audio facade. Every call is best-effort: a missing or busy
/// audio device never interrupts gameplay.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  AudioPlayer? _bgm;
  final List<AudioPlayer> _sfx = [];
  int _next = 0;
  bool _ready = false;
  bool soundOn = true;
  bool musicOn = true;
  bool _bgmPlaying = false;

  Future<void> _init() async {
    if (_ready) return;
    _ready = true;
    try {
      _bgm = AudioPlayer()..setReleaseMode(ReleaseMode.loop);
      for (int i = 0; i < 4; i++) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        _sfx.add(p);
      }
    } catch (e) {
      debugPrint('audio init failed: $e');
    }
  }

  Future<void> startMusic() async {
    if (!musicOn || _bgmPlaying) return;
    await _init();
    try {
      _bgmPlaying = true;
      await _bgm?.setVolume(0.38);
      await _bgm?.play(AssetSource('audio/bgm.mp3'));
    } catch (e) {
      debugPrint('bgm failed: $e');
    }
  }

  Future<void> stopMusic() async {
    _bgmPlaying = false;
    try {
      await _bgm?.stop();
    } catch (_) {}
  }

  Future<void> play(String name, {double volume = 0.8}) async {
    if (!soundOn) return;
    await _init();
    if (_sfx.isEmpty) return;
    try {
      final p = _sfx[_next++ % _sfx.length];
      await p.stop();
      await p.setVolume(volume);
      await p.play(AssetSource('audio/$name.mp3'));
    } catch (e) {
      debugPrint('sfx failed: $e');
    }
  }

  void dispose() {
    _bgm?.dispose();
    for (final p in _sfx) {
      p.dispose();
    }
  }
}
