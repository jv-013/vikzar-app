import 'package:flutter_test/flutter_test.dart';
import 'package:vikzar/features/raz/data/tools/raz_tool_registry_impl.dart';
import 'package:vikzar/features/raz/domain/artifacts/raz_artifact.dart';
import 'package:vikzar/features/raz/domain/context/raz_context_snapshot.dart';
import 'package:vikzar/features/raz/domain/repositories/raz_repository.dart';
import 'package:vikzar/features/raz/domain/tools/raz_tool.dart';
import 'package:vikzar/shared/models/app_user.dart';
import 'package:vikzar/shared/models/player_profile.dart';
import 'package:vikzar/shared/models/user_workspaces.dart';
import 'package:vikzar/shared/models/workspace_type.dart';

void main() {
  group('RazToolRegistry', () {
    late RazToolRegistry registry;

    setUp(() {
      registry = RazToolRegistryImpl();
    });

    test('registers all initial Player, Coach, Write, and Visual tools', () {
      final names = registry.tools.map((t) => t.name).toList();
      expect(names, contains('get_player_profile'));
      expect(names, contains('get_training_sessions'));
      expect(names, contains('get_training_summary'));
      expect(names, contains('get_readiness_summary'));
      expect(names, contains('get_recovery_summary'));
      expect(names, contains('compare_training_periods'));
      expect(names, contains('get_injury_timeline'));
      expect(names, contains('get_team_summary'));
      expect(names, contains('get_team_readiness'));
      expect(names, contains('get_players_needing_attention'));
      expect(names, contains('create_training_session'));
      expect(names, contains('schedule_training_session'));
      expect(names, contains('create_dashboard'));
      expect(names, contains('create_flowchart'));
      expect(names, contains('create_comparison_view'));
    });

    test('executes get_player_profile with real user data and produces summary artifact', () async {
      const user = AppUser(
        uid: 'user1',
        email: 'athlete@vikzar.com',
        displayName: 'Alex Hunter',
        workspaces: UserWorkspaces(player: PlayerWorkspace()),
        defaultWorkspace: WorkspaceType.player,
        playerProfile: PlayerProfile(
          level: PlayingLevel.academy,
          position: PlayingPosition.forward,
          preferredFoot: PreferredFoot.right,
          trainingStatus: TrainingStatus.fullyAvailable,
          heightCm: 184,
          weightKg: 76,
        ),
      );

      final context = RazToolContext(
        user: user,
        audience: RazAudience.player,
        contextSnapshot: RazContextSnapshot(
          system: SystemContext(role: WorkspaceType.player, timestamp: DateTime.now()),
        ),
      );

      final result = await registry.executeTool('get_player_profile', context, {});
      expect(result.status, equals(RazToolStatus.success));
      expect(result.userSummary, contains('Alex Hunter'));
      expect(result.userSummary, contains('Academy'));
      expect(result.userSummary, contains('Forward'));
      expect(result.artifact, isA<RazSummaryArtifact>());
    });

    test('enforces role authorization on Coach-only tools', () async {
      final playerContext = RazToolContext(
        audience: RazAudience.player,
        contextSnapshot: RazContextSnapshot(
          system: SystemContext(role: WorkspaceType.player, timestamp: DateTime.now()),
        ),
      );

      final result = await registry.executeTool('get_team_summary', playerContext, {});
      expect(result.status, equals(RazToolStatus.unauthorized));
      expect(result.userSummary, contains('restricted to coach'));
    });

    test('declines dashboard and scheduling actions with no backing data or write', () async {
      final context = RazToolContext(
        audience: RazAudience.player,
        contextSnapshot: RazContextSnapshot(
          system: SystemContext(role: WorkspaceType.player, timestamp: DateTime.now()),
        ),
      );

      final result = await registry.executeTool('create_dashboard', context, {});
      expect(result.status, RazToolStatus.notAvailable);
      expect(result.artifact, isNull);

      final scheduling = await registry.executeTool(
        'schedule_training_session', context, {'time': 'tomorrow'},
      );
      expect(scheduling.status, RazToolStatus.notAvailable);
      expect(scheduling.userSummary, contains('Open Sessions'));
      expect(scheduling.data, isEmpty);
    });
  });
}
