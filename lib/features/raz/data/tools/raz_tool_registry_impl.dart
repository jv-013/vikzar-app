import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/player_profile.dart';
import '../../domain/artifacts/raz_artifact.dart';
import '../../domain/repositories/raz_repository.dart';
import '../../domain/tools/raz_tool.dart';

/// Registry of executable tools in RAZ OS.
abstract class RazToolRegistry {
  List<RazTool> get tools;
  RazTool? findTool(String name);
  Future<RazToolResult> executeTool(
    String name,
    RazToolContext context,
    Map<String, dynamic> params,
  );

  /// Returns OpenAPI-compatible function declarations for all registered tools,
  /// ready to be injected into a Gemini Live BidiGenerateContentSetup message.
  /// Audience-scoped: coach-only tools are included but gated server-side
  /// via RAZ OS authorization, not by omitting them from Gemini's tool list.
  List<Map<String, dynamic>> toGeminiDeclarations();
}

// ---------------------------------------------------------------------------
// PLAYER TOOLS
// ---------------------------------------------------------------------------

class GetPlayerProfileTool extends RazTool {
  @override
  String get name => 'get_player_profile';

  @override
  String get description => 'Retrieves the athlete profile, physical stats, and playing attributes.';

  @override
  RazAudience? get requiredAudience => RazAudience.player;

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': <String, dynamic>{},
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    final user = context.user;
    final profile = user?.playerProfile;

    if (profile == null) {
      return const RazToolResult(
        status: RazToolStatus.success,
        userSummary: "Your player profile is not set up yet.",
        data: {'profile': null},
      );
    }

    final summary = "${user?.displayName ?? 'Athlete'}, ${profile.level?.label ?? 'Player'} • "
        "${profile.position?.label ?? 'Position unset'} • "
        "Training: ${profile.trainingStatus?.label ?? 'Fully Available'}";

    return RazToolResult(
      status: RazToolStatus.success,
      userSummary: summary,
      data: {
        'name': user?.displayName,
        'level': profile.level?.label,
        'position': profile.position?.label,
        'preferredFoot': profile.preferredFoot?.label,
        'trainingStatus': profile.trainingStatus?.label,
        'heightCm': profile.heightCm,
        'weightKg': profile.weightKg,
      },
      artifact: RazSummaryArtifact(
        title: user?.displayName ?? 'Player Profile',
        bulletPoints: [
          "Level: ${profile.level?.label ?? 'Unset'}",
          "Position: ${profile.position?.label ?? 'Unset'}",
          "Foot: ${profile.preferredFoot?.label ?? 'Unset'}",
          "Physical: ${profile.heightCm?.toStringAsFixed(0) ?? '--'} cm • ${profile.weightKg?.toStringAsFixed(0) ?? '--'} kg",
          "Status: ${profile.trainingStatus?.label ?? 'Fully Available'}",
        ],
        highlight: profile.trainingStatus?.label,
      ),
    );
  }
}

class GetTrainingSessionsTool extends RazTool {
  @override
  String get name => 'get_training_sessions';

  @override
  String get description => 'Fetches the recent or upcoming training sessions for the athlete.';

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': {
      'limit': {'type': 'integer', 'description': 'Maximum number of sessions to return. Defaults to 5.'},
    },
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    return const RazToolResult(
      status: RazToolStatus.notAvailable,
      userSummary: 'Open Sessions for the current schedule.',
    );
  }
}

class GetTrainingSummaryTool extends RazTool {
  @override
  String get name => 'get_training_summary';

  @override
  String get description => 'Summarizes training workload and performance trends over the recent period.';

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': {
      'days': {'type': 'integer', 'description': 'Number of past days to include in the summary. Defaults to 7.'},
    },
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    return const RazToolResult(
      status: RazToolStatus.notAvailable,
      userSummary: 'Training summary data is unavailable in this conversation.',
    );
  }
}

class GetReadinessSummaryTool extends RazTool {
  @override
  String get name => 'get_readiness_summary';

  @override
  String get description => 'Returns the athlete readiness score and current physical recovery status.';

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': <String, dynamic>{},
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    final user = context.user;
    final status = user?.playerProfile?.trainingStatus ?? TrainingStatus.fullyAvailable;

    final readinessText = status == TrainingStatus.fullyAvailable
        ? "You are fully available and ready for full training intensity."
        : "Readiness is modified: ${status.label}. Respect your recovery protocol.";

    return RazToolResult(
      status: RazToolStatus.success,
      userSummary: readinessText,
      data: {'trainingStatus': status.name},
      artifact: RazDashboardArtifact(
        title: 'Readiness & Recovery',
        metrics: [
          RazMetricItem(
            label: 'Availability',
            value: status.label,
          ),
          RazMetricItem(
            label: 'Recovery Status',
            value: status == TrainingStatus.fullyAvailable ? 'Good' : 'In Progress',
          ),
        ],
      ),
    );
  }
}

class GetRecoverySummaryTool extends RazTool {
  @override
  String get name => 'get_recovery_summary';

  @override
  String get description => 'Fetches the athlete recovery status including injury types and rehabilitation timeframe.';

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': <String, dynamic>{},
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    final user = context.user;
    final profile = user?.playerProfile;
    final injuries = profile?.injuryTypes ?? const <InjuryType>{};

    final summary = injuries.isEmpty
        ? "No active injury restrictions. Recovery is on track."
        : "Active recovery: ${injuries.map((InjuryType i) => i.label).join(', ')} (${profile?.recoveryTimeframe?.label ?? 'monitoring'}).";

    return RazToolResult(
      status: RazToolStatus.success,
      userSummary: summary,
      data: <String, dynamic>{
        'injuries': injuries.map((InjuryType i) => i.name).toList(),
        'timeframe': profile?.recoveryTimeframe?.name,
      },
    );
  }
}

class CompareTrainingPeriodsTool extends RazTool {
  @override
  String get name => 'compare_training_periods';

  @override
  String get description => 'Compares training load and volume between two periods, e.g. this week vs last week.';

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': {
      'periodA': {'type': 'string', 'description': 'Label for the first period (e.g. "this week").'},
      'periodB': {'type': 'string', 'description': 'Label for the second period (e.g. "last week").'},
    },
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    return const RazToolResult(
      status: RazToolStatus.notAvailable,
      userSummary: 'There is no verified data for this training comparison.',
    );
  }
}

class GetInjuryTimelineTool extends RazTool {
  @override
  String get name => 'get_injury_timeline';

  @override
  String get description => 'Returns active injury timeline, conditions, and rehabilitation status.';

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': <String, dynamic>{},
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    final user = context.user;
    final profile = user?.playerProfile;
    final injuries = profile?.injuryTypes ?? const <InjuryType>{};

    if (injuries.isEmpty) {
      return const RazToolResult(
        status: RazToolStatus.success,
        userSummary: "You currently have no recorded injuries.",
      );
    }

    return RazToolResult(
      status: RazToolStatus.success,
      userSummary: "Active conditions: ${injuries.map((InjuryType e) => e.label).join(', ')}. Expected timeframe: ${profile?.recoveryTimeframe?.label ?? 'monitoring'}.",
      artifact: RazSummaryArtifact(
        title: 'Injury & Recovery Timeline',
        bulletPoints: [
          for (final InjuryType injury in injuries) "Condition: ${injury.label}",
          "Timeframe: ${profile?.recoveryTimeframe?.label ?? 'Ongoing'}",
          "Protocol: Progressive return to play",
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// COACH TOOLS
// ---------------------------------------------------------------------------

class GetTeamSummaryTool extends RazTool {
  @override
  String get name => 'get_team_summary';

  @override
  String get description => 'Retrieves team roster size and high-level squad status for the coach.';

  @override
  RazAudience? get requiredAudience => RazAudience.coach;

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': <String, dynamic>{},
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    return const RazToolResult(
      status: RazToolStatus.notAvailable,
      userSummary: 'Open Players for the team roster or ask me to read the live squad.',
    );
  }
}

class GetTeamReadinessTool extends RazTool {
  @override
  String get name => 'get_team_readiness';

  @override
  String get description => 'Summarizes overall squad readiness distribution across available and modified players.';

  @override
  RazAudience? get requiredAudience => RazAudience.coach;

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': <String, dynamic>{},
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    return const RazToolResult(
      status: RazToolStatus.notAvailable,
      userSummary: 'Squad readiness has no verified data to summarize.',
    );
  }
}

class GetPlayersNeedingAttentionTool extends RazTool {
  @override
  String get name => 'get_players_needing_attention';

  @override
  String get description => 'Identifies players with high fatigue, injury risk, or modified training status.';

  @override
  RazAudience? get requiredAudience => RazAudience.coach;

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': <String, dynamic>{},
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    return const RazToolResult(
      status: RazToolStatus.notAvailable,
      userSummary: 'Open the coach dashboard for recorded alerts and live player status.',
    );
  }
}

// ---------------------------------------------------------------------------
// WRITE TOOLS (Strict Authorization & Input Validation)
// ---------------------------------------------------------------------------

class CreateTrainingSessionTool extends RazTool {
  @override
  String get name => 'create_training_session';

  @override
  String get description => 'Creates a new training session plan. Requires user confirmation before saving.';

  @override
  bool get requiresConfirmation => true;

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': {
      'title': {'type': 'string', 'description': 'Name or label for the training session.'},
      'type': {'type': 'string', 'description': 'Session type, e.g. "strength", "endurance", "recovery".'},
      'durationMinutes': {'type': 'integer', 'description': 'Planned duration in minutes.'},
      'notes': {'type': 'string', 'description': 'Optional coach notes or objectives.'},
    },
    'required': ['title'],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    return const RazToolResult(
      status: RazToolStatus.notAvailable,
      userSummary: 'Open Sessions to create and save the plan.',
    );
  }
}

class ScheduleTrainingSessionTool extends RazTool {
  @override
  String get name => 'schedule_training_session';

  @override
  String get description => 'Schedules a date and time for a training session. Requires user confirmation.';

  @override
  bool get requiresConfirmation => true;

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': {
      'time': {'type': 'string', 'description': 'When to schedule the session, e.g. "tomorrow at 9am" or an ISO 8601 datetime.'},
      'sessionId': {'type': 'string', 'description': 'Optional ID of an existing draft session to schedule.'},
    },
    'required': ['time'],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    return const RazToolResult(
      status: RazToolStatus.notAvailable,
      userSummary: 'Open Sessions to select a time and save the session.',
    );
  }
}

// ---------------------------------------------------------------------------
// VISUAL TOOLS
// ---------------------------------------------------------------------------

class CreateDashboardTool extends RazTool {
  @override
  String get name => 'create_dashboard';

  @override
  String get description => 'Generates a visual metrics dashboard showing performance and recovery data.';

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': {
      'focus': {'type': 'string', 'description': 'What to highlight, e.g. "performance", "recovery", "load".'},
    },
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    return const RazToolResult(
      status: RazToolStatus.notAvailable,
      userSummary: 'Open the live dashboard for recorded metrics.',
    );
  }
}

class CreateFlowchartTool extends RazTool {
  @override
  String get name => 'create_flowchart';

  @override
  String get description => 'Generates a visual step-by-step flowchart or training/recovery routine.';

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': {
      'topic': {'type': 'string', 'description': 'The subject of the flowchart, e.g. "recovery routine", "warm-up protocol".'},
    },
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    return const RazToolResult(
      status: RazToolStatus.notAvailable,
      userSummary: 'Verified recovery flowcharts are unavailable.',
    );
  }
}

class CreateComparisonViewTool extends RazTool {
  @override
  String get name => 'create_comparison_view';

  @override
  String get description => 'Produces a visual comparison between two training blocks or time periods.';

  @override
  Map<String, dynamic> get schema => {
    'type': 'object',
    'properties': {
      'periodA': {'type': 'string', 'description': 'First period label, e.g. "this week".'},
      'periodB': {'type': 'string', 'description': 'Second period label, e.g. "last week".'},
      'metrics': {
        'type': 'array',
        'items': {'type': 'string'},
        'description': 'Metrics to compare, e.g. ["sprint distance", "total load"].',
      },
    },
    'required': <String>[],
  };

  @override
  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params) async {
    return const RazToolResult(
      status: RazToolStatus.notAvailable,
      userSummary: 'There is no verified data for this comparison.',
    );
  }
}

// ---------------------------------------------------------------------------
// REGISTRY IMPLEMENTATION
// ---------------------------------------------------------------------------

class RazToolRegistryImpl implements RazToolRegistry {
  RazToolRegistryImpl() {
    _registerAll([
      // Player
      GetPlayerProfileTool(),
      GetTrainingSessionsTool(),
      GetTrainingSummaryTool(),
      GetReadinessSummaryTool(),
      GetRecoverySummaryTool(),
      CompareTrainingPeriodsTool(),
      GetInjuryTimelineTool(),
      // Coach
      GetTeamSummaryTool(),
      GetTeamReadinessTool(),
      GetPlayersNeedingAttentionTool(),
      // Write
      CreateTrainingSessionTool(),
      ScheduleTrainingSessionTool(),
      // Visual
      CreateDashboardTool(),
      CreateFlowchartTool(),
      CreateComparisonViewTool(),
    ]);
  }

  final Map<String, RazTool> _toolsByName = {};

  void _registerAll(List<RazTool> tools) {
    for (final tool in tools) {
      _toolsByName[tool.name] = tool;
    }
  }

  @override
  List<RazTool> get tools => _toolsByName.values.toList();

  @override
  RazTool? findTool(String name) => _toolsByName[name];

  @override
  Future<RazToolResult> executeTool(
    String name,
    RazToolContext context,
    Map<String, dynamic> params,
  ) async {
    final tool = findTool(name);
    if (tool == null) {
      return RazToolResult(
        status: RazToolStatus.failure,
        userSummary: "The requested capability \"$name\" is not registered in RAZ OS.",
        errorMessage: "Tool $name not found",
      );
    }

    if (tool.requiredAudience != null && tool.requiredAudience != context.audience) {
      return RazToolResult.unauthorized(
        "This action is restricted to ${tool.requiredAudience!.name} accounts.",
      );
    }

    return tool.execute(context, params);
  }

  /// Converts all registered [RazTool]s to Gemini Live function declarations.
  /// Used by [RazConversationManager] when building [RazRealtimeConfig].
  /// Schema follows the OpenAPI 3.0 subset that Gemini Live accepts.
  @override
  List<Map<String, dynamic>> toGeminiDeclarations() {
    return _toolsByName.values.map((tool) {
      return <String, dynamic>{
        'name': tool.name,
        'description': tool.description,
        if (tool.schema.isNotEmpty) 'parameters': tool.schema,
      };
    }).toList();
  }
}

final razToolRegistryProvider = Provider<RazToolRegistry>((ref) {
  return RazToolRegistryImpl();
});
