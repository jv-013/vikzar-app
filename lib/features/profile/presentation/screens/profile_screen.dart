import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../design_system/components/vikzar_list_row.dart';
import '../../../../design_system/components/vikzar_section_header.dart';
import '../../../../design_system/components/vikzar_status_chip.dart';
import '../../../../design_system/tokens/spacing.dart';
import '../../../../routing/app_router.dart';
import '../../../../shared/models/coach_profile.dart';
import '../../../../shared/models/player_profile.dart';
import '../../../../shared/models/workspace_type.dart';
import '../../../../shared/providers/current_app_user_provider.dart';
import '../../../../shared/widgets/fade_scale_in.dart';
import '../../../team/presentation/controllers/team_roster_controller.dart';
import '../../../team/presentation/widgets/invite_players_dialog.dart';
import '../widgets/edit_profile_sheet.dart';
import '../widgets/workspace_switch_sheet.dart';

final appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version} (${info.buildNumber})';
});

/// Profile — DESIGN_SPECIFICATION.md §19.2/§19.3. **Player branch rebuilt
/// at Phase 9** to the product's exact Player Card structure: Personal,
/// Football, Physical, Training Status, and (conditionally) injury detail,
/// each its own labeled section rather than one flat "About You" list —
/// Height/Weight/Level are shown here for the first time (collected at
/// onboarding, never surfaced before this phase). The Coach branch is
/// unchanged this phase. One screen adapting by [workspace] rather than a
/// `PlayerProfileScreen`/`CoachProfileScreen` pair.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.workspace});

  final WorkspaceType workspace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isPlayer = workspace == WorkspaceType.player;
    final user = ref.watch(currentAppUserProvider);
    final name = user?.displayName ?? '';
    final versionAsync = ref.watch(appVersionProvider);
    final playerProfile = user?.playerProfile ?? const PlayerProfile();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Symbols.settings),
            tooltip: 'Settings',
            onPressed: () => context.push(AppRoute.settingsPath(workspace)),
          ),
        ],
      ),
      body: SafeArea(
        child: FadeScaleIn(
          child: ListView(
            children: [
              const SizedBox(height: SpacingTokens.space16),
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.12),
                      child: Icon(Symbols.person, size: 40, color: theme.colorScheme.onSurface),
                    ),
                    const SizedBox(height: SpacingTokens.space12),
                    Text(
                      name.trim().isEmpty ? '${workspace.label} account' : name.trim(),
                      style: theme.textTheme.titleLarge,
                    ),
                    if (isPlayer && playerProfile.position != null) ...[
                      const SizedBox(height: SpacingTokens.space4),
                      Text(
                        playerProfile.position!.label,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: SpacingTokens.space16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.space16),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => EditProfileSheet.show(context, workspace: workspace),
                    child: const Text('Edit Profile'),
                  ),
                ),
              ),
              if (isPlayer)
                ..._playerSections(context, playerProfile)
              else ...[
                const VikzarSectionHeader('About You'),
                ..._coachAboutRows(ref),
                const _CoachTeamSection(),
              ],
              // Phase 13 §4/§5 — a "Switch Workspace" row surfaced
              // directly on the Profile screen itself (previously only
              // reachable via the top-bar ProfileBadge sheet), shown
              // only for a dual-workspace account — a single-workspace
              // account has nothing to switch to.
              if ((user?.workspaces.held.length ?? 0) > 1) ...[
                const VikzarSectionHeader('Workspace'),
                VikzarListRow(
                  leading: Icon(Symbols.swap_horiz, color: theme.colorScheme.secondary),
                  title: 'Switch Workspace',
                  subtitle: 'Currently: ${workspace.label}',
                  onTap: () => WorkspaceSwitchSheet.show(context),
                ),
              ],
              const VikzarSectionHeader('Connected Pod'),
              VikzarListRow(
                leading: Icon(Symbols.sensors_off, color: theme.colorScheme.secondary),
                title: 'No Pod connected',
                subtitle: 'Assigned by your coach once training begins',
              ),
              const VikzarSectionHeader('About'),
              VikzarListRow(
                leading: Icon(Symbols.info, color: theme.colorScheme.onSurface),
                title: 'App Version',
                subtitle: versionAsync.when(
                  data: (value) => value,
                  loading: () => '—',
                  error: (_, _) => 'Unavailable',
                ),
                // Hidden developer entry point (Phase 20.5 Part 4) — a
                // long-press here is the only way to reach Developer
                // Diagnostics; debug builds only, so this is a no-op
                // (and the target screen doesn't exist) in release.
                onLongPress: kDebugMode
                    ? () => context.push(AppRoute.diagnosticsPath(workspace))
                    : null,
              ),
              const SizedBox(height: SpacingTokens.space32),
            ],
          ),
        ),
      ),
    );
  }
}

List<Widget> _playerSections(BuildContext context, PlayerProfile profile) {
  final showInjuryDetail =
      profile.trainingStatus != null && profile.trainingStatus != TrainingStatus.fullyAvailable;

  return [
    const VikzarSectionHeader('Status'),
    VikzarListRow(
      title: 'Training Status',
      trailing: profile.trainingStatus == null
          ? const Text('Not set')
          : VikzarStatusChip(label: profile.trainingStatus!.label),
    ),
    if (showInjuryDetail) ...[
      VikzarListRow(
        title: 'Injury / Condition',
        subtitle: profile.injuryTypes.isEmpty
            ? 'Not set'
            : profile.injuryTypes.map((t) => t.label).join(', '),
      ),
      VikzarListRow(
        title: 'Expected recovery',
        subtitle: profile.recoveryTimeframe?.label ?? 'Not set',
      ),
    ],
    const VikzarSectionHeader('Player Profile'),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.space16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth > 340 ? 3 : 2;
          return GridView.count(
            crossAxisCount: crossAxisCount,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: SpacingTokens.space8,
            crossAxisSpacing: SpacingTokens.space8,
            childAspectRatio: 0.95,
            padding: EdgeInsets.zero,
            children: [
              _StatCard(label: 'Position', value: profile.position?.label ?? '--', icon: Symbols.sports_soccer),
              _StatCard(label: 'Level', value: profile.level?.label ?? '--', icon: Symbols.equalizer),
              _StatCard(label: 'Foot', value: profile.preferredFoot?.label ?? '--', icon: Symbols.directions_run),
              _StatCard(label: 'Age', value: profile.age?.toString() ?? '--', icon: Symbols.cake),
              _StatCard(label: 'Height', value: profile.heightCm != null ? '${profile.heightCm!.toStringAsFixed(0)} cm' : '--', icon: Symbols.height),
              _StatCard(label: 'Weight', value: profile.weightKg != null ? '${profile.weightKg!.toStringAsFixed(0)} kg' : '--', icon: Symbols.monitor_weight),
            ],
          );
        },
      ),
    ),
    const SizedBox(height: SpacingTokens.space16),
  ];
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(SpacingTokens.space12),
        border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: SpacingTokens.space8,
        vertical: SpacingTokens.space8,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(height: SpacingTokens.space4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
                height: 1.1,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 10,
              letterSpacing: 0.5,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

List<Widget> _coachAboutRows(WidgetRef ref) {
  final profile = ref.watch(currentAppUserProvider)?.coachProfile ?? const CoachProfile();
  return [
    VikzarListRow(title: 'Age', subtitle: profile.age?.toString() ?? 'Not set'),
    VikzarListRow(
      title: 'Role',
      subtitle: (profile.title ?? '').isEmpty ? 'Not set' : profile.title!,
    ),
    VikzarListRow(
      title: 'Club',
      subtitle: (profile.club ?? '').isEmpty ? 'Not set' : profile.club!,
    ),
    VikzarListRow(
      title: 'Coaching License',
      subtitle: (profile.license ?? '').isEmpty ? 'Not set' : profile.license!,
    ),
    VikzarListRow(
      title: 'Academy',
      subtitle: (profile.academy ?? '').isEmpty ? 'Not set' : profile.academy!,
    ),
  ];
}

/// Team management section — Phase 15's "Coach profile becomes real":
/// Players Managed is a genuine roster count; Pods Assigned is an
/// honest placeholder (`lib/features/devices/` has no repository yet,
/// so there is nothing real to count); Invite Players/Manage Team are
/// real actions, not "coming soon" snackbars.
class _CoachTeamSection extends ConsumerWidget {
  const _CoachTeamSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final teamId = ref.watch(coachTeamIdProvider);
    final rosterAsync = teamId == null
        ? null
        : ref.watch(teamRosterEntriesProvider(teamId));
    final playersManaged = rosterAsync?.value?.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const VikzarSectionHeader('Team'),
        VikzarListRow(
          title: 'Players Managed',
          subtitle: teamId == null ? 'No team yet' : (playersManaged?.toString() ?? '—'),
        ),
        const VikzarListRow(title: 'Pods Assigned', subtitle: '0 — no hardware paired yet'),
        VikzarListRow(
          leading: Icon(Symbols.person_add, color: theme.colorScheme.secondary),
          title: 'Invite Players',
          subtitle: teamId == null ? 'Create a team first' : 'Share an invite code',
          onTap: teamId == null ? null : () => showInvitePlayersDialog(context, teamId),
        ),
        VikzarListRow(
          leading: Icon(Symbols.admin_panel_settings, color: theme.colorScheme.secondary),
          title: 'Invite Coaches',
          subtitle: teamId == null ? 'Create a team first' : 'Share a coach invite code',
          onTap: teamId == null ? null : () => showInviteCoachesDialog(context, teamId),
        ),
        VikzarListRow(
          leading: Icon(Symbols.group, color: theme.colorScheme.secondary),
          title: 'Manage Team',
          onTap: () => context.push(AppRoute.coachTeamPath),
        ),
      ],
    );
  }
}

