import 'package:flutter/material.dart';

import '../../domain/models/raz_state.dart';
import '../presence/raz_presence_view.dart';

enum RazOrbState {
  idle,
  wakeWordListening,
  listening,
  thinking,
  speaking,
  error;

  RazState toRazState() {
    switch (this) {
      case RazOrbState.idle:
        return RazState.idle;
      case RazOrbState.wakeWordListening:
        return RazState.wakeListening;
      case RazOrbState.listening:
        return RazState.listening;
      case RazOrbState.thinking:
        return RazState.thinking;
      case RazOrbState.speaking:
        return RazState.speaking;
      case RazOrbState.error:
        return RazState.error;
    }
  }
}

/// Backwards-compatible wrapper delegating to the procedural [RazPresenceView].
class RazOrb extends StatelessWidget {
  const RazOrb({
    super.key,
    required this.state,
    this.size = 120,
    this.onTap,
  });

  final RazOrbState state;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return RazPresenceView(
      state: state.toRazState(),
      size: size,
      onTap: onTap,
    );
  }
}
