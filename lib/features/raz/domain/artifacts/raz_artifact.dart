/// Unified artifact contract with typed variants for RAZ visual outputs.
sealed class RazArtifact {
  const RazArtifact({required this.title});

  final String title;
}

class RazMetricItem {
  const RazMetricItem({
    required this.label,
    required this.value,
    this.unit = '',
    this.statusColor,
  });

  final String label;
  final String value;
  final String unit;
  final String? statusColor;
}

/// A structured dashboard artifact (e.g. Readiness, Load, Recovery overview).
class RazDashboardArtifact extends RazArtifact {
  const RazDashboardArtifact({
    required super.title,
    required this.metrics,
    this.subtitle,
  });

  final String? subtitle;
  final List<RazMetricItem> metrics;
}

class RazDiffItem {
  const RazDiffItem({
    required this.metric,
    required this.valueA,
    required this.valueB,
    this.changePercentage,
  });

  final String metric;
  final String valueA;
  final String valueB;
  final double? changePercentage;
}

/// A structured visual comparison between two periods, athletes, or metrics.
class RazComparisonArtifact extends RazArtifact {
  const RazComparisonArtifact({
    required super.title,
    required this.periodA,
    required this.periodB,
    required this.items,
  });

  final String periodA;
  final String periodB;
  final List<RazDiffItem> items;
}

/// A step-by-step flowchart or routine artifact.
class RazFlowchartArtifact extends RazArtifact {
  const RazFlowchartArtifact({
    required super.title,
    required this.steps,
  });

  final List<String> steps;
}

/// A concise executive summary or report artifact.
class RazSummaryArtifact extends RazArtifact {
  const RazSummaryArtifact({
    required super.title,
    required this.bulletPoints,
    this.highlight,
  });

  final List<String> bulletPoints;
  final String? highlight;
}
