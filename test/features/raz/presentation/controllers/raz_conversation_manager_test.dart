import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:vikzar/features/raz/domain/models/raz_state.dart';
import 'package:vikzar/features/raz/domain/models/raz_voice_option.dart';
import 'package:vikzar/features/raz/domain/models/raz_voice_state.dart';
import 'package:vikzar/features/raz/domain/repositories/raz_speech_recognizer.dart';
import 'package:vikzar/features/raz/domain/repositories/raz_speech_synthesizer.dart';
import 'package:vikzar/features/raz/domain/repositories/raz_voice_permissions.dart';
import 'package:vikzar/features/raz/presentation/controllers/raz_conversation_manager.dart';

class FakeSpeechRecognizer implements RazSpeechRecognizer {
  final _partialController = StreamController<String>.broadcast();
  final _errorController = StreamController<String>.broadcast();
  final _listeningChangesController = StreamController<bool>.broadcast();

  @override
  bool isListening = false;
  void Function(String)? onFinalCallback;

  @override
  Stream<String> get partialResults => _partialController.stream;

  @override
  Stream<String> get errors => _errorController.stream;

  @override
  Stream<bool> get listeningChanges => _listeningChangesController.stream;

  @override
  bool get isAvailable => true;

  @override
  Future<bool> initialize() async => true;

  @override
  Future<void> listen({
    required void Function(String text) onFinalResult,
    Duration? listenFor,
    Duration? pauseFor,
  }) async {
    isListening = true;
    _listeningChangesController.add(true);
    onFinalCallback = onFinalResult;
  }

  @override
  Future<void> stop() async {
    isListening = false;
    _listeningChangesController.add(false);
  }

  @override
  Future<void> cancel() async {
    isListening = false;
    _listeningChangesController.add(false);
  }

  void simulateFinalResult(String text) {
    onFinalCallback?.call(text);
  }

  void simulatePartialResult(String text) {
    _partialController.add(text);
  }
}

class FakeSpeechSynthesizer implements RazSpeechSynthesizer {
  @override
  bool isSpeaking = false;
  final List<String> spokenSentences = [];

  @override
  Future<void> speak(String text) async {
    isSpeaking = true;
    spokenSentences.add(text);
    isSpeaking = false;
  }

  @override
  Future<void> speakSentence(String sentence) async {
    isSpeaking = true;
    spokenSentences.add(sentence);
    isSpeaking = false;
  }

  @override
  Future<void> stop() async {
    isSpeaking = false;
  }

  @override
  Future<List<RazVoiceOption>> availableVoices() async => [];

  @override
  Future<void> setRate(double rate) async {}

  @override
  Future<void> setVoice(RazVoiceOption voice) async {}

  @override
  Future<void> setVolume(double volume) async {}
}

class FakeVoicePermissions implements RazVoicePermissions {
  RazPermissionStatus status = RazPermissionStatus.granted;

  @override
  Future<RazPermissionStatus> check() async => status;

  @override
  Future<RazPermissionStatus> request() async => status;

  @override
  Future<void> openSettings() async {}
}

void main() {
  group('RazConversationManager', () {
    late FakeSpeechRecognizer recognizer;
    late FakeSpeechSynthesizer synthesizer;
    late FakeVoicePermissions permissions;
    late List<RazVoiceState> emittedStates;
    late RazConversationManager manager;

    setUp(() {
      recognizer = FakeSpeechRecognizer();
      synthesizer = FakeSpeechSynthesizer();
      permissions = FakeVoicePermissions();
      emittedStates = [];

      manager = RazConversationManager(
        recognizer: recognizer,
        synthesizer: synthesizer,
        permissions: permissions,
        onStateChanged: (s) => emittedStates.add(s),
        routeCommand: (command, {required onSentence, required onProgress}) async {
          onProgress(RazState.working);
          onSentence("Command received: $command");
          return "Command received: $command";
        },
      );
    });

    tearDown(() {
      manager.dispose();
    });

    test('initial state is idle with no errors', () {
      expect(manager.state.razState, equals(RazState.idle));
      expect(manager.state.isListening, isFalse);
      expect(manager.state.isSpeaking, isFalse);
      expect(manager.state.lastError, isNull);
    });

    test('startListening triggers permissions and starts recognizer', () async {
      await manager.startListening();

      expect(manager.state.razState, equals(RazState.listening));
      expect(manager.state.isListening, isTrue);
      expect(recognizer.isListening, isTrue);

      await manager.stopListening();
      expect(manager.state.razState, equals(RazState.idle));
      expect(manager.state.isListening, isFalse);
    });

    test('partial results update captionText during listening', () async {
      await manager.startListening();

      recognizer.simulatePartialResult('hello world');
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(manager.state.captionText, equals('hello world'));
    });

    test('transcript dispatch executes command and returns to idle', () async {
      await manager.startListening();

      recognizer.simulateFinalResult('show my readiness');
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(synthesizer.spokenSentences, contains('Command received: show my readiness'));
      expect(manager.state.razState, equals(RazState.idle));
    });

    test('stopping speech cuts TTS and returns to resting state', () async {
      await manager.speak("This is a long test response from RAZ");
      expect(manager.state.isSpeaking, isFalse); // Completed

      await manager.stopSpeaking();
      expect(manager.state.razState, equals(RazState.idle));
    });
  });
}
