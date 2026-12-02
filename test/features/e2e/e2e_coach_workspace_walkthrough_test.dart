import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vikzar/core/result/result.dart';
import 'package:vikzar/design_system/theme/app_theme.dart';
import 'package:vikzar/features/alerts/domain/models/alert.dart';
import 'package:vikzar/features/alerts/presentation/controllers/alerts_controller.dart';
import 'package:vikzar/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:vikzar/features/auth/domain/models/auth_state.dart';
import 'package:vikzar/features/coach_home/presentation/screens/coach_home_screen.dart';
import 'package:vikzar/features/live_monitoring/domain/models/live_player_metrics.dart';
import 'package:vikzar/features/live_monitoring/presentation/controllers/live_monitoring_controller.dart';
import 'package:vikzar/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:vikzar/features/notifications/domain/models/app_notification.dart';
import 'package:vikzar/features/notifications/domain/repositories/notification_repository.dart';
import 'package:vikzar/features/profile/presentation/screens/profile_screen.dart';
import 'package:vikzar/features/profile/presentation/screens/settings_screen.dart';
import 'package:vikzar/features/raz/data/providers/raz_speech_providers.dart';
import 'package:vikzar/features/raz/domain/models/raz_response.dart';
import 'package:vikzar/features/raz/domain/models/raz_voice_option.dart';
import 'package:vikzar/features/raz/domain/repositories/raz_speech_recognizer.dart';
import 'package:vikzar/features/raz/domain/repositories/raz_speech_synthesizer.dart';
import 'package:vikzar/features/raz/domain/repositories/raz_voice_permissions.dart';
import 'package:vikzar/features/raz/presentation/controllers/raz_daily_brief_controller.dart';
import 'package:vikzar/features/raz/presentation/screens/raz_screen.dart';
import 'package:vikzar/features/sessions/domain/models/planned_session.dart';
import 'package:vikzar/features/sessions/presentation/controllers/planned_sessions_controller.dart';
import 'package:vikzar/features/sessions/presentation/screens/coach_sessions_screen.dart';
import 'package:vikzar/features/team/domain/models/team.dart';
import 'package:vikzar/features/team/presentation/controllers/team_roster_controller.dart';
import 'package:vikzar/features/team/presentation/screens/team_screen.dart';
import 'package:vikzar/routing/app_router.dart';
import 'package:vikzar/routing/route_guards.dart';
import 'package:vikzar/services/local_storage/shared_preferences_provider.dart';
import 'package:vikzar/shared/models/app_user.dart';
import 'package:vikzar/shared/models/player_profile.dart';
import 'package:vikzar/shared/models/user_workspaces.dart';
import 'package:vikzar/shared/models/workspace_type.dart';
import 'package:vikzar/shared/providers/current_app_user_provider.dart';
import 'package:vikzar/shared/providers/current_uid_provider.dart';
import 'package:vikzar/shared/repositories/user_repository_impl.dart';

class _FakeRecognizer implements RazSpeechRecognizer {
  @override
  bool isListening = false;
  @override
  bool get isAvailable => true;
  @override
  Stream<String> get partialResults => const Stream.empty();
  @override
  Stream<String> get errors => const Stream.empty();
  @override
  Stream<bool> get listeningChanges => const Stream.empty();
  @override
  Future<bool> initialize() async => true;
  @override
  Future<void> listen({
    required void Function(String text) onFinalResult,
    Duration? listenFor,
    Duration? pauseFor,
  }) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

class _FakeSynthesizer implements RazSpeechSynthesizer {
  @override
  bool isSpeaking = false;
  @override
  Future<void> speak(String text) async {}
  @override
  Future<void> speakSentence(String sentence) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<List<RazVoiceOption>> availableVoices() async => [];
  @override
  Future<void> setRate(double rate) async {}
  @override
  Future<void> setVoice(RazVoiceOption voice) async {}
  @override
  Future<void> setVolume(double volume) async {}
}

class _FakePermissions implements RazVoicePermissions {
  @override
  Future<RazPermissionStatus> check() async => RazPermissionStatus.granted;
  @override
  Future<RazPermissionStatus> request() async => RazPermissionStatus.granted;
  @override
  Future<void> openSettings() async {}
}

class _FakeNotificationRepository implements NotificationRepository {
  @override
  Stream<Result<List<AppNotification>>> watchNotifications(String uid) =>
      Stream.value(const Result.success([]));

  @override
  Future<Result<void>> markAsRead({
    required String uid,
    required String notificationId,
  }) async =>
      const Result.success(null);

  @override
  Future<Result<void>> markAllAsRead({
    required String uid,
    required List<String> notificationIds,
  }) async =>
      const Result.success(null);
}

void main() {
  group('E2E Coach Workspace Walkthrough', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    testWidgets(
      'Coach can navigate through Dashboard, Players, Sessions, Profile, Settings, and RAZ',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const testCoach = AppUser(
          uid: 'coach-test-uid',
          email: 'headcoach@vikzar.in',
          displayName: 'Coach Zinedine',
          workspaces: UserWorkspaces(
            coach: CoachWorkspace(teamIds: ['team-alpha']),
          ),
          defaultWorkspace: WorkspaceType.coach,
        );

        const testPlayer = AppUser(
          uid: 'player-test-uid',
          email: 'athlete@vikzar.in',
          displayName: 'Marcus Z.',
          workspaces: UserWorkspaces(
            player: PlayerWorkspace(teamId: 'team-alpha'),
          ),
          defaultWorkspace: WorkspaceType.player,
          playerProfile: PlayerProfile(
            level: PlayingLevel.professional,
            position: PlayingPosition.forward,
            preferredFoot: PreferredFoot.right,
            trainingStatus: TrainingStatus.fullyAvailable,
          ),
        );

        const teamMember = TeamMember(
          uid: 'player-test-uid',
          displayName: 'Marcus Z.',
        );

        final plannedSession = PlannedSession(
          plannedSessionId: 'session-101',
          teamId: 'team-alpha',
          title: 'High Intensity Tactical Pressing',
          type: PlannedSessionType.training,
          scheduledAt: DateTime.now().add(const Duration(hours: 3)),
          notes: 'Focus on defensive compactness and transitions.',
          status: PlannedSessionStatus.scheduled,
          createdBy: 'coach-test-uid',
          durationMinutes: 90,
          location: 'Training Ground Pitch 1',
        );

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            currentUidProvider.overrideWith((ref) => 'coach-test-uid'),
            currentAppUserProvider.overrideWithValue(testCoach),
            routeDestinationProvider.overrideWithValue(
              const InApp(WorkspaceType.coach),
            ),
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const Authenticated(
                  uid: 'coach-test-uid',
                  email: 'headcoach@vikzar.in',
                ),
              ),
            ),
            teamRosterProvider('team-alpha').overrideWith(
              (ref) => Stream.value(const Result.success([teamMember])),
            ),
            watchUserProvider('player-test-uid').overrideWith(
              (ref) => Stream.value(const Result.success(testPlayer)),
            ),
            upcomingPlannedSessionsProvider('team-alpha').overrideWith(
              (ref) => Stream.value(Result.success([plannedSession])),
            ),
            alertsControllerProvider.overrideWith(
              (ref) => Stream.value(const Result.success(<Alert>[])),
            ),
            liveMonitoringControllerProvider.overrideWith(
              (ref) => Stream.value(const Result.success(<LivePlayerMetrics>[])),
            ),
            notificationRepositoryProvider.overrideWithValue(
              _FakeNotificationRepository(),
            ),
            razDailyBriefProvider.overrideWith(
              (ref, audience) async => const Result.success(
                RazResponse(
                  text: 'Good morning Coach. Squad is primed for tactical prep.',
                  confidence: RazConfidence.high,
                ),
              ),
            ),
            razSpeechRecognizerProvider.overrideWithValue(_FakeRecognizer()),
            razSpeechSynthesizerProvider.overrideWithValue(_FakeSynthesizer()),
            razVoicePermissionsProvider.overrideWithValue(_FakePermissions()),
          ],
        );
        addTearDown(container.dispose);

        final router = container.read(appRouterProvider);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: AppTheme.dark(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pump();

        // 1. Verify Coach Dashboard Screen
        expect(find.byType(CoachHomeScreen), findsOneWidget);
        expect(find.text("Today's Squad"), findsOneWidget);
        expect(find.text("Today's Sessions"), findsOneWidget);
        expect(find.text('Active Alerts'), findsOneWidget);
        expect(find.text('Quick Actions'), findsOneWidget);
        expect(find.text('Players'), findsOneWidget);
        expect(find.text('Sessions'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);

        // 2. Open Coach RAZ from Top App Bar
        final askRazFinder = find.byTooltip('Ask RAZ');
        expect(askRazFinder, findsOneWidget);
        await tester.tap(askRazFinder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(RazScreen), findsOneWidget);
        expect(find.text('Who needs attention?'), findsOneWidget);
        expect(find.text('Squad readiness summary'), findsOneWidget);

        // 3. Pop back to Dashboard
        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(CoachHomeScreen), findsOneWidget);

        // 4. Navigate to Players Tab
        await tester.tap(find.text('Players'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(TeamScreen), findsOneWidget);
        expect(find.text('Marcus Z.'), findsOneWidget);

        // 5. Navigate to Sessions Tab
        await tester.tap(find.text('Sessions'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(CoachSessionsScreen), findsOneWidget);
        expect(find.text('High Intensity Tactical Pressing'), findsOneWidget);

        // 6. Navigate to Profile Tab
        await tester.tap(find.text('Profile'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(find.text('Coach Zinedine'), findsWidgets);

        // 7. Push Settings Screen
        await tester.tap(find.byTooltip('Settings'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(find.text('Account'), findsWidgets);
      },
    );
  });
}
