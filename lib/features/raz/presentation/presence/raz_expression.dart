import '../../domain/models/raz_state.dart';

/// The 9 approved RAZ bot expressions from the official visual reference sheet.
enum RazExpression {
  /// 01. FRIENDLY BOT — Resting, approachable state.
  friendly,

  /// 02. CHAT BOT — Open, active listening expression.
  chat,

  /// 03. HAPPY BOT — Squinting joy, speaking / positive response.
  happy,

  /// 04. EXCITED BOT — Awakening, high-energy acknowledgment with radiant lines.
  excited,

  /// 05. FOCUSED BOT — Determined focus brows, tool / action execution.
  focused,

  /// 06. THINKING BOT — Quirky puckered mouth, 3 reasoning dots.
  thinking,

  /// 07. ERROR BOT — Crossed eyes, wavy mouth, warning badge.
  error,

  /// 08. INTERRUPTED BOT — Surprised open mouth, exclamation badge.
  interrupted,

  /// 09. SLEEPY-IDLE BOT — Drooping eyelids, small resting mouth, floating Zzz.
  sleepyIdle;

  /// Maps a logical [RazState] to the corresponding [RazExpression].
  static RazExpression fromState(RazState state) {
    switch (state) {
      case RazState.idle:
      case RazState.wakeListening:
        return RazExpression.friendly;
      case RazState.awakening:
        return RazExpression.excited;
      case RazState.listening:
        return RazExpression.chat;
      case RazState.thinking:
        return RazExpression.thinking;
      case RazState.working:
        return RazExpression.focused;
      case RazState.speaking:
        return RazExpression.happy;
      case RazState.interrupted:
        return RazExpression.interrupted;
      case RazState.error:
        return RazExpression.error;
      case RazState.sleepyIdle:
        return RazExpression.sleepyIdle;
    }
  }
}
