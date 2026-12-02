import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vikzar/features/raz/domain/models/raz_state.dart';
import 'package:vikzar/features/raz/presentation/presence/raz_character_painter.dart';
import 'package:vikzar/features/raz/presentation/presence/raz_expression.dart';
import 'package:vikzar/features/raz/presentation/presence/raz_presence_view.dart';

void main() {
  group('RAZ Expression & Presence System', () {
    testWidgets('RazPresenceView renders without error for all 10 RazStates in Dark and Light themes', (tester) async {
      for (final brightness in [Brightness.dark, Brightness.light]) {
        for (final state in RazState.values) {
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                theme: ThemeData(brightness: brightness),
                home: Scaffold(
                  body: Center(
                    child: RazPresenceView(
                      state: state,
                      size: 100,
                    ),
                  ),
                ),
              ),
            ),
          );

          expect(find.byType(RazPresenceView), findsOneWidget);
          expect(find.byType(CustomPaint), findsWidgets);
        }
      }
    });

    test('RazCharacterPainter paints without throwing for all 9 expressions in Dark and Light themes', () {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(120, 120);

      for (final isDark in [true, false]) {
        for (final expr in RazExpression.values) {
          final painter = RazCharacterPainter(
            expression: expr,
            breathingValue: 0.5,
            blinkValue: 0.0,
            audioActivity: 0.7,
            accentPulse: 0.3,
            isDarkTheme: isDark,
          );

          expect(() => painter.paint(canvas, size), returnsNormally);
        }
      }
    });
  });
}
