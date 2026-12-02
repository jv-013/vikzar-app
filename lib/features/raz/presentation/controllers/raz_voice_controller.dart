import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/providers/current_app_user_provider.dart';
import '../../../../shared/providers/current_uid_provider.dart';
import '../../../live_monitoring/domain/models/live_squad_readout.dart';
import '../../data/providers/raz_speech_providers.dart';
import '../../data/repositories/raz_voice_preset_mapper.dart';
import '../../data/router/raz_intent_router_impl.dart';
import '../../data/tools/raz_tool_registry_impl.dart';
import '../../domain/audio/raz_audio_activity.dart';
import '../../domain/context/raz_context_engine.dart';
import '../../domain/models/raz_state.dart';
import '../../domain/models/raz_voice_preset.dart';
import '../../domain/models/raz_voice_settings.dart';
import '../../domain/models/raz_voice_state.dart';
import '../../domain/repositories/raz_repository.dart';
import '../../domain/tools/raz_tool.dart';
import 'raz_conversation_controller.dart';
import 'raz_conversation_manager.dart';
import 'raz_voice_settings_controller.dart';

export '../../domain/models/raz_state.dart' show RazState;
export '../../domain/models/raz_voice_state.dart' show RazVoiceState;

/// Central voice & interaction controller for RAZ.
///
/// Connects the Conversation Core to the Intent Router, Context Engine,
/// Tool Registry, and Chat Handler.
class RazVoiceController extends Notifier<RazVoiceState> {
  RazVoiceController(this.audience);

  final RazAudience audience;
  late final RazConversationManager _manager;

  @override
  RazVoiceState build() {
    ref.watch(currentUidProvider);
    final synthesizer = ref.read(audience == RazAudience.coach
        ? razLocalSpeechSynthesizerProvider
        : razSpeechSynthesizerProvider);
    final audioActivity = ref.read(razAudioActivitySourceProvider);

    _manager = RazConversationManager(
      recognizer: ref.read(razSpeechRecognizerProvider),
      synthesizer: synthesizer,
      permissions: ref.read(razVoicePermissionsProvider),
      audioActivitySource: audioActivity,
      routeCommand: (command, {required onSentence, required onProgress}) async {
        if (audience == RazAudience.coach && isLiveSquadQuestion(command)) {
          final response = await ref
              .read(razConversationControllerProvider(audience).notifier)
              .ask(command, mode: RazConversationMode.voice, onSentence: onSentence);
          return response?.text;
        }
        final contextEngine = ref.read(razContextEngineProvider);
        final intentRouter = ref.read(razIntentRouterProvider);
        final toolRegistry = ref.read(razToolRegistryProvider);

        // 1. Assemble scoped context
        final contextSnapshot = await contextEngine.assembleContext(audience: audience);

        // 2. Classify Intent
        final intent = await intentRouter.routeIntent(
          command,
          audience: audience,
          context: contextSnapshot,
        );

        // 3. Dispatch to Tool Registry if target tool exists
        if (intent.targetTool != null) {
          onProgress(RazState.working);
          final toolContext = RazToolContext(
            user: ref.read(currentAppUserProvider),
            audience: audience,
            contextSnapshot: contextSnapshot,
          );

          final result = await toolRegistry.executeTool(
            intent.targetTool!,
            toolContext,
            intent.parameters,
          );

          // Record in conversation history for the chat surface
          ref.read(razConversationControllerProvider(audience).notifier).recordToolTurn(
            userQuestion: command,
            summary: result.userSummary,
            artifact: result.artifact,
          );

          onSentence(result.userSummary);
          return result.userSummary;
        }

        // 4. Default: Conversational LLM via Chat Handler
        onProgress(RazState.thinking);
        final response = await ref
            .read(razConversationControllerProvider(audience).notifier)
            .ask(command, mode: RazConversationMode.voice, onSentence: onSentence);

        return response?.text;
      },
      onStateChanged: (voiceState) => state = voiceState,
    );

    void applyPreferences(RazVoiceSettings settings) {
      synthesizer.setRate(settings.speechRate);
      synthesizer.setVolume(settings.speechVolume);
    }

    Future<void> applyVoice(String? presetName) async {
      if (presetName == null) return;
      final preset = RazVoicePreset.values.where((p) => p.name == presetName).firstOrNull;
      if (preset == null) return;

      final voices = await synthesizer.availableVoices();
      final resolvedList = resolveVoicePresets(voices);
      final match = resolvedList.where((r) => r.preset == preset).firstOrNull;
      if (match != null) {
        final physicalVoice = voices.where((v) => v.name == match.voiceName).firstOrNull;
        if (physicalVoice != null) await synthesizer.setVoice(physicalVoice);
      }
    }

    applyPreferences(ref.read(razVoiceSettingsControllerProvider));
    unawaited(applyVoice(ref.read(razVoiceSettingsControllerProvider).presetName));
    ref.listen(razVoiceSettingsControllerProvider, (previous, next) {
      if (previous?.speechRate != next.speechRate || previous?.speechVolume != next.speechVolume) {
        applyPreferences(next);
      }
      if (previous?.presetName != next.presetName) {
        unawaited(applyVoice(next.presetName));
      }
    });

    ref.onDispose(() {
      _manager.dispose();
    });

    return _manager.state;
  }

  Future<void> startListening() => _manager.startListening();

  Future<void> stopListening() => _manager.stopListening();

  Future<void> speak(String text) => _manager.speak(text);

  Future<void> stopSpeaking() => _manager.stopSpeaking();

  Future<void> replay(String text) => _manager.replay(text);

  Future<void> setWakeWordEnabled(bool enabled) async {}
}

final razVoiceControllerProvider =
    NotifierProvider.family<RazVoiceController, RazVoiceState, RazAudience>(
      RazVoiceController.new,
    );
