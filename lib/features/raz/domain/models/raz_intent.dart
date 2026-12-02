/// Intent categories supported by RAZ OS.
enum RazIntentType {
  /// General conversational intelligence / Q&A.
  ask,

  /// Deep metric, session, or performance analysis.
  analyze,

  /// Creating plans, workouts, or custom routines.
  create,

  /// Scheduling training sessions or recovery periods.
  schedule,

  /// Producing visual artifacts (dashboards, charts, comparisons).
  visualize,

  /// Comparative analysis between two timeframes, athletes, or metrics.
  compare,

  /// Coaching operations (roster analysis, player attention checks).
  coach,

  /// In-app screen or feature navigation.
  navigate,

  /// Unrecognized or ambiguous intent.
  unknown,
}

/// A structured, classified intent extracted from user input.
class RazIntent {
  const RazIntent({
    required this.type,
    required this.rawText,
    this.confidence = 1.0,
    this.targetTool,
    this.parameters = const {},
    this.targetRoute,
  });

  final RazIntentType type;
  final String rawText;
  final double confidence;
  final String? targetTool;
  final Map<String, dynamic> parameters;
  final String? targetRoute;

  @override
  String toString() =>
      'RazIntent(type: $type, tool: $targetTool, confidence: $confidence, params: $parameters)';
}
