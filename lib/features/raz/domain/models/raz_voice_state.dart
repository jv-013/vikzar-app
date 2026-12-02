import '../repositories/raz_voice_permissions.dart';
import 'raz_state.dart';

/// The voice UI's entire visual and lifecycle state in RAZ OS.
///
/// Consolidated around [RazState] as the single source of truth,
/// mapping directly to the 9 approved RAZ expression directions.
class RazVoiceState {
  const RazVoiceState({
    this.razState = RazState.idle,
    this.isListening = false,
    this.isThinking = false,
    this.isWorking = false,
    this.isSpeaking = false,
    this.wakeWordArmed = false,
    this.wakeWordListening = false,
    this.permissionStatus,
    this.captionText = '',
    this.thinkingLabel = '',
    this.lastError,
  });

  /// The authoritative logical lifecycle state of RAZ OS.
  final RazState razState;

  final bool isListening;

  /// `true` while a prompt is being routed or reasoned over.
  final bool isThinking;

  /// `true` while a domain action / tool is actively executing.
  final bool isWorking;

  final bool isSpeaking;

  /// The wake-word engine has been initialized and is ready to detect.
  final bool wakeWordArmed;

  /// The wake-word engine is actively processing audio frames right now.
  final bool wakeWordListening;

  /// `null` until the first permission check/request happens.
  final RazPermissionStatus? permissionStatus;

  /// The current partial transcript while listening, or the last
  /// spoken/heard text once a turn completes.
  final String captionText;

  /// Description of the current thinking or working activity.
  final String thinkingLabel;

  final String? lastError;

  RazVoiceState copyWith({
    RazState? razState,
    bool? isListening,
    bool? isThinking,
    bool? isWorking,
    bool? isSpeaking,
    bool? wakeWordArmed,
    bool? wakeWordListening,
    RazPermissionStatus? permissionStatus,
    String? captionText,
    String? thinkingLabel,
    String? lastError,
    bool clearError = false,
  }) {
    return RazVoiceState(
      razState: razState ?? this.razState,
      isListening: isListening ?? this.isListening,
      isThinking: isThinking ?? this.isThinking,
      isWorking: isWorking ?? this.isWorking,
      isSpeaking: isSpeaking ?? this.isSpeaking,
      wakeWordArmed: wakeWordArmed ?? this.wakeWordArmed,
      wakeWordListening: wakeWordListening ?? this.wakeWordListening,
      permissionStatus: permissionStatus ?? this.permissionStatus,
      captionText: captionText ?? this.captionText,
      thinkingLabel: thinkingLabel ?? this.thinkingLabel,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}
