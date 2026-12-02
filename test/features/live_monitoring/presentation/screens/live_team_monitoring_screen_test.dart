import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vikzar/core/result/result.dart';
import 'package:vikzar/design_system/theme/app_theme.dart';
import 'package:vikzar/features/live_monitoring/domain/models/live_player_metrics.dart';
import 'package:vikzar/features/live_monitoring/presentation/controllers/live_monitoring_controller.dart';
import 'package:vikzar/features/live_monitoring/presentation/screens/live_team_monitoring_screen.dart';

void main() {
  group('LiveTeamMonitoringScreen', () {
    testWidgets('shows empty state when no session is live right now', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            liveMonitoringControllerProvider.overrideWith(
              (ref) => Stream.value(const Result.success(<LivePlayerMetrics>[])),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const LiveTeamMonitoringScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Live Team Monitoring'), findsOneWidget);
      expect(find.text("Start a training session from your team's laptop to see live data here."), findsOneWidget);
      expect(find.text('Back to Home'), findsOneWidget);
    });

    testWidgets('shows live player cards when session is streaming metrics', (tester) async {
      final sampleMetrics = [
        LivePlayerMetrics(
          playerId: 'player-1',
          sessionId: 'session-live',
          displayName: 'Vikram Z.',
          connectionStatus: LiveConnectionStatus.connected,
          lastTickAt: DateTime.now(),
          currentRiskScore: 24.0,
          currentRiskLevel: LiveRiskLevel.low,
          currentLoad: 420.0,
          cumulativeImpacts: 14,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            liveMonitoringControllerProvider.overrideWith(
              (ref) => Stream.value(Result.success(sampleMetrics)),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const LiveTeamMonitoringScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Live Team Monitoring'), findsOneWidget);
      expect(find.text('Vikram Z.'), findsOneWidget);
      expect(find.text('Normal'), findsOneWidget);
      expect(find.text('420'), findsOneWidget);
      expect(find.text('Load'), findsOneWidget);
      expect(find.text('Ask RAZ'), findsOneWidget);

      // Tap on player to open Spotlight Sheet
      await tester.tap(find.text('Vikram Z.'));
      await tester.pumpAndSettle();
      expect(find.text('Live Session Telemetry'), findsOneWidget);
      expect(find.text('Current Load'), findsOneWidget);
      expect(find.text('Ask RAZ about Vikram'), findsOneWidget);

      // Close modal
      await tester.tap(find.text('Ask RAZ about Vikram'));
      await tester.pumpAndSettle();

      // Toggle to 2D Pitch View
      await tester.tap(find.byTooltip('Switch to Pitch View'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Switch to Grid View'), findsOneWidget);
    });
  });
}
