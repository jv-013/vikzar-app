import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/workspace_type.dart';
import '../../../../shared/providers/current_app_user_provider.dart';
import '../repositories/raz_repository.dart';
import 'raz_context_snapshot.dart';

/// Context Engine interface for RAZ OS.
/// Assembles strictly-scoped, role-aware context snapshots for prompt routing
/// and tool execution without dumping the full database.
abstract class RazContextEngine {
  Future<RazContextSnapshot> assembleContext({
    required RazAudience audience,
    String currentRoute = '',
  });
}

class RazContextEngineImpl implements RazContextEngine {
  RazContextEngineImpl({required this.ref});

  final Ref ref;

  @override
  Future<RazContextSnapshot> assembleContext({
    required RazAudience audience,
    String currentRoute = '',
  }) async {
    final user = ref.read(currentAppUserProvider);
    final role = audience == RazAudience.player ? WorkspaceType.player : WorkspaceType.coach;

    final system = SystemContext(
      role: role,
      currentRoute: currentRoute,
      timestamp: DateTime.now(),
    );

    final playerContext = audience == RazAudience.player ? PlayerContext.fromUser(user) : null;

    final coachContext = audience == RazAudience.coach
        ? CoachContext(
            coachName: user?.displayName,
          )
        : null;

    return RazContextSnapshot(
      system: system,
      player: playerContext,
      coach: coachContext,
    );
  }
}

final razContextEngineProvider = Provider<RazContextEngine>((ref) {
  return RazContextEngineImpl(ref: ref);
});
