import 'package:flutter_test/flutter_test.dart';
import 'package:vikzar/features/raz/data/router/raz_intent_router_impl.dart';
import 'package:vikzar/features/raz/domain/context/raz_context_snapshot.dart';
import 'package:vikzar/features/raz/domain/models/raz_intent.dart';
import 'package:vikzar/features/raz/domain/repositories/raz_repository.dart';
import 'package:vikzar/shared/models/workspace_type.dart';

void main() {
  group('RazIntentRouter', () {
    const router = RazIntentRouterImpl();
    final systemContext = SystemContext(
      role: WorkspaceType.player,
      timestamp: DateTime.now(),
    );
    final context = RazContextSnapshot(system: systemContext);

    test('routes profile and stats requests to get_player_profile', () async {
      final intent = await router.routeIntent(
        'show my profile stats',
        audience: RazAudience.player,
        context: context,
      );
      expect(intent.type, equals(RazIntentType.analyze));
      expect(intent.targetTool, equals('get_player_profile'));
    });

    test('routes readiness query to get_readiness_summary', () async {
      final intent = await router.routeIntent(
        'How is my readiness today?',
        audience: RazAudience.player,
        context: context,
      );
      expect(intent.type, equals(RazIntentType.analyze));
      expect(intent.targetTool, equals('get_readiness_summary'));
    });

    test('routes recovery and injury queries to appropriate tools', () async {
      final recoveryIntent = await router.routeIntent(
        'how is my recovery',
        audience: RazAudience.player,
        context: context,
      );
      expect(recoveryIntent.targetTool, equals('get_recovery_summary'));

      final injuryIntent = await router.routeIntent(
        'show my injury timeline',
        audience: RazAudience.player,
        context: context,
      );
      expect(injuryIntent.targetTool, equals('get_injury_timeline'));
    });

    test('routes comparisons to compare_training_periods', () async {
      final intent = await router.routeIntent(
        'compare this week with last week',
        audience: RazAudience.player,
        context: context,
      );
      expect(intent.type, equals(RazIntentType.compare));
      expect(intent.targetTool, equals('compare_training_periods'));
    });

    test('routes visualization commands to visual tools', () async {
      final dashIntent = await router.routeIntent(
        'create dashboard for me',
        audience: RazAudience.player,
        context: context,
      );
      expect(dashIntent.type, equals(RazIntentType.visualize));
      expect(dashIntent.targetTool, equals('create_dashboard'));

      final flowIntent = await router.routeIntent(
        'create flowchart of recovery',
        audience: RazAudience.player,
        context: context,
      );
      expect(flowIntent.type, equals(RazIntentType.visualize));
      expect(flowIntent.targetTool, equals('create_flowchart'));
    });

    test('routes coach queries only when audience is coach', () async {
      final playerIntent = await router.routeIntent(
        'team readiness',
        audience: RazAudience.player,
        context: context,
      );
      // Player audience defaults to conversational ask for coach queries
      expect(playerIntent.type, equals(RazIntentType.ask));

      final coachIntent = await router.routeIntent(
        'team readiness',
        audience: RazAudience.coach,
        context: context,
      );
      expect(coachIntent.type, equals(RazIntentType.coach));
      expect(coachIntent.targetTool, equals('get_team_readiness'));
    });

    test('routes open conversational questions to ask intent with no target tool', () async {
      final intent = await router.routeIntent(
        'What should I eat before tomorrow\'s match?',
        audience: RazAudience.player,
        context: context,
      );
      expect(intent.type, equals(RazIntentType.ask));
      expect(intent.targetTool, isNull);
    });
  });
}
