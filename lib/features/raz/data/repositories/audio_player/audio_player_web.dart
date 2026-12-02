import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;
import 'audio_player_interface.dart';

class PlatformAudioPlayer implements AppAudioPlayer {
  web.HTMLAudioElement? _audio;
  Completer<void>? _completer;

  @override
  bool get isPlaying => _audio != null && !_audio!.paused && !_audio!.ended;

  @override
  Future<void> playBase64Wav(String base64Wav) async {
    await stop();
    final completer = Completer<void>();
    _completer = completer;

    final audio = web.HTMLAudioElement();
    _audio = audio;
    audio.src = 'data:audio/wav;base64,$base64Wav';

    audio.onended = (web.Event _) {
      if (!completer.isCompleted) completer.complete();
    }.toJS;

    audio.onerror = (web.Event _) {
      if (!completer.isCompleted) completer.complete();
    }.toJS;

    audio.play();
    return completer.future;
  }

  @override
  Future<void> stop() async {
    if (_audio != null) {
      _audio?.pause();
      _audio?.currentTime = 0;
      _audio = null;
    }
    if (_completer != null && !_completer!.isCompleted) {
      _completer?.complete();
    }
    _completer = null;
  }
}
