import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Normalized audio activity level source for driving RAZ's procedural
/// mouth modulation and responsive expression dynamics.
abstract class RazAudioActivitySource {
  Stream<double> get activityStream;
  double get currentLevel;
  void updateLevel(double level);
  void startSpeakingActivity();
  void stopSpeakingActivity();
  void dispose();
}

class RazAudioActivitySourceImpl implements RazAudioActivitySource {
  RazAudioActivitySourceImpl() {
    _controller = StreamController<double>.broadcast();
  }

  late final StreamController<double> _controller;
  double _currentLevel = 0.0;
  Timer? _speakingCadenceTimer;
  double _speakingPhase = 0.0;

  @override
  Stream<double> get activityStream => _controller.stream;

  @override
  double get currentLevel => _currentLevel;

  @override
  void updateLevel(double level) {
    _currentLevel = level.clamp(0.0, 1.0);
    if (!_controller.isClosed) {
      _controller.add(_currentLevel);
    }
  }

  @override
  void startSpeakingActivity() {
    _speakingCadenceTimer?.cancel();
    _speakingPhase = 0.0;
    // 30Hz speech cadence simulation when raw audio energy is not directly exposed by platform TTS
    _speakingCadenceTimer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      _speakingPhase += 0.35;
      final wave1 = (math.sin(_speakingPhase) + 1.0) / 2.0;
      final wave2 = (math.sin(_speakingPhase * 2.3) + 1.0) / 2.0;
      final level = (wave1 * 0.6 + wave2 * 0.4) * 0.85;
      updateLevel(level);
    });
  }

  @override
  void stopSpeakingActivity() {
    _speakingCadenceTimer?.cancel();
    _speakingCadenceTimer = null;
    updateLevel(0.0);
  }

  @override
  void dispose() {
    _speakingCadenceTimer?.cancel();
    _controller.close();
  }
}

final razAudioActivitySourceProvider = Provider<RazAudioActivitySource>((ref) {
  final source = RazAudioActivitySourceImpl();
  ref.onDispose(source.dispose);
  return source;
});
