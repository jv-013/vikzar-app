import '../context/raz_context_snapshot.dart';
import '../models/raz_intent.dart';
import '../repositories/raz_repository.dart';

abstract class RazIntentRouter {
  Future<RazIntent> routeIntent(
    String text, {
    required RazAudience audience,
    required RazContextSnapshot context,
  });
}
