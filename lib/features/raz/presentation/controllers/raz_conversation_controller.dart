import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/providers/current_uid_provider.dart';
import '../../../live_monitoring/data/repositories/live_monitoring_repository_impl.dart';
import '../../../live_monitoring/domain/models/live_squad_readout.dart';
import '../../../team/presentation/controllers/team_roster_controller.dart';
import '../../data/repositories/raz_repository_impl.dart';
import '../../data/services/sarvam_voice_service.dart';
import '../../domain/artifacts/raz_artifact.dart';
import '../../domain/models/raz_message.dart';
import '../../domain/models/raz_response.dart';
import '../../domain/repositories/raz_repository.dart';
import '../../domain/utils/raz_text_utils.dart';

const _maxHistoryTurns = 6;
const _useStreamingConversation = true;

class RazConversationState {
  const RazConversationState({this.messages = const [], this.isLoading = false, this.errorText});

  final List<RazMessage> messages;
  final bool isLoading;
  final String? errorText;

  RazConversationState copyWith({
    List<RazMessage>? messages,
    bool? isLoading,
    String? errorText,
    bool clearError = false,
  }) {
    return RazConversationState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      errorText: clearError ? null : (errorText ?? this.errorText),
    );
  }
}

/// Drives the RAZ conversation screen / chat surface inside RAZ OS.
class RazConversationController extends Notifier<RazConversationState> {
  RazConversationController(this.audience);

  final RazAudience audience;

  @override
  RazConversationState build() {
    ref.watch(currentUidProvider);
    return const RazConversationState();
  }

  /// Clears the current conversation thread.
  void clearConversation() {
    state = const RazConversationState();
  }

  static const _maxMessages = 50;

  /// Records a structured tool execution result into the conversation thread.
  void recordToolTurn({
    required String userQuestion,
    required String summary,
    RazArtifact? artifact,
    bool localOnly = false,
  }) {
    var messages = [
      ...state.messages,
      RazMessage.user(userQuestion, localOnly: localOnly),
      RazMessage.raz(summary, artifact: artifact, localOnly: localOnly),
    ];
    if (messages.length > _maxMessages) {
      messages = messages.sublist(messages.length - _maxMessages);
    }
    state = state.copyWith(messages: messages, isLoading: false);
  }

  /// Stacks with Gemini to generate an interactive visual drill or training card.
  Future<void> requestVisualArtifact(String topic) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final service = ref.read(sarvamVoiceServiceProvider);
      final artifact = await service.generateVisual(topic);
      if (artifact != null) {
        recordToolTurn(
          userQuestion: topic,
          summary: 'Generated tactical visual for "$topic".',
          artifact: artifact,
        );
      } else {
        await ask(topic);
      }
    } catch (e) {
      await ask(topic);
    }
  }

  Future<RazResponse?> ask(
    String question, {
    RazConversationMode mode = RazConversationMode.text,
    void Function(String sentence)? onSentence,
  }) {
    final trimmed = question.trim();
    if (trimmed.isEmpty || state.isLoading) return Future.value();
    if (audience == RazAudience.coach && isLiveSquadQuestion(trimmed)) {
      return _askLiveSquad(trimmed, onSentence);
    }
    return _useStreamingConversation
        ? _askStreaming(trimmed, mode: mode, onSentence: onSentence)
        : _askOnce(trimmed, mode: mode, onSentence: onSentence);
  }

  Future<RazResponse> _askLiveSquad(
    String question,
    void Function(String sentence)? onSentence,
  ) async {
    final teamId = ref.read(coachTeamIdProvider);
    final uid = ref.read(currentUidProvider);
    state = state.copyWith(isLoading: true, clearError: true);
    var text = 'There is no team selected.';
    if (teamId != null) {
      try {
        final result = await ref
            .read(liveMonitoringRepositoryProvider)
            .watchTeamLiveMonitoring(teamId)
            .first
            .timeout(const Duration(seconds: 5));
        text = result.fold(
          onSuccess: (players) => liveSquadReadout(players, DateTime.now()),
          onFailure: (_) => 'Live team data is unavailable.',
        );
      } catch (_) {
        text = 'Live team data is unavailable.';
      }
    }
    if (ref.mounted && ref.read(currentUidProvider) == uid &&
        ref.read(coachTeamIdProvider) == teamId) {
      recordToolTurn(userQuestion: question, summary: text, localOnly: true);
      onSentence?.call(text);
    } else if (ref.mounted && ref.read(currentUidProvider) == uid) {
      state = state.copyWith(isLoading: false);
    }
    return RazResponse(text: text, confidence: RazConfidence.low);
  }

  Future<RazResponse?> _askOnce(
    String trimmed, {
    required RazConversationMode mode,
    void Function(String sentence)? onSentence,
  }) async {
    final history = _recentHistory();
    state = state.copyWith(
      messages: [...state.messages, RazMessage.user(trimmed)],
      isLoading: true,
      clearError: true,
    );

    final result = await ref
        .read(razRepositoryProvider)
        .ask(audience: audience, question: trimmed, history: history, mode: mode);

    return result.fold(
      onSuccess: (response) {
        var messages = [...state.messages, RazMessage.fromResponse(response)];
        if (messages.length > _maxMessages) {
          messages = messages.sublist(messages.length - _maxMessages);
        }
        state = state.copyWith(
          messages: messages,
          isLoading: false,
        );
        if (onSentence != null && response.text.trim().isNotEmpty) {
          onSentence(response.text.trim());
        }
        return response;
      },
      onFailure: (_) {
        state = state.copyWith(
          isLoading: false,
          errorText: "Couldn't reach RAZ. Please try again.",
        );
        return null;
      },
    );
  }

  Future<RazResponse?> _askStreaming(
    String trimmed, {
    required RazConversationMode mode,
    void Function(String sentence)? onSentence,
  }) async {
    final history = _recentHistory();
    state = state.copyWith(
      messages: [...state.messages, RazMessage.user(trimmed), const RazMessage.razStreaming('')],
      isLoading: true,
      clearError: true,
    );

    var textSoFar = '';
    var spokenRemainder = '';
    RazResponse? finalResponse;
    String? errorText;

    final stream = ref
        .read(razRepositoryProvider)
        .askStream(audience: audience, question: trimmed, history: history, mode: mode);

    await for (final event in stream) {
      switch (event) {
        case RazAskDelta(:final text):
          textSoFar += text;
          _replaceStreamingMessage(RazMessage.razStreaming(textSoFar));
          if (onSentence != null) {
            final split = splitCompleteSentences(spokenRemainder + text);
            for (final sentence in split.complete) {
              onSentence(sentence);
            }
            spokenRemainder = split.remainder;
          }
        case RazAskDone(:final result):
          result.fold(
            onSuccess: (response) {
              finalResponse = response;
              _replaceStreamingMessage(RazMessage.fromResponse(response));
              if (onSentence != null && spokenRemainder.trim().isNotEmpty) {
                onSentence(spokenRemainder.trim());
              }
            },
            onFailure: (_) {
              errorText = "Couldn't reach RAZ. Please try again.";
              state = state.copyWith(messages: state.messages.sublist(0, state.messages.length - 1));
            },
          );
      }
    }

    state = state.copyWith(isLoading: false, errorText: errorText, clearError: errorText == null);
    return finalResponse;
  }

  void _replaceStreamingMessage(RazMessage updated) {
    final messages = [...state.messages];
    messages[messages.length - 1] = updated;
    state = state.copyWith(messages: messages);
  }

  List<RazTurn> _recentHistory() {
    final turns = <RazTurn>[];
    String? pendingQuestion;
    for (final message in state.messages) {
      if (message.localOnly) continue;
      if (message.sender == RazSender.user) {
        pendingQuestion = message.text;
      } else if (pendingQuestion != null) {
        turns.add(RazTurn(question: pendingQuestion, answer: message.text));
        pendingQuestion = null;
      }
    }
    if (turns.length > _maxHistoryTurns) {
      return turns.sublist(turns.length - _maxHistoryTurns);
    }
    return turns;
  }
}

final razConversationControllerProvider = NotifierProvider
    .family<RazConversationController, RazConversationState, RazAudience>(
      RazConversationController.new,
    );
