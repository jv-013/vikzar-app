import 'live_player_metrics.dart';

bool isLiveSquadQuestion(String text) =>
    RegExp(r'\blive (squad|team|scores?|telemetry|pod data)\b', caseSensitive: false)
        .hasMatch(text);

String liveSquadReadout(Iterable<LivePlayerMetrics> players, DateTime now) {
  final rows = players.toList()
    ..sort((a, b) => a.displayName.compareTo(b.displayName));
  if (rows.isEmpty) return 'There are no players reporting live Pod data.';

  return rows.map((player) {
    final name = player.displayName.isEmpty ? 'A player' : player.displayName;
    final peak = player.peakAccelerationG;
    if (player.isStaleAt(now) || player.connectionStatus == LiveConnectionStatus.disconnected) {
      return '$name has no recent Pod data.';
    }
    if (peak != null) {
      return "$name’s latest peak acceleration is ${peak.toStringAsFixed(1)} G.";
    }
    final load = player.currentLoad;
    return load == null
        ? '$name has no live metric available.'
        : "$name’s latest recorded load is ${load.toStringAsFixed(0)}.";
  }).join(' ');
}
