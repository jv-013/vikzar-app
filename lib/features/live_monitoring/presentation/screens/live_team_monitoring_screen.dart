import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../design_system/components/vikzar_status_chip.dart';
import '../../../../design_system/theme/brand_colors.dart';
import '../../../../design_system/theme/vikzar_elevation.dart';
import '../../../../design_system/tokens/radius.dart';
import '../../../../design_system/tokens/spacing.dart';
import '../../../../routing/app_router.dart';
import '../../../../shared/models/workspace_type.dart';
import '../../../../shared/widgets/fade_scale_in.dart';
import '../../../../shared/widgets/section_empty_state.dart';
import '../../../raz/presentation/widgets/raz_read_aloud_button.dart';
import '../../domain/models/live_player_metrics.dart';
import '../../domain/models/live_squad_readout.dart';
import '../controllers/live_monitoring_controller.dart';

/// Live telemetry for the coach's active team.
class LiveTeamMonitoringScreen extends ConsumerStatefulWidget {
  const LiveTeamMonitoringScreen({super.key});

  @override
  ConsumerState<LiveTeamMonitoringScreen> createState() => _LiveTeamMonitoringScreenState();
}

class _LiveTeamMonitoringScreenState extends ConsumerState<LiveTeamMonitoringScreen> {
  bool _isPitchView = false;
  bool _showSimulation = false;
  late final Timer _freshnessTimer;

  @override
  void initState() {
    super.initState();
    _freshnessTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (ref.read(liveMonitoringControllerProvider).hasValue) setState(() {});
    });
  }

  @override
  void dispose() {
    _freshnessTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final liveAsync = ref.watch(liveMonitoringControllerProvider);
    final livePlayers = liveAsync.value?.fold(
      onSuccess: (players) => players,
      onFailure: (_) => const <LivePlayerMetrics>[],
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Live Team Monitoring'),
        actions: [
          if (livePlayers != null && livePlayers.isNotEmpty)
            RazReadAloudButton(
              text: liveSquadReadout(livePlayers, DateTime.now()),
              tooltip: 'RAZ read live squad',
              onDeviceOnly: true,
            ),
          if (_showSimulation && (livePlayers?.isEmpty ?? true))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Chip(
                label: const Text('Simulation', style: TextStyle(fontSize: 11)),
                deleteIcon: const Icon(Symbols.close, size: 14),
                onDeleted: () => setState(() => _showSimulation = false),
              ),
            ),
          IconButton(
            icon: Icon(_isPitchView ? Symbols.grid_view : Symbols.sports_soccer),
            tooltip: _isPitchView ? 'Switch to Grid View' : 'Switch to Pitch View',
            onPressed: () => setState(() => _isPitchView = !_isPitchView),
          ),
          const SizedBox(width: SpacingTokens.space8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (GoRouter.maybeOf(context) != null) {
            context.push(AppRoute.razPath(WorkspaceType.coach));
          }
        },
        backgroundColor: theme.colorScheme.surface,
        elevation: 6,
        icon: ClipOval(
          child: Image.asset(
            'assets/branding/raz_orb_square.png',
            width: 28,
            height: 28,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Icon(
              Symbols.smart_toy,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        label: Text(
          'Ask RAZ',
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: FadeScaleIn(
          child: liveAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SectionEmptyState(
              icon: Symbols.error,
              headline: "Couldn't load live monitoring.",
              body: 'Check your connection and try again.',
            ),
            data: (result) => result.fold(
              onSuccess: (players) {
                if (players.isEmpty && !_showSimulation) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SectionEmptyState(
                          icon: Symbols.sensors,
                          headline: 'Start a training session from your '
                              "team's laptop to see live data here.",
                          actionLabel: 'Back to Home',
                          onAction: () => context.go(AppRoute.homePath(WorkspaceType.coach)),
                        ),
                        const SizedBox(height: SpacingTokens.space8),
                        FilledButton.tonalIcon(
                          icon: const Icon(Symbols.sports_soccer),
                          label: const Text('Preview 22-Player Tactical Pitch'),
                          onPressed: () => setState(() {
                            _showSimulation = true;
                            _isPitchView = true;
                          }),
                        ),
                      ],
                    ),
                  );
                }
                final activePlayers = (players.isEmpty && _showSimulation)
                    ? _build22SimulationSquad()
                    : players;
                final sorted = [...activePlayers]..sort(_byRiskThenLoad);

                if (_isPitchView) {
                  return _TacticalPitchView(
                    players: sorted,
                    onPlayerTap: (player) => _showPlayerSpotlight(context, player),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = _columnsFor(constraints.maxWidth);
                    return GridView.builder(
                      padding: const EdgeInsets.all(SpacingTokens.space16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: SpacingTokens.space12,
                        crossAxisSpacing: SpacingTokens.space12,
                        childAspectRatio: 1.3,
                      ),
                      itemCount: sorted.length,
                      itemBuilder: (context, index) => _PlayerLiveCard(
                        player: sorted[index],
                        onTap: () => _showPlayerSpotlight(context, sorted[index]),
                      ),
                    );
                  },
                );
              },
              onFailure: (_) => const SectionEmptyState(
                icon: Symbols.error,
                headline: "Couldn't load live monitoring.",
                body: 'Check your connection and try again.',
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<LivePlayerMetrics> _build22SimulationSquad() {
    final now = DateTime.now();
    final roster = [
      ('Vikram Z.', 420.0, 24.0, LiveRiskLevel.low),
      ('Marcus R.', 485.0, 88.0, LiveRiskLevel.critical),
      ('Rasheed K.', 390.0, 18.0, LiveRiskLevel.low),
      ('Lucas M.', 450.0, 52.0, LiveRiskLevel.moderate),
      ('Arjun S.', 370.0, 20.0, LiveRiskLevel.low),
      ('David C.', 410.0, 31.0, LiveRiskLevel.low),
      ('Carlos B.', 340.0, 22.0, LiveRiskLevel.low),
      ('Nathan P.', 360.0, 15.0, LiveRiskLevel.low),
      ('Kevin O.', 355.0, 19.0, LiveRiskLevel.low),
      ('Tariq A.', 330.0, 25.0, LiveRiskLevel.low),
      ('Samir N.', 180.0, 10.0, LiveRiskLevel.low),
      // Sparring XI
      ('Liam B.', 415.0, 22.0, LiveRiskLevel.low),
      ('Ethan J.', 430.0, 60.0, LiveRiskLevel.moderate),
      ('Mason T.', 380.0, 16.0, LiveRiskLevel.low),
      ('Noah W.', 440.0, 48.0, LiveRiskLevel.moderate),
      ('Oliver K.', 365.0, 19.0, LiveRiskLevel.low),
      ('Elijah P.', 395.0, 28.0, LiveRiskLevel.low),
      ('James H.', 345.0, 21.0, LiveRiskLevel.low),
      ('Benjamin R.', 350.0, 14.0, LiveRiskLevel.low),
      ('Lucas V.', 358.0, 17.0, LiveRiskLevel.low),
      ('Henry G.', 325.0, 20.0, LiveRiskLevel.low),
      ('Daniel S.', 175.0, 8.0, LiveRiskLevel.low),
    ];

    return [
      for (int i = 0; i < roster.length; i++)
        LivePlayerMetrics(
          playerId: 'sim-player-${i + 1}',
          sessionId: 'sim-session-live',
          displayName: roster[i].$1,
          connectionStatus: LiveConnectionStatus.connected,
          lastTickAt: now,
          currentRiskScore: roster[i].$3,
          currentRiskLevel: roster[i].$4,
          currentLoad: roster[i].$2,
          cumulativeImpacts: (roster[i].$2 / 20).round(),
        ),
    ];
  }
}

int _columnsFor(double width) {
  if (width < 600) return 1;
  if (width < 840) return 2;
  if (width < 1200) return 3;
  return 4;
}

int _riskSeverity(LiveRiskLevel? level) => switch (level) {
  null => -1,
  LiveRiskLevel.low => 0,
  LiveRiskLevel.moderate => 1,
  LiveRiskLevel.high => 2,
  LiveRiskLevel.critical => 3,
};

int _byRiskThenLoad(LivePlayerMetrics a, LivePlayerMetrics b) {
  final severity = _riskSeverity(b.currentRiskLevel).compareTo(_riskSeverity(a.currentRiskLevel));
  if (severity != 0) return severity;
  return (b.peakAccelerationG ?? b.currentLoad ?? -1).compareTo(a.peakAccelerationG ?? a.currentLoad ?? -1);
}

Color _riskColor(BuildContext context, LiveRiskLevel? level) {
  final colorScheme = Theme.of(context).colorScheme;
  return switch (level) {
    null => colorScheme.secondary,
    LiveRiskLevel.low => colorScheme.secondary,
    LiveRiskLevel.moderate => colorScheme.primary,
    LiveRiskLevel.high => colorScheme.primary,
    LiveRiskLevel.critical => BrandColors.alertCrimson,
  };
}

String _riskLabel(LiveRiskLevel? level) => switch (level) {
  null => 'Measured telemetry',
  LiveRiskLevel.low => 'Normal',
  LiveRiskLevel.moderate => 'Elevated',
  LiveRiskLevel.high => 'High',
  LiveRiskLevel.critical => 'Critical',
};

Color _connectionColor(BuildContext context, LiveConnectionStatus status) {
  final colorScheme = Theme.of(context).colorScheme;
  return switch (status) {
    LiveConnectionStatus.connected => colorScheme.secondary,
    LiveConnectionStatus.degraded || LiveConnectionStatus.reconnecting => colorScheme.primary,
    LiveConnectionStatus.disconnected => colorScheme.onSurfaceVariant,
  };
}

class _PlayerLiveCard extends StatelessWidget {
  const _PlayerLiveCard({required this.player, this.onTap});

  final LivePlayerMetrics player;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final elevation = theme.extension<VikzarElevation>();
    final background = elevation == null
        ? theme.colorScheme.surface
        : Color.alphaBlend(elevation.level1Overlay, theme.colorScheme.surface);
    final isElevatedOrAbove = _riskSeverity(player.currentRiskLevel) >= 1;
    final riskColor = _riskColor(context, player.currentRiskLevel);
    final battery = player.lowestBattery;
    final stale = player.isStaleAt(DateTime.now());
    final peak = player.peakAccelerationG;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: RadiusTokens.mediumRadius,
        child: Container(
          padding: const EdgeInsets.all(SpacingTokens.space16),
          decoration: BoxDecoration(
            color: background,
            borderRadius: RadiusTokens.mediumRadius,
            border: !stale && isElevatedOrAbove ? Border.all(color: riskColor, width: 1.5) : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.12),
                    child: Icon(Symbols.person, size: 18, color: theme.colorScheme.onSurface),
                  ),
                  const SizedBox(width: SpacingTokens.space8),
                  Expanded(
                    child: Text(
                      player.displayName.isEmpty ? 'Player' : player.displayName,
                      style: theme.textTheme.titleSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _ConnectionDot(
                    color: _connectionColor(context, stale ? LiveConnectionStatus.disconnected : player.connectionStatus),
                  ),
                ],
              ),
              const SizedBox(height: SpacingTokens.space12),
              VikzarStatusChip(
                label: stale ? 'Stale' : _riskLabel(player.currentRiskLevel),
                color: stale ? theme.colorScheme.onSurfaceVariant : riskColor,
              ),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stale ? '—' : peak?.toStringAsFixed(1) ?? player.currentLoad?.toStringAsFixed(0) ?? '—',
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          peak == null ? 'Load' : 'Peak acceleration (g)',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (battery != null)
                    Row(
                      children: [
                        Icon(Symbols.battery_std, size: 16, color: theme.colorScheme.onSurfaceVariant),
                        const SizedBox(width: SpacingTokens.space4),
                        Text('$battery%', style: theme.textTheme.bodySmall),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConnectionDot extends StatelessWidget {
  const _ConnectionDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// 2D Tactical Pitch View: Places 22 squad players in real football formations.
class _TacticalPitchView extends StatelessWidget {
  const _TacticalPitchView({
    required this.players,
    required this.onPlayerTap,
  });

  final List<LivePlayerMetrics> players;
  final ValueChanged<LivePlayerMetrics> onPlayerTap;

  // Normalized (x, y) coordinates for a standard 4-3-3 squad formation
  static const List<Offset> _formationPositions = [
    Offset(0.50, 0.90), // GK
    Offset(0.18, 0.74), // LB
    Offset(0.38, 0.78), // CB
    Offset(0.62, 0.78), // CB
    Offset(0.82, 0.74), // RB
    Offset(0.50, 0.60), // CDM
    Offset(0.32, 0.50), // LCM
    Offset(0.68, 0.50), // RCM
    Offset(0.20, 0.30), // LW
    Offset(0.50, 0.24), // ST
    Offset(0.80, 0.30), // RW
    // Second squad / Opponent positions
    Offset(0.50, 0.08), // GK
    Offset(0.18, 0.20), // RB
    Offset(0.38, 0.16), // CB
    Offset(0.62, 0.16), // CB
    Offset(0.82, 0.20), // LB
    Offset(0.50, 0.34), // CDM
    Offset(0.32, 0.42), // RCM
    Offset(0.68, 0.42), // LCM
    Offset(0.20, 0.62), // RW
    Offset(0.50, 0.68), // ST
    Offset(0.80, 0.62), // LW
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(SpacingTokens.space16),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 800, maxHeight: 900),
              width: constraints.maxWidth,
              height: constraints.maxWidth * 1.35,
              decoration: BoxDecoration(
                color: const Color(0xFF0F1E17),
                borderRadius: RadiusTokens.largeRadius,
                border: Border.all(color: Colors.white24, width: 2),
              ),
              child: CustomPaint(
                painter: _PitchPainter(),
                child: Stack(
                  children: [
                    for (int i = 0; i < players.length; i++)
                      _buildPitchNode(
                        context,
                        players[i],
                        _formationPositions[i % _formationPositions.length],
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPitchNode(BuildContext context, LivePlayerMetrics player, Offset normalizedPos) {
    final riskColor = _riskColor(context, player.currentRiskLevel);
    final isCritical = !player.isStaleAt(DateTime.now()) && player.currentRiskLevel == LiveRiskLevel.critical;
    final value = player.isStaleAt(DateTime.now())
        ? '—'
        : player.peakAccelerationG?.toStringAsFixed(1) ??
          player.currentLoad?.toStringAsFixed(0) ?? '—';

    return Align(
      alignment: FractionalOffset(normalizedPos.dx, normalizedPos.dy),
      child: GestureDetector(
        onTap: () => onPlayerTap(player),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: riskColor, width: isCritical ? 3 : 2),
                boxShadow: [
                  BoxShadow(
                    color: riskColor.withValues(alpha: 0.4),
                    blurRadius: isCritical ? 12 : 6,
                    spreadRadius: isCritical ? 2 : 1,
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFF1E2922),
                child: Text(
                  player.displayName.isEmpty ? 'P' : player.displayName.substring(0, 1).toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${player.displayName.split(' ').first} ($value)',
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for tactical pitch markings
class _PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Halfway line
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), paint);

    // Center circle
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width * 0.16, paint);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 3, paint..style = PaintingStyle.fill);

    // Penalty areas (top and bottom)
    final penaltyW = size.width * 0.55;
    final penaltyH = size.height * 0.16;
    paint.style = PaintingStyle.stroke;

    // Bottom penalty area
    canvas.drawRect(
      Rect.fromCenter(center: Offset(size.width / 2, size.height - penaltyH / 2), width: penaltyW, height: penaltyH),
      paint,
    );

    // Top penalty area
    canvas.drawRect(
      Rect.fromCenter(center: Offset(size.width / 2, penaltyH / 2), width: penaltyW, height: penaltyH),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Player Spotlight Modal: Detailed biometric telemetry HUD for the coach.
void _showPlayerSpotlight(BuildContext context, LivePlayerMetrics player) {
  final theme = Theme.of(context);
  final riskColor = _riskColor(context, player.currentRiskLevel);
  final snapshot = DateTime.now();
  final stale = player.isStaleAt(snapshot);
  final peak = player.peakAccelerationG;

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: theme.colorScheme.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(SpacingTokens.space24)),
    ),
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.all(SpacingTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.12),
                  child: Icon(Symbols.person, size: 28, color: theme.colorScheme.onSurface),
                ),
                const SizedBox(width: SpacingTokens.space16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(player.displayName, style: theme.textTheme.titleLarge),
                      const SizedBox(height: SpacingTokens.space4),
                      Row(
                        children: [
                          VikzarStatusChip(label: stale ? 'Stale' : _riskLabel(player.currentRiskLevel), color: riskColor),
                          const SizedBox(width: SpacingTokens.space8),
                          Text(
                            player.connectionStatus.name.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: _connectionColor(context, player.connectionStatus),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: SpacingTokens.space24),
            Text('Live Session Telemetry', style: theme.textTheme.titleMedium),
            const SizedBox(height: SpacingTokens.space12),
            Row(
              children: [
                Expanded(
                  child: _metricTile(
                    context,
                    label: peak == null ? 'Current Load' : 'Peak acceleration',
                    value: stale ? '—' : peak?.toStringAsFixed(1) ?? player.currentLoad?.toStringAsFixed(0) ?? '—',
                    unit: peak == null ? 'AU' : 'g',
                    color: theme.colorScheme.secondary,
                  ),
                ),
                if (peak == null && player.currentRiskScore != null)
                  Expanded(
                    child: _metricTile(
                      context,
                      label: 'Risk score',
                      value: stale ? '—' : (player.currentRiskScore! * 10).toStringAsFixed(1),
                      unit: '/10',
                      color: riskColor,
                    ),
                  ),
                if (!player.playerId.startsWith('sim-player-'))
                  RazReadAloudButton(
                    text: liveSquadReadout([player], snapshot),
                    textAtTap: () => liveSquadReadout([player], DateTime.now()),
                    tooltip: 'RAZ read player telemetry',
                    onDeviceOnly: true,
                  ),
              ],
            ),
            const SizedBox(height: SpacingTokens.space16),
            if (!player.playerId.startsWith('sim-player-'))
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('Ask RAZ about ${player.displayName.split(' ').first}'),
                ),
              ),
          ],
        ),
      );
    },
  );
}

Widget _metricTile(
  BuildContext context, {
  required String label,
  required String value,
  required String unit,
  required Color color,
}) {
  final theme = Theme.of(context);
  return Container(
    padding: const EdgeInsets.all(SpacingTokens.space12),
    decoration: BoxDecoration(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      borderRadius: RadiusTokens.smallRadius,
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: SpacingTokens.space4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(width: 3),
            Text(unit, style: theme.textTheme.labelSmall),
          ],
        ),
      ],
    ),
  );
}
