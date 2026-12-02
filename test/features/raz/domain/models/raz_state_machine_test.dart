import 'package:flutter_test/flutter_test.dart';
import 'package:vikzar/features/raz/domain/models/raz_state.dart';
import 'package:vikzar/features/raz/domain/models/raz_voice_state.dart';
import 'package:vikzar/features/raz/presentation/presence/raz_expression.dart';

void main() {
  group('RAZ OS State Machine & Expression Mapping', () {
    test('all 10 RazStates map cleanly to the 9 approved Bot Expressions', () {
      expect(RazExpression.fromState(RazState.idle), equals(RazExpression.friendly));
      expect(RazExpression.fromState(RazState.wakeListening), equals(RazExpression.friendly));
      expect(RazExpression.fromState(RazState.awakening), equals(RazExpression.excited));
      expect(RazExpression.fromState(RazState.listening), equals(RazExpression.chat));
      expect(RazExpression.fromState(RazState.thinking), equals(RazExpression.thinking));
      expect(RazExpression.fromState(RazState.working), equals(RazExpression.focused));
      expect(RazExpression.fromState(RazState.speaking), equals(RazExpression.happy));
      expect(RazExpression.fromState(RazState.interrupted), equals(RazExpression.interrupted));
      expect(RazExpression.fromState(RazState.error), equals(RazExpression.error));
      expect(RazExpression.fromState(RazState.sleepyIdle), equals(RazExpression.sleepyIdle));
    });

    test('RazVoiceState default state is idle with no errors', () {
      const state = RazVoiceState();
      expect(state.razState, equals(RazState.idle));
      expect(state.isListening, isFalse);
      expect(state.isThinking, isFalse);
      expect(state.isWorking, isFalse);
      expect(state.isSpeaking, isFalse);
      expect(state.wakeWordArmed, isFalse);
      expect(state.wakeWordListening, isFalse);
      expect(state.lastError, isNull);
    });

    test('RazVoiceState copyWith updates state immutably', () {
      const state = RazVoiceState();
      final updated = state.copyWith(
        razState: RazState.working,
        isWorking: true,
        thinkingLabel: 'Analyzing stats…',
      );

      expect(updated.razState, equals(RazState.working));
      expect(updated.isWorking, isTrue);
      expect(updated.thinkingLabel, equals('Analyzing stats…'));
      expect(state.razState, equals(RazState.idle)); // original untouched
    });
  });
}
