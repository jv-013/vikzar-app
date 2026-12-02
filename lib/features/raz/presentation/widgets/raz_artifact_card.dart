import 'package:flutter/material.dart';

import '../../../../design_system/theme/brand_colors.dart';
import '../../../../design_system/tokens/spacing.dart';
import '../../domain/artifacts/raz_artifact.dart';

/// Renders a native, high-fidelity Vikzar visual artifact produced by RAZ OS.
class RazArtifactCard extends StatelessWidget {
  const RazArtifactCard({super.key, required this.artifact});

  final RazArtifact artifact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: SpacingTokens.space8),
      padding: const EdgeInsets.all(SpacingTokens.space16),
      decoration: BoxDecoration(
        color: BrandColors.graphiteInk,
        borderRadius: BorderRadius.circular(SpacingTokens.space12),
        border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: BrandColors.oxideRose,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: SpacingTokens.space8),
              Expanded(
                child: Text(
                  artifact.title,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: SpacingTokens.space12),
          switch (artifact) {
            RazDashboardArtifact(:final metrics, :final subtitle) => _buildDashboard(theme, metrics, subtitle),
            RazComparisonArtifact(:final periodA, :final periodB, :final items) =>
              _buildComparison(theme, periodA, periodB, items),
            RazFlowchartArtifact(:final steps) => _buildFlowchart(theme, steps),
            RazSummaryArtifact(:final bulletPoints, :final highlight) =>
              _buildSummary(theme, bulletPoints, highlight),
          },
        ],
      ),
    );
  }

  Widget _buildDashboard(ThemeData theme, List<RazMetricItem> metrics, String? subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (subtitle != null) ...[
          Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: SpacingTokens.space12),
        ],
        Wrap(
          spacing: SpacingTokens.space12,
          runSpacing: SpacingTokens.space12,
          children: [
            for (final m in metrics)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: BrandColors.plumBlack,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.15)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(m.label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          m.value,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: BrandColors.warmIvory,
                          ),
                        ),
                        if (m.unit.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          Text(m.unit, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildComparison(ThemeData theme, String periodA, String periodB, List<RazDiffItem> items) {
    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {
        0: FlexColumnWidth(2),
        1: FlexColumnWidth(1.2),
        2: FlexColumnWidth(1.2),
      },
      children: [
        TableRow(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: theme.colorScheme.outline.withValues(alpha: 0.2))),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Metric', style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(periodA, style: theme.textTheme.labelSmall?.copyWith(color: BrandColors.oxideRose)),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(periodB, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ),
          ],
        ),
        for (final item in items)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(item.metric, style: theme.textTheme.bodySmall),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(item.valueA, style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(item.valueB, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildFlowchart(ThemeData theme, List<String> steps) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < steps.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: BrandColors.oxideRose.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: BrandColors.oxideRose, width: 1.2),
                ),
                child: Text(
                  '${i + 1}',
                  style: theme.textTheme.labelSmall?.copyWith(color: BrandColors.warmIvory, fontSize: 10),
                ),
              ),
              const SizedBox(width: SpacingTokens.space12),
              Expanded(
                child: Text(steps[i], style: theme.textTheme.bodySmall),
              ),
            ],
          ),
          if (i < steps.length - 1)
            Padding(
              padding: const EdgeInsets.only(left: 9),
              child: Container(
                width: 2,
                height: 14,
                color: theme.colorScheme.outline.withValues(alpha: 0.2),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildSummary(ThemeData theme, List<String> bulletPoints, String? highlight) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (highlight != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: BrandColors.oxideRose.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: BrandColors.oxideRose.withValues(alpha: 0.4)),
            ),
            child: Text(
              highlight,
              style: theme.textTheme.labelSmall?.copyWith(color: BrandColors.oxideRose, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: SpacingTokens.space8),
        ],
        for (final bp in bulletPoints)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('• ', style: TextStyle(color: BrandColors.oxideRose, fontSize: 14)),
                Expanded(child: Text(bp, style: theme.textTheme.bodySmall)),
              ],
            ),
          ),
      ],
    );
  }
}
