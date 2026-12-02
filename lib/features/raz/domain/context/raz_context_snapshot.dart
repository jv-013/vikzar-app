import '../../../../shared/models/app_user.dart';
import '../../../../shared/models/player_profile.dart';
import '../../../../shared/models/workspace_type.dart';

/// Scoped athlete context for player interactions.
class PlayerContext {
  const PlayerContext({
    this.name,
    this.level,
    this.position,
    this.preferredFoot,
    this.trainingStatus,
    this.injuryTypes = const {},
    this.recoveryTimeframe,
    this.recentSessionsCount = 0,
  });

  final String? name;
  final PlayingLevel? level;
  final PlayingPosition? position;
  final PreferredFoot? preferredFoot;
  final TrainingStatus? trainingStatus;
  final Set<InjuryType> injuryTypes;
  final RecoveryTimeframe? recoveryTimeframe;
  final int recentSessionsCount;

  factory PlayerContext.fromUser(AppUser? user) {
    if (user == null) return const PlayerContext();
    final profile = user.playerProfile;
    return PlayerContext(
      name: user.displayName,
      level: profile?.level,
      position: profile?.position,
      preferredFoot: profile?.preferredFoot,
      trainingStatus: profile?.trainingStatus,
      injuryTypes: profile?.injuryTypes ?? const {},
      recoveryTimeframe: profile?.recoveryTimeframe,
    );
  }

  Map<String, dynamic> toMap() => {
    if (name != null) 'name': name,
    if (level != null) 'level': level!.name,
    if (position != null) 'position': position!.name,
    if (preferredFoot != null) 'preferredFoot': preferredFoot!.name,
    if (trainingStatus != null) 'trainingStatus': trainingStatus!.name,
    if (injuryTypes.isNotEmpty) 'injuryTypes': injuryTypes.map((e) => e.name).toList(),
    if (recoveryTimeframe != null) 'recoveryTimeframe': recoveryTimeframe!.name,
    'recentSessionsCount': recentSessionsCount,
  };
}

/// Scoped team & squad context for coach interactions.
class CoachContext {
  const CoachContext({
    this.coachName,
    this.teamName,
    this.rosterCount = 0,
    this.playersNeedingAttentionCount = 0,
    this.upcomingSessionsCount = 0,
  });

  final String? coachName;
  final String? teamName;
  final int rosterCount;
  final int playersNeedingAttentionCount;
  final int upcomingSessionsCount;

  Map<String, dynamic> toMap() => {
    if (coachName != null) 'coachName': coachName,
    if (teamName != null) 'teamName': teamName,
    'rosterCount': rosterCount,
    'playersNeedingAttentionCount': playersNeedingAttentionCount,
    'upcomingSessionsCount': upcomingSessionsCount,
  };
}

/// System, navigation, and runtime state.
class SystemContext {
  const SystemContext({
    required this.role,
    this.currentRoute = '',
    this.activeScreen = '',
    required this.timestamp,
  });

  final WorkspaceType role;
  final String currentRoute;
  final String activeScreen;
  final DateTime timestamp;

  Map<String, dynamic> toMap() => {
    'role': role.name,
    'currentRoute': currentRoute,
    'activeScreen': activeScreen,
    'timestamp': timestamp.toIso8601String(),
  };
}

/// Extension point for future sensor & hardware context providers:
/// - Impact
/// - EMG
/// - Movement
/// - Load
/// - Readiness
/// - Football Intelligence
///
/// Marked as ARCHITECTURALLY READY — sensor providers will plug in here
/// without requiring refactors to the Conversation Core or Intent Router.
class SensorContext {
  const SensorContext({
    this.impactConnected = false,
    this.emgConnected = false,
    this.movementConnected = false,
    this.sensorReadinessScore,
    this.sensorLoadIndex,
  });

  final bool impactConnected;
  final bool emgConnected;
  final bool movementConnected;
  final double? sensorReadinessScore;
  final double? sensorLoadIndex;

  bool get hasActiveSensors => impactConnected || emgConnected || movementConnected;

  Map<String, dynamic> toMap() => {
    'hasActiveSensors': hasActiveSensors,
    'impactConnected': impactConnected,
    'emgConnected': emgConnected,
    'movementConnected': movementConnected,
    if (sensorReadinessScore != null) 'sensorReadinessScore': sensorReadinessScore,
    if (sensorLoadIndex != null) 'sensorLoadIndex': sensorLoadIndex,
  };
}

/// Unified, scoped context snapshot assembled by the Context Engine.
class RazContextSnapshot {
  const RazContextSnapshot({
    required this.system,
    this.player,
    this.coach,
    this.sensor = const SensorContext(),
  });

  final SystemContext system;
  final PlayerContext? player;
  final CoachContext? coach;
  final SensorContext sensor;

  Map<String, dynamic> toMap() => {
    'system': system.toMap(),
    if (player != null) 'player': player!.toMap(),
    if (coach != null) 'coach': coach!.toMap(),
    if (sensor.hasActiveSensors) 'sensor': sensor.toMap(),
  };
}
