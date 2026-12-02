import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vikzar/core/result/result.dart';
import 'package:vikzar/design_system/theme/app_theme.dart';
import 'package:vikzar/features/sessions/domain/models/planned_session.dart';
import 'package:vikzar/features/sessions/presentation/controllers/planned_sessions_controller.dart';
import 'package:vikzar/features/sessions/presentation/screens/coach_sessions_screen.dart';
import 'package:vikzar/features/team/presentation/controllers/team_roster_controller.dart';

void main() {
  group('CoachSessionsScreen', () {
    testWidgets('shows empty state when coach has no team', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            coachTeamIdProvider.overrideWith((ref) => null),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const CoachSessionsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sessions'), findsOneWidget);
      expect(find.text('Create a team first.'), findsOneWidget);
      expect(find.text('No recorded sessions yet.'), findsOneWidget);
    });

    testWidgets('shows upcoming sessions when coach has a team with sessions', (tester) async {
      final sampleSessions = <PlannedSession>[
        PlannedSession(
          plannedSessionId: 'session-1',
          teamId: 'team-vikzar',
          title: 'Morning High-Intensity Pressing',
          type: PlannedSessionType.training,
          scheduledAt: DateTime.now().add(const Duration(hours: 4)),
          status: PlannedSessionStatus.scheduled,
          createdBy: 'coach-1',
          durationMinutes: 90,
          location: 'Main Pitch',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            coachTeamIdProvider.overrideWith((ref) => 'team-vikzar'),
            upcomingPlannedSessionsProvider('team-vikzar').overrideWith(
              (ref) => Stream.value(Result.success(sampleSessions)),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const CoachSessionsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Morning High-Intensity Pressing'), findsOneWidget);
      expect(find.text('Create'), findsOneWidget);
    });
  });
}
