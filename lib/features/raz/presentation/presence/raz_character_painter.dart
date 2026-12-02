import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../design_system/theme/brand_colors.dart';
import 'raz_expression.dart';

enum RazOrbPainterMode {
  /// Complete procedural vector rendering (used as standalone or unit-test fallback).
  fullVector,

  /// Ambient glow halo behind the orb.
  haloOnly,

  /// Outward dynamic audio ripples and state accents around the perimeter.
  accentsOnly,
}

/// The official "RAZ — Living Pearl Orb" procedural vector CustomPainter for RAZ OS.
///
/// Faithfully reproduces the official Vikzar kinetic AI Orb:
/// - 3D Pearl-Glass Sphere with realistic radial illumination, volumetric depth, and rim falloff
/// - Kinetic flowing wave ribbon spirograph mesh undulating across the sphere mantle
/// - Concentric acoustic radar / soundwave rings radiating from the core
/// - Centered Vikzar Delta Mark (three symmetric chevrons in an equilateral triangle)
/// - Responsive state reactivity for all 9 [RazExpression]s (breathing, audio ripples, orbital thinking)
/// - Flawless scaling from 32dp (AppBar / pill) to 200dp+ (Hero)
class RazCharacterPainter extends CustomPainter {
  const RazCharacterPainter({
    required this.expression,
    required this.breathingValue,
    required this.blinkValue,
    required this.audioActivity,
    required this.accentPulse,
    this.isDarkTheme = true,
    this.drawSphereBody = true,
    this.mode = RazOrbPainterMode.fullVector,
  });

  final RazExpression expression;

  /// Breathing / bobbing animation phase (0.0 to 1.0).
  final double breathingValue;

  /// Blink / pulse modulation phase (0.0 to 1.0).
  final double blinkValue;

  /// Normalized audio activity level (0.0 to 1.0).
  final double audioActivity;

  /// Ambient accent cycle phase (0.0 to 1.0).
  final double accentPulse;

  /// Whether the host application is currently in dark mode.
  final bool isDarkTheme;

  /// Whether to draw the 3D pearl-glass sphere body (set to false if an image asset is layered underneath).
  final bool drawSphereBody;

  /// Rendering mode (fullVector, haloOnly, or accentsOnly).
  final RazOrbPainterMode mode;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final s = size.shortestSide / 120.0; // scale factor normalized to 120dp canvas

    // Vertical breathing bob
    final bob = math.sin(breathingValue * 2 * math.pi) * (1.8 * s);
    final c = Offset(center.dx, center.dy + bob);

    // Orb radius leaving breathing room for outer ripple waves
    final r = (size.shortestSide / 2) * 0.88;
    if (r <= 2) return;

    if (mode == RazOrbPainterMode.haloOnly) {
      _drawAmbientHalo(canvas, c, r, s);
      return;
    }

    if (mode == RazOrbPainterMode.accentsOnly) {
      _drawExpressionAccents(canvas, c, r, s);
      return;
    }

    // Default: fullVector
    _drawAmbientHalo(canvas, c, r, s);
    if (drawSphereBody) {
      _drawPearlSphereBody(canvas, c, r, s);
    }
    _drawKineticWaveRibbons(canvas, c, r, s);
    _drawConcentricRadarRings(canvas, c, r, s);
    _drawVikzarDeltaEmblem(canvas, c, r, s);
    _drawExpressionAccents(canvas, c, r, s);
  }

  // ---------------------------------------------------------------------------
  // 1. Ambient Halo / Atmospheric Glow
  // ---------------------------------------------------------------------------
  void _drawAmbientHalo(Canvas canvas, Offset c, double r, double s) {
    final glowMultiplier = 1.0 + (audioActivity * 0.35) + (math.sin(accentPulse * 2 * math.pi) * 0.1);
    final haloRadius = r * 1.25 * glowMultiplier;

    Color haloColor;
    switch (expression) {
      case RazExpression.chat:
      case RazExpression.happy:
        haloColor = BrandColors.oxideRose.withValues(alpha: isDarkTheme ? 0.28 : 0.14);
        break;
      case RazExpression.thinking:
        haloColor = const Color(0xFF6B8AFD).withValues(alpha: isDarkTheme ? 0.26 : 0.12);
        break;
      case RazExpression.error:
        haloColor = const Color(0xFFE54D42).withValues(alpha: isDarkTheme ? 0.35 : 0.18);
        break;
      case RazExpression.excited:
        haloColor = const Color(0xFFE5C07B).withValues(alpha: isDarkTheme ? 0.30 : 0.15);
        break;
      default:
        haloColor = isDarkTheme
            ? BrandColors.warmIvory.withValues(alpha: 0.12)
            : const Color(0xFF2C2834).withValues(alpha: 0.06);
        break;
    }

    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          haloColor,
          haloColor.withValues(alpha: haloColor.a * 0.4),
          Colors.transparent,
        ],
        stops: const [0.4, 0.75, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: haloRadius));

    canvas.drawCircle(c, haloRadius, haloPaint);
  }

  // ---------------------------------------------------------------------------
  // 2. 3D Pearl-Glass Sphere Body
  // ---------------------------------------------------------------------------
  void _drawPearlSphereBody(Canvas canvas, Offset c, double r, double s) {
    // 3D illumination focal point (slightly off-center top-left)
    final lightFocal = Offset(c.dx - r * 0.12, c.dy - r * 0.16);

    // Multi-stop radial gradient for the pearlescent volume
    final spherePaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(
          (lightFocal.dx - c.dx) / r,
          (lightFocal.dy - c.dy) / r,
        ),
        radius: 1.05,
        colors: const [
          Color(0xFFFFFFFF), // High-key specular apex
          Color(0xFFF4F1ED), // Pearl white highlight
          Color(0xFFE5DFD7), // Smooth ivory midtone
          Color(0xFFCDC5B9), // Transition shading
          Color(0xFFAFA79B), // Contour curvature
          Color(0xFF867E73), // Outer rim shadow
          Color(0xFF5E574D), // Peripheral edge depth
        ],
        stops: const [0.0, 0.22, 0.48, 0.70, 0.86, 0.96, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: r));

    canvas.drawCircle(c, r, spherePaint);

    // Inner rim vignette / ambient occlusion
    final innerVignettePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.transparent,
          const Color(0xFF3D372F).withValues(alpha: 0.0),
          const Color(0xFF2E2922).withValues(alpha: 0.25),
          const Color(0xFF1E1A14).withValues(alpha: 0.50),
        ],
        stops: const [0.0, 0.78, 0.92, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: r));

    canvas.drawCircle(c, r, innerVignettePaint);

    // Specular Fresnel rim arc (glass refraction along the top-left edge)
    final fresnelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, 1.8 * s)
      ..shader = SweepGradient(
        startAngle: math.pi * 0.8,
        endAngle: math.pi * 2.2,
        colors: [
          Colors.white.withValues(alpha: 0.65),
          Colors.white.withValues(alpha: 0.10),
          Colors.transparent,
          Colors.white.withValues(alpha: 0.45),
        ],
        stops: const [0.0, 0.35, 0.70, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: r));

    canvas.drawCircle(c, r - (0.9 * s), fresnelPaint);
  }

  // ---------------------------------------------------------------------------
  // 3. Kinetic Flowing Wave Ribbons (Mesh / Spirograph Harmonics)
  // ---------------------------------------------------------------------------
  void _drawKineticWaveRibbons(Canvas canvas, Offset c, double r, double s) {
    final waveAlpha = isDarkTheme ? 0.38 : 0.32;
    final baseWaveColor = isDarkTheme
        ? const Color(0xFFE8E2D9).withValues(alpha: waveAlpha)
        : const Color(0xFF26222E).withValues(alpha: waveAlpha);

    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = baseWaveColor;

    // Phase rotation driven by breathing, pulse, and state
    final rotationSpeed = expression == RazExpression.thinking ? 2.5 : 1.0;
    final phase1 = (breathingValue * 2 * math.pi) + (accentPulse * math.pi * rotationSpeed);
    final phase2 = phase1 * 0.85 + math.pi * 0.4;

    // Harmonic wave parameters
    const steps = 72;
    const stepAngle = (2 * math.pi) / steps;

    // Draw primary and secondary harmonic wave ribbon bundles (5 strands each)
    for (int ribbon = 0; ribbon < 2; ribbon++) {
      final isPrimary = ribbon == 0;
      final phase = isPrimary ? phase1 : phase2;
      final kWave = isPrimary ? 3.0 : 4.0;
      final kHarmonic = isPrimary ? 6.0 : 5.0;

      for (int strand = -2; strand <= 2; strand++) {
        final strandOffset = strand * (1.2 * s);
        final sw = (0.75 - (strand.abs() * 0.12)) * s;
        wavePaint.strokeWidth = math.max(0.6, sw);

        final path = Path();
        bool first = true;

        for (int i = 0; i <= steps; i++) {
          final theta = i * stepAngle;
          // Parametric wave radius
          final modulation = math.sin(kWave * theta + phase) * (0.13 * r) +
              math.cos(kHarmonic * theta - phase * 0.5) * (0.04 * r) +
              strandOffset;

          // Modulate with audio activity
          final audioMod = audioActivity * math.sin(theta * 8 + phase * 3) * (0.05 * r);
          final currentR = (r * 0.72) + modulation + audioMod;

          final px = c.dx + currentR * math.cos(theta);
          final py = c.dy + currentR * math.sin(theta);

          if (first) {
            path.moveTo(px, py);
            first = false;
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
        canvas.drawPath(path, wavePaint);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // 4. Concentric Acoustic Radar Rings
  // ---------------------------------------------------------------------------
  void _drawConcentricRadarRings(Canvas canvas, Offset c, double r, double s) {
    // 4 concentric radii matching the reference design
    const ringFractions = [0.22, 0.33, 0.45, 0.58];

    final ringBaseColor = isDarkTheme
        ? const Color(0xFFF2ECE6)
        : const Color(0xFF282430);

    for (int i = 0; i < ringFractions.length; i++) {
      final fraction = ringFractions[i];
      // Dynamic breathing and audio wave ripple
      final ripple = math.sin(accentPulse * 2 * math.pi - (i * 0.6)) * (1.5 * s) +
          (audioActivity * (3.5 + i * 1.5) * s);
      final ringRadius = (r * fraction) + ripple;

      if (ringRadius <= 0 || ringRadius > r) continue;

      final alpha = (0.35 - (i * 0.05) + (audioActivity * 0.25)).clamp(0.08, 0.85);
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, (1.1 - i * 0.1) * s)
        ..color = ringBaseColor.withValues(alpha: alpha);

      canvas.drawCircle(c, ringRadius, ringPaint);
    }
  }

  // ---------------------------------------------------------------------------
  // 5. Vikzar Delta Mark (Equilateral 3-Chevron Core)
  // ---------------------------------------------------------------------------
  void _drawVikzarDeltaEmblem(Canvas canvas, Offset c, double r, double s) {
    // Distance from center to each chevron apex
    final d = r * 0.23;
    final armLength = r * 0.16;
    final sw = math.max(2.4, 4.8 * s);

    Color emblemColor;
    switch (expression) {
      case RazExpression.chat:
      case RazExpression.happy:
        emblemColor = isDarkTheme ? BrandColors.warmIvory : BrandColors.plumBlack;
        break;
      case RazExpression.error:
        emblemColor = const Color(0xFFE54D42);
        break;
      case RazExpression.excited:
        emblemColor = const Color(0xFFE5C07B);
        break;
      default:
        emblemColor = isDarkTheme ? const Color(0xFFF8F4EE) : const Color(0xFF1B1822);
        break;
    }

    final emblemPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = emblemColor;

    // Three chevrons forming the equilateral triangle:
    // Apex 1: Bottom (at angle 90° = pi/2)
    // Apex 2: Top-Left (at angle 210° = 7pi/6)
    // Apex 3: Top-Right (at angle 330° = 11pi/6)
    final angles = [math.pi / 2, 7 * math.pi / 6, 11 * math.pi / 6];

    for (final apexAngle in angles) {
      final apexX = c.dx + d * math.cos(apexAngle);
      final apexY = c.dy + d * math.sin(apexAngle);

      // The arms open inward toward the center at ±35 degrees relative to opposite outward direction
      final armAngle1 = apexAngle + math.pi - (math.pi / 5.2);
      final armAngle2 = apexAngle + math.pi + (math.pi / 5.2);

      final p1 = Offset(apexX + armLength * math.cos(armAngle1), apexY + armLength * math.sin(armAngle1));
      final p2 = Offset(apexX + armLength * math.cos(armAngle2), apexY + armLength * math.sin(armAngle2));

      final chevronPath = Path()
        ..moveTo(p1.dx, p1.dy)
        ..lineTo(apexX, apexY)
        ..lineTo(p2.dx, p2.dy);

      canvas.drawPath(chevronPath, emblemPaint);
    }
  }

  // ---------------------------------------------------------------------------
  // 6. Expression & State-Specific Kinetic Accents
  // ---------------------------------------------------------------------------
  void _drawExpressionAccents(Canvas canvas, Offset c, double r, double s) {
    switch (expression) {
      case RazExpression.thinking:
        // Luminous orbital photon sweep rotating around the perimeter rim of the orb
        final orbitAngle = accentPulse * 2 * math.pi;
        final orbitRadius = r * 1.06;
        final orbitX = c.dx + orbitRadius * math.cos(orbitAngle);
        final orbitY = c.dy + orbitRadius * math.sin(orbitAngle);

        final dotPaint = Paint()
          ..color = const Color(0xFF6B8AFD).withValues(alpha: 0.9)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset(orbitX, orbitY), 3.2 * s, dotPaint);

        // Orbital beam trail around perimeter
        final trailPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 * s
          ..shader = SweepGradient(
            startAngle: orbitAngle - math.pi * 0.7,
            endAngle: orbitAngle,
            colors: [
              Colors.transparent,
              const Color(0xFF6B8AFD).withValues(alpha: 0.7),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: orbitRadius));
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: orbitRadius),
          orbitAngle - math.pi * 0.7,
          math.pi * 0.7,
          false,
          trailPaint,
        );
        break;

      case RazExpression.chat:
      case RazExpression.happy:
        // Active acoustic soundwave ripples expanding outward around the perimeter
        if (audioActivity > 0.05) {
          final rippleR = r * (1.04 + (audioActivity * 0.25));
          final ripplePaint = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.0, 2.0 * s)
            ..color = BrandColors.oxideRose.withValues(alpha: (audioActivity * 0.6).clamp(0.0, 0.8));
          canvas.drawCircle(c, rippleR, ripplePaint);
        }
        break;

      case RazExpression.excited:
        // Radiant flares emanating from the rim
        final flarePaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * s
          ..color = const Color(0xFFE5C07B).withValues(alpha: 0.6 * accentPulse);
        for (int i = 0; i < 8; i++) {
          final theta = (i * math.pi / 4) + (accentPulse * 0.2);
          final p1 = Offset(c.dx + (r * 1.02) * math.cos(theta), c.dy + (r * 1.02) * math.sin(theta));
          final p2 = Offset(c.dx + (r * 1.15) * math.cos(theta), c.dy + (r * 1.15) * math.sin(theta));
          canvas.drawLine(p1, p2, flarePaint);
        }
        break;

      case RazExpression.error:
        // Outer warning rim pulse around the sphere perimeter (never cutting across the central emblem)
        final warningPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * s
          ..color = const Color(0xFFE54D42).withValues(alpha: 0.5 + 0.3 * math.sin(accentPulse * 4 * math.pi));
        canvas.drawCircle(c, r * 1.04, warningPaint);
        break;

      case RazExpression.sleepyIdle:
        // Gentle, soft dimming
        break;

      default:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant RazCharacterPainter old) {
    return old.expression != expression ||
        old.breathingValue != breathingValue ||
        old.blinkValue != blinkValue ||
        old.audioActivity != audioActivity ||
        old.accentPulse != accentPulse ||
        old.isDarkTheme != isDarkTheme ||
        old.drawSphereBody != drawSphereBody;
  }
}
