import '../artifacts/raz_artifact.dart';
import 'raz_response.dart';

enum RazSender { user, raz }

/// One turn in an on-screen conversation with RAZ OS.
class RazMessage {
  const RazMessage.user(this.text, {this.localOnly = false})
    : sender = RazSender.user,
      response = null,
      artifact = null,
      isStreaming = false;

  const RazMessage.raz(
    this.text, {
    this.response,
    this.artifact,
    this.localOnly = false,
  }) : sender = RazSender.raz,
       isStreaming = false;

  factory RazMessage.fromResponse(RazResponse response) {
    return RazMessage.raz(
      response.text,
      response: response,
    );
  }

  const RazMessage.razStreaming(this.text)
    : sender = RazSender.raz,
      response = null,
      artifact = null,
      isStreaming = true,
      localOnly = false;

  final RazSender sender;
  final String text;
  final RazResponse? response;
  final RazArtifact? artifact;
  final bool isStreaming;
  final bool localOnly;
}
