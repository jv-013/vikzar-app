import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/firebase/firestore_service.dart';
import '../../../../shared/models/workspace_type.dart';
import '../../../../shared/providers/current_uid_provider.dart';
import '../../../team/presentation/controllers/team_roster_controller.dart';

final capturedSessionsProvider = StreamProvider.autoDispose
    .family<List<CapturedSessionSummary>, WorkspaceType>((ref, workspace) {
      final (field, value) = switch (workspace) {
        WorkspaceType.player => ('playerId', ref.watch(currentUidProvider)),
        WorkspaceType.coach => ('teamId', ref.watch(coachTeamIdProvider)),
      };
      if (value == null) return Stream.value(const <CapturedSessionSummary>[]);
      return ref.watch(firestoreProvider)
          .collection('sessions')
          .where(field, isEqualTo: value)
          .orderBy('endedAt', descending: true)
          .limit(20)
          .snapshots()
          .map((snapshot) => snapshot.docs.map(
            (document) => CapturedSessionSummary.fromMap(document.data()),
          ).toList());
    });

class CapturedSessionSummary {
  const CapturedSessionSummary({
    required this.endedAt,
    required this.durationSeconds,
    required this.status,
    this.playerName,
    this.captureQuality,
    this.peakAccelerationG,
  });

  factory CapturedSessionSummary.fromMap(Map<String, dynamic> data) {
    final summary = data['summaryMetrics'];
    return CapturedSessionSummary(
      endedAt: (data['endedAt'] as Timestamp).toDate(),
      durationSeconds: (data['durationSeconds'] as num?)?.toInt() ?? 0,
      status: data['status'] as String? ?? '',
      playerName: data['playerDisplayName'] as String?,
      captureQuality: (data['dataCompleteness'] as num?)?.toDouble(),
      peakAccelerationG: summary is Map
          ? (summary['peakAccelerationG'] as num?)?.toDouble()
          : null,
    );
  }

  final DateTime endedAt;
  final int durationSeconds;
  final String status;
  final String? playerName;
  final double? captureQuality;
  final double? peakAccelerationG;
}

class CapturedSessionsPanel extends ConsumerWidget {
  const CapturedSessionsPanel({super.key, required this.workspace, this.showEmpty = true});

  final WorkspaceType workspace;
  final bool showEmpty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(capturedSessionsProvider(workspace)).when(
      loading: () => showEmpty
          ? const Center(child: CircularProgressIndicator())
          : const SizedBox.shrink(),
      error: (_, _) => TextButton(
        onPressed: () => ref.invalidate(capturedSessionsProvider(workspace)),
        child: const Text('Retry session reports'),
      ),
      data: (sessions) {
        if (sessions.isEmpty) {
          return showEmpty ? const Text('No reports yet.') : const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (workspace == WorkspaceType.player)
              Text('Recorded sessions', style: Theme.of(context).textTheme.titleMedium),
            for (final session in sessions)
              _CapturedSessionTile(session: session, showPlayer: workspace == WorkspaceType.coach),
          ],
        );
      },
    );
  }
}

class _CapturedSessionTile extends StatelessWidget {
  const _CapturedSessionTile({required this.session, required this.showPlayer});

  final CapturedSessionSummary session;
  final bool showPlayer;

  @override
  Widget build(BuildContext context) {
    final date = MaterialLocalizations.of(context).formatMediumDate(session.endedAt.toLocal());
    final quality = session.captureQuality;
    final peak = session.peakAccelerationG;
    final status = switch (session.status) {
      'completed' => 'Completed',
      'completed_with_gaps' => 'Completed with gaps',
      'aborted' => 'Stopped early',
      _ => 'Session ended',
    };

    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(showPlayer ? session.playerName ?? 'Player' : date),
      subtitle: Text(showPlayer ? '$date · $status' : status),
      children: [
        ListTile(title: const Text('Capture duration'), trailing: Text('${session.durationSeconds} s')),
        if (quality != null)
          ListTile(title: const Text('Capture coverage'), trailing: Text('${(quality * 100).round()}%')),
        ListTile(
          title: const Text('Peak Pod acceleration'),
          trailing: Text(peak == null ? 'Unavailable' : '${peak.toStringAsFixed(1)} g'),
        ),
      ],
    );
  }
}
