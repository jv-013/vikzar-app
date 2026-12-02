import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../design_system/tokens/spacing.dart';
import '../../../../shared/models/workspace_type.dart';
import '../../../../shared/widgets/fade_scale_in.dart';
import '../../../../shared/widgets/notification_timeline_card.dart';
import '../../../../shared/widgets/section_empty_state.dart';
import '../../../notifications/presentation/controllers/notifications_controller.dart';
import '../widgets/captured_sessions_panel.dart';

/// Recorded training sessions and recent notifications for the player.
class PlayerActivityScreen extends ConsumerWidget {
  const PlayerActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notificationsAsync = ref.watch(notificationsControllerProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Activity')),
      body: SafeArea(
        child: FadeScaleIn(
          child: ListView(
            padding: const EdgeInsets.all(SpacingTokens.space16),
            children: [
              const CapturedSessionsPanel(workspace: WorkspaceType.player, showEmpty: false),
              notificationsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => const SectionEmptyState(
                  icon: Symbols.error,
                  headline: "Couldn't load your activity.",
                  body: 'Please try again.',
                ),
                data: (notifications) {
                  if (notifications.isEmpty) {
                    return const SectionEmptyState(
                      icon: Symbols.timeline,
                      headline: 'No activity yet.',
                      body: 'Training, sessions, and coach updates will appear here once '
                            'your training data starts flowing.',
                    );
                  }
                  return Column(
                    children: [
                      for (final notification in notifications)
                        Padding(
                          padding: const EdgeInsets.only(bottom: SpacingTokens.space12),
                          child: NotificationTimelineCard(notification: notification),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
