import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Gerencia efeitos sonoros leves das fases e do cronômetro.
class SoundService {
  AudioPlayer? _player;
  bool muted = false;

  Future<void> play(String asset) async {
    if (muted || (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST'))) {
      return;
    }
    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      await _player!.play(AssetSource('sounds/$asset'));
    } catch (_) {
      // Ignora em dispositivos sem canal de áudio.
    }
  }

  void dispose() {
    _player?.dispose();
    _player = null;
  }
}
