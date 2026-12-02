import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vikzar/features/raz/domain/context/raz_context_engine.dart';
import 'package:vikzar/features/raz/domain/context/raz_context_snapshot.dart';
import 'package:vikzar/features/raz/domain/repositories/raz_repository.dart';
import 'package:vikzar/shared/models/app_user.dart';
import 'package:vikzar/shared/models/player_profile.dart';
import 'package:vikzar/shared/models/user_workspaces.dart';
import 'package:vikzar/shared/models/workspace_type.dart';
import 'package:vikzar/shared/providers/current_app_user_provider.dart';

void main() {
  group('RazContextEngine', () {
    test('assembles scoped player context without coach data', () async {
      final container = ProviderContainer(
        overrides: [
          currentAppUserProvider.overrideWithValue(
            const AppUser(
              uid: 'p1',
              email: 'player@example.com',
              displayName: 'Marcus Rashford',
              workspaces: UserWorkspaces(player: PlayerWorkspace()),
              defaultWorkspace: WorkspaceType.player,
              playerProfile: PlayerProfile(
                level: PlayingLevel.professional,
                position: PlayingPosition.forward,
                preferredFoot: PreferredFoot.right,
                trainingStatus: TrainingStatus.fullyAvailable,
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final engine = container.read(razContextEngineProvider);
      final snapshot = await engine.assembleContext(
        audience: RazAudience.player,
        currentRoute: '/player/home',
      );

      expect(snapshot.system.role, equals(WorkspaceType.player));
      expect(snapshot.system.currentRoute, equals('/player/home'));
      expect(snapshot.player, isNotNull);
      expect(snapshot.player!.name, equals('Marcus Rashford'));
      expect(snapshot.player!.level, equals(PlayingLevel.professional));
      expect(snapshot.coach, isNull);
    });

    test('assembles scoped coach context without player data', () async {
      final container = ProviderContainer(
        overrides: [
          currentAppUserProvider.overrideWithValue(
            const AppUser(
              uid: 'c1',
              email: 'coach@example.com',
              displayName: 'Pep Guardiola',
              workspaces: UserWorkspaces(coach: CoachWorkspace()),
              defaultWorkspace: WorkspaceType.coach,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final engine = container.read(razContextEngineProvider);
      final snapshot = await engine.assembleContext(
        audience: RazAudience.coach,
        currentRoute: '/coach/dashboard',
      );

      expect(snapshot.system.role, equals(WorkspaceType.coach));
      expect(snapshot.coach, isNotNull);
      expect(snapshot.coach!.coachName, equals('Pep Guardiola'));
      expect(snapshot.player, isNull);
    });

    test('sensor extension point default state is clean and unconnected', () {
      const sensor = SensorContext();
      expect(sensor.hasActiveSensors, isFalse);
      expect(sensor.impactConnected, isFalse);
      expect(sensor.emgConnected, isFalse);
      expect(sensor.movementConnected, isFalse);
    });
  });
}
