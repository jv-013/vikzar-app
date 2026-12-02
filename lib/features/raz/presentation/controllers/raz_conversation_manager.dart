import 'dart:async';

import '../../domain/audio/raz_audio_activity.dart';
import '../../domain/models/raz_state.dart';
import '../../domain/models/raz_voice_control_signal.dart';
import '../../domain/models/raz_voice_state.dart';
import '../../domain/repositories/raz_speech_recognizer.dart';
import '../../domain/repositories/raz_speech_synthesizer.dart';
import '../../domain/repositories/raz_voice_permissions.dart';
import '../../domain/utils/raz_text_utils.dart';

/// The central Conversation Core of RAZ.
///
/// Owns the unified [RazState] machine, push-to-talk microphone arbitration,
/// active listening, intent dispatching, tool execution, sentence streaming,
/// and interruption/barge-in handling.
class RazConversationManager {
  RazConversationManager({
    required this.recognizer,
    required this.synthesizer,
    required this.permissions,
    required this.routeCommand,
    required this.onStateChanged,
    this.audioActivitySource,
  });

  final RazSpeechRecognizer recognizer;
  final RazSpeechSynthesizer synthesizer;
  final RazVoicePermissions permissions;
  final RazAudioActivitySource? audioActivitySource;

  /// Central command router: dispatches the command to Intent Router,
  /// executing tools or LLM chat as appropriate.
  final Future<String?> Function(
    String command, {
    required void Function(String sentence) onSentence,
    required void Function(RazState workingState) onProgress,
  }) routeCommand;

  final void Function(RazVoiceState state) onStateChanged;

  static const _thinkingLabel = "Thinking…";

  StreamSubscription<String>? _partialSub;
  RazVoiceState _state = const RazVoiceState();
  bool _turnInFlight = false;
  int _turnGeneration = 0;

  RazVoiceState get state => _state;

  void _emit(RazVoiceState Function(RazVoiceState) transform) {
    _state = transform(_state);
    onStateChanged(_state);
  }

  /// Starts active listening session (Push-to-Talk).
  Future<void> startListening() async {
    if (_state.isListening) return;

    final status = await permissions.request();
    if (status != RazPermissionStatus.granted) {
      _emit(
        (s) => s.copyWith(
          razState: RazState.error,
          permissionStatus: status,
          lastError: switch (status) {
            RazPermissionStatus.permanentlyDenied =>
              "Microphone access is off. Enable it in Settings to talk to RAZ.",
            RazPermissionStatus.unsupported => "Voice isn't available on this platform yet.",
            RazPermissionStatus.denied || RazPermissionStatus.granted =>
              "RAZ needs microphone access to hear you.",
          },
        ),
      );
      return;
    }

    _emit(
      (s) => s.copyWith(
        razState: RazState.listening,
        isListening: true,
        permissionStatus: status,
        captionText: '',
        clearError: true,
      ),
    );

    _partialSub = recognizer.partialResults.listen((text) {
      _emit((s) => s.copyWith(captionText: text));
    });

    await recognizer.listen(
      onFinalResult: (text) => unawaited(_handleTranscript(text)),
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 3),
    );
  }

  Future<void> stopListening() async {
    await recognizer.stop();
    await _partialSub?.cancel();
    _partialSub = null;
    _emit((s) => s.copyWith(isListening: false));

    if (!_turnInFlight && !_state.isSpeaking) {
      _emit((s) => s.copyWith(razState: RazState.idle));
    }
  }

  Future<void> _handleTranscript(String text) async {
    await _partialSub?.cancel();
    _partialSub = null;
    _emit((s) => s.copyWith(isListening: false, captionText: text));

    final strippedText = stripWakePhrase(text);
    if (strippedText.isEmpty) {
      _emit((s) => s.copyWith(razState: RazState.idle));
      return;
    }

    final signal = classifyVoiceTranscript(
      strippedText,
      isSpeaking: _state.isSpeaking,
      askInFlight: _turnInFlight,
    );

    switch (signal) {
      case RazVoiceControlSignal.stopSpeaking:
        await stopSpeaking();
      case RazVoiceControlSignal.cancelPending:
        _turnGeneration++;
        _turnInFlight = false;
        _emit((s) => s.copyWith(razState: RazState.interrupted, isThinking: false, isWorking: false));
        await Future<void>.delayed(const Duration(milliseconds: 250));
        await _dispatchTurn(strippedText);
      case RazVoiceControlSignal.ignore:
        _emit((s) => s.copyWith(razState: RazState.idle));
      case RazVoiceControlSignal.forward:
        await _dispatchTurn(strippedText);
    }
  }

  Future<void> _dispatchTurn(String command) async {
    final generation = ++_turnGeneration;
    _turnInFlight = true;
    _emit(
      (s) => s.copyWith(
        razState: RazState.thinking,
        isThinking: true,
        thinkingLabel: _thinkingLabel,
      ),
    );

    var speechChain = Future<void>.value();
    var startedSpeaking = false;

    await routeCommand(
      command,
      onProgress: (workingState) {
        if (generation != _turnGeneration) return;
        _emit(
          (s) => s.copyWith(
            razState: workingState,
            isThinking: workingState == RazState.thinking,
            isWorking: workingState == RazState.working,
            thinkingLabel: workingState == RazState.working ? "Working on it…" : _thinkingLabel,
          ),
        );
      },
      onSentence: (sentence) {
        if (generation != _turnGeneration) return;
        if (!startedSpeaking) {
          startedSpeaking = true;
          speechChain = synthesizer.stop().then((_) {
            if (generation != _turnGeneration) return Future<void>.value();
            _emit(
              (s) => s.copyWith(
                razState: RazState.speaking,
                isThinking: false,
                isWorking: false,
                thinkingLabel: '',
                isSpeaking: true,
              ),
            );
            audioActivitySource?.startSpeakingActivity();
            return synthesizer.speakSentence(sentence);
          });
        } else {
          speechChain = speechChain.then((_) {
            if (generation != _turnGeneration) return Future<void>.value();
            return synthesizer.speakSentence(sentence);
          });
        }
      },
    );

    if (generation != _turnGeneration) return;
    _turnInFlight = false;
    await speechChain;
    audioActivitySource?.stopSpeakingActivity();

    if (generation == _turnGeneration) {
      _emit(
        (s) => s.copyWith(
          isThinking: false,
          isWorking: false,
          thinkingLabel: '',
          isSpeaking: false,
          razState: RazState.idle,
        ),
      );
    }
  }

  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    _emit((s) => s.copyWith(razState: RazState.speaking, isSpeaking: true));
    audioActivitySource?.startSpeakingActivity();
    await synthesizer.speak(text);
    audioActivitySource?.stopSpeakingActivity();
    _emit((s) => s.copyWith(isSpeaking: false, razState: RazState.idle));
  }

  Future<void> stopSpeaking() async {
    audioActivitySource?.stopSpeakingActivity();
    await synthesizer.stop();
    _emit((s) => s.copyWith(razState: RazState.interrupted, isSpeaking: false));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _emit((s) => s.copyWith(razState: RazState.idle));
  }

  Future<void> replay(String text) => speak(text);

  /// No-op stubs for backward-compatibility
  Future<void> armWakeWord() async {}
  Future<void> disarmWakeWord() async {}

  void dispose() {
    _partialSub?.cancel();
    audioActivitySource?.dispose();
    if (_state.isListening) unawaited(recognizer.stop());
    if (_state.isSpeaking) unawaited(synthesizer.stop());
  }
}
