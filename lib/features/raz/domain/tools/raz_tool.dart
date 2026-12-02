import '../../../../shared/models/app_user.dart';
import '../artifacts/raz_artifact.dart';
import '../context/raz_context_snapshot.dart';
import '../repositories/raz_repository.dart';

enum RazToolStatus {
  success,
  failure,
  requiresConfirmation,
  unauthorized,
  notAvailable,
}

class RazToolResult {
  const RazToolResult({
    required this.status,
    required this.userSummary,
    this.data = const {},
    this.artifact,
    this.errorMessage,
  });

  final RazToolStatus status;
  final String userSummary;
  final Map<String, dynamic> data;
  final RazArtifact? artifact;
  final String? errorMessage;

  bool get isSuccess => status == RazToolStatus.success;

  factory RazToolResult.notAvailable(String capabilityName) {
    return RazToolResult(
      status: RazToolStatus.notAvailable,
      userSummary: "$capabilityName is architecturally defined but not yet connected to live hardware/backend.",
      data: {'capability': capabilityName, 'status': 'NOT_AVAILABLE'},
    );
  }

  factory RazToolResult.unauthorized(String reason) {
    return RazToolResult(
      status: RazToolStatus.unauthorized,
      userSummary: "You do not have permission to perform this action: $reason",
      data: {'status': 'UNAUTHORIZED'},
      errorMessage: reason,
    );
  }
}

class RazToolContext {
  const RazToolContext({
    this.user,
    required this.audience,
    required this.contextSnapshot,
  });

  final AppUser? user;
  final RazAudience audience;
  final RazContextSnapshot contextSnapshot;
}

abstract class RazTool {
  String get name;
  String get description;
  RazAudience? get requiredAudience => null;
  bool get requiresConfirmation => false;
  Map<String, dynamic> get schema => const {};

  Future<RazToolResult> execute(RazToolContext context, Map<String, dynamic> params);
}
