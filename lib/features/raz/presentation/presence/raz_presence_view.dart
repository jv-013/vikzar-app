import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design_system/tokens/motion.dart';
import '../../domain/audio/raz_audio_activity.dart';
import '../../domain/models/raz_state.dart';
import 'raz_character_painter.dart';
import 'raz_expression.dart';

/// Reusable RAZ Presence & Expression View.
///
/// Renders the full 9-expression procedural character with breathing,
/// blinking, mouth audio-reactivity, and complete Light/Dark theme support.
class RazPresenceView extends ConsumerStatefulWidget {
  const RazPresenceView({
    super.key,
    required this.state,
    this.size = 120,
    this.animate = true,
    this.onTap,
  });

  final RazState state;
  final double size;
  final bool animate;
  final VoidCallback? onTap;

  @override
  ConsumerState<RazPresenceView> createState() => _RazPresenceViewState();
}

class _RazPresenceViewState extends ConsumerState<RazPresenceView> with TickerProviderStateMixin {
  late AnimationController _breathingController;
  late AnimationController _blinkController;
  late AnimationController _accentController;

  Timer? _blinkTimer;
  StreamSubscription<double>? _audioSub;
  double _audioActivityLevel = 0.0;

  bool get _shouldAnimate => widget.animate && widget.size > 32;

  @override
  void initState() {
    super.initState();
    _breathingController = AnimationController(
      vsync: this,
      duration: MotionTokens.razBreathing,
      value: 0.5,
    );

    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );

    _accentController = AnimationController(
      vsync: this,
      duration: MotionTokens.pulseLoop,
    );

    if (_shouldAnimate) {
      _breathingController.repeat(reverse: true);
      _accentController.repeat();
      _scheduleNextBlink();
    }
  }

  @override
  void didUpdateWidget(RazPresenceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldAnimate) {
      if (!_breathingController.isAnimating) _breathingController.repeat(reverse: true);
      if (!_accentController.isAnimating) _accentController.repeat();
      if (_blinkTimer == null || !_blinkTimer!.isActive) _scheduleNextBlink();
    } else {
      _breathingController.stop();
      _accentController.stop();
      _blinkTimer?.cancel();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _audioSub?.cancel();
    _audioSub = ref.read(razAudioActivitySourceProvider).activityStream.listen((level) {
      if (mounted && (widget.state == RazState.listening || widget.state == RazState.speaking)) {
        setState(() => _audioActivityLevel = level);
      } else if (_audioActivityLevel != 0.0) {
        setState(() => _audioActivityLevel = 0.0);
      }
    });
  }

  void _scheduleNextBlink() {
    _blinkTimer?.cancel();
    final delayMs = 3000 + math.Random().nextInt(2500);
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted || !_shouldAnimate) return;
      _blinkController.forward().then((_) {
        if (!mounted || !_shouldAnimate) return;
        _blinkController.reverse().then((_) {
          if (mounted && _shouldAnimate) _scheduleNextBlink();
        });
      });
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _audioSub?.cancel();
    _breathingController.dispose();
    _blinkController.dispose();
    _accentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final expression = RazExpression.fromState(widget.state);
    final reduceMotion = (MediaQuery.maybeOf(context)?.disableAnimations ?? false) || !_shouldAnimate;
    final scale = reduceMotion
        ? 1.0
        : (1.0 + (_audioActivityLevel * 0.06) + (math.sin(_breathingController.value * 2 * math.pi) * 0.015));

    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _breathingController,
            _blinkController,
            _accentController,
          ]),
          builder: (context, child) {
            return Transform.scale(
              scale: scale,
              child: Stack(
                fit: StackFit.expand,
                alignment: Alignment.center,
                children: [
                  // 1. Ambient dynamic halo glow behind the orb
                  CustomPaint(
                    painter: RazCharacterPainter(
                      expression: expression,
                      breathingValue: reduceMotion ? 0.5 : _breathingController.value,
                      blinkValue: reduceMotion ? 0.0 : _blinkController.value,
                      audioActivity: _audioActivityLevel,
                      accentPulse: reduceMotion ? 0.0 : _accentController.value,
                      isDarkTheme: isDark,
                      mode: RazOrbPainterMode.haloOnly,
                    ),
                  ),
                  // 2. High-resolution photographic asset overlay (pure, untouched, clean emblem)
                  Image.asset(
                    'assets/branding/raz_orb_square.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => CustomPaint(
                      painter: RazCharacterPainter(
                        expression: expression,
                        breathingValue: reduceMotion ? 0.5 : _breathingController.value,
                        blinkValue: reduceMotion ? 0.0 : _blinkController.value,
                        audioActivity: _audioActivityLevel,
                        accentPulse: reduceMotion ? 0.0 : _accentController.value,
                        isDarkTheme: isDark,
                      ),
                    ),
                  ),
                  // 3. Subtle interactive acoustic ripples and state accents around the perimeter
                  CustomPaint(
                    painter: RazCharacterPainter(
                      expression: expression,
                      breathingValue: reduceMotion ? 0.5 : _breathingController.value,
                      blinkValue: reduceMotion ? 0.0 : _blinkController.value,
                      audioActivity: _audioActivityLevel,
                      accentPulse: reduceMotion ? 0.0 : _accentController.value,
                      isDarkTheme: isDark,
                      mode: RazOrbPainterMode.accentsOnly,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
