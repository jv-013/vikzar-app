import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/context/raz_context_snapshot.dart';
import '../../domain/models/raz_intent.dart';
import '../../domain/repositories/raz_repository.dart';
import '../../domain/router/raz_intent_router.dart';

/// Standard RAZ OS Intent Router.
///
/// Implements deterministic structured matching for well-defined commands,
/// falling back to conversational LLM handling for open-ended queries.
class RazIntentRouterImpl implements RazIntentRouter {
  const RazIntentRouterImpl();

  @override
  Future<RazIntent> routeIntent(
    String text, {
    required RazAudience audience,
    required RazContextSnapshot context,
  }) async {
    final lower = text.trim().toLowerCase();

    // 1. Explicit Creation & Visual Artifacts (Priority 1)
    if (lower.contains('create dashboard') || lower.contains('show dashboard') || lower.contains('visualize my data')) {
      return RazIntent(
        type: RazIntentType.visualize,
        rawText: text,
        targetTool: 'create_dashboard',
      );
    }
    if (lower.contains('flowchart') || lower.contains('routine flow')) {
      return RazIntent(
        type: RazIntentType.visualize,
        rawText: text,
        targetTool: 'create_flowchart',
      );
    }
    if (lower.contains('visualize comparison') || lower.contains('compare workload visually')) {
      return RazIntent(
        type: RazIntentType.visualize,
        rawText: text,
        targetTool: 'create_comparison_view',
      );
    }

    // 2. Action & Scheduling Tools
    if (lower.startsWith('schedule training') || lower.startsWith('schedule session')) {
      return RazIntent(
        type: RazIntentType.schedule,
        rawText: text,
        targetTool: 'schedule_training_session',
      );
    }
    if (lower.startsWith('create training') || lower.startsWith('create session')) {
      return RazIntent(
        type: RazIntentType.create,
        rawText: text,
        targetTool: 'create_training_session',
      );
    }

    // 3. Coach Operations (When Audience is Coach)
    if (audience == RazAudience.coach) {
      if (lower.contains('team readiness') || lower.contains('squad readiness')) {
        return RazIntent(
          type: RazIntentType.coach,
          rawText: text,
          targetTool: 'get_team_readiness',
        );
      }
      if (lower.contains('team summary') || lower.contains('squad summary') || lower.contains('squad status') || lower.contains('team overview')) {
        return RazIntent(
          type: RazIntentType.coach,
          rawText: text,
          targetTool: 'get_team_summary',
        );
      }
      if (lower.contains('who needs attention') || lower.contains('players needing attention') || lower.contains('who needs recovery')) {
        return RazIntent(
          type: RazIntentType.coach,
          rawText: text,
          targetTool: 'get_players_needing_attention',
        );
      }
    }

    // 4. Comparative Analysis
    if (lower.contains('compare this week') || lower.contains('compare with last week') || lower.contains('compare training')) {
      return RazIntent(
        type: RazIntentType.compare,
        rawText: text,
        targetTool: 'compare_training_periods',
      );
    }

    // 5. Athlete Readiness & Recovery
    if (lower.contains('team readiness') || lower.contains('squad readiness')) {
      // If a player asks about team readiness, fallback to conversational ask
      return RazIntent(
        type: RazIntentType.ask,
        rawText: text,
      );
    }
    if (lower.contains('readiness') || lower.contains('am i ready') || lower.contains('how is my ready')) {
      return RazIntent(
        type: RazIntentType.analyze,
        rawText: text,
        targetTool: 'get_readiness_summary',
      );
    }
    if (lower.contains('injury') || lower.contains('injuries') || lower.contains('injury timeline')) {
      return RazIntent(
        type: RazIntentType.analyze,
        rawText: text,
        targetTool: 'get_injury_timeline',
      );
    }
    if (lower.contains('recovery') || lower.contains('how is my recovery') || lower.contains('rehab')) {
      return RazIntent(
        type: RazIntentType.analyze,
        rawText: text,
        targetTool: 'get_recovery_summary',
      );
    }

    // 6. Navigation & Athlete Profile
    if (lower.contains('my profile') || lower.contains('show profile') || lower.contains('my stats')) {
      return RazIntent(
        type: RazIntentType.analyze,
        rawText: text,
        targetTool: 'get_player_profile',
      );
    }

    // 7. Training Sessions & Schedule
    if (lower.contains('sessions') || lower.contains('my schedule') || lower.contains('upcoming training')) {
      return RazIntent(
        type: RazIntentType.analyze,
        rawText: text,
        targetTool: 'get_training_sessions',
      );
    }

    // 8. Default Conversational LLM Handling
    return RazIntent(
      type: RazIntentType.ask,
      rawText: text,
    );
  }
}

final razIntentRouterProvider = Provider<RazIntentRouter>((ref) {
  return const RazIntentRouterImpl();
});
