/// Logical lifecycle states of RAZ OS.
///
/// Maps 1:1 to the 9 approved RAZ expression directions:
/// - [idle] / [wakeListening] -> FRIENDLY BOT
/// - [awakening] -> EXCITED BOT
/// - [listening] -> CHAT BOT
/// - [thinking] -> THINKING BOT
/// - [working] -> FOCUSED BOT
/// - [speaking] -> HAPPY BOT
/// - [interrupted] -> INTERRUPTED BOT
/// - [error] -> ERROR BOT
/// - [sleepyIdle] -> SLEEPY-IDLE BOT
enum RazState {
  /// RAZ is resting, wake-word is disarmed or paused. (Friendly)
  idle,

  /// RAZ is in passive wake-word listening mode ("Hey Raz"). (Friendly - Attentive)
  wakeListening,

  /// Wake word detected, acknowledging user before recording. (Excited)
  awakening,

  /// Actively recording microphone input for STT. (Chat)
  listening,

  /// Routing intent and reasoning over request. (Thinking)
  thinking,

  /// Executing a domain tool, database query, or action. (Focused)
  working,

  /// Streaming or playing TTS voice output. (Happy)
  speaking,

  /// User cut in / barge-in or cancelled turn. (Interrupted)
  interrupted,

  /// Error occurred (permission, network, failure). (Error)
  error,

  /// Low-power, prolonged inactivity resting state. (Sleepy-Idle)
  sleepyIdle,
}
