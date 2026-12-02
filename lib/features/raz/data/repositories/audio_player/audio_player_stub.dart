import 'dart:async';
import 'audio_player_interface.dart';

class PlatformAudioPlayer implements AppAudioPlayer {
  bool _isPlaying = false;

  @override
  bool get isPlaying => _isPlaying;

  @override
  Future<void> playBase64Wav(String base64Wav) async {
    _isPlaying = false;
  }

  @override
  Future<void> stop() async {
    _isPlaying = false;
  }
}
