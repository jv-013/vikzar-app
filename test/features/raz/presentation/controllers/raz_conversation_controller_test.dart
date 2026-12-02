import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vikzar/features/raz/data/services/sarvam_voice_service.dart';
import 'package:vikzar/features/raz/domain/artifacts/raz_artifact.dart';
import 'package:vikzar/features/raz/domain/repositories/raz_repository.dart';
import 'package:vikzar/features/raz/presentation/controllers/raz_conversation_controller.dart';
import 'package:vikzar/shared/providers/current_uid_provider.dart';

class MockSarvamVoiceService extends SarvamVoiceService {
  MockSarvamVoiceService({this.mockArtifact});

  final RazArtifact? mockArtifact;

  @override
  Future<RazArtifact?> generateVisual(String topic) async {
    return mockArtifact;
  }
}

void main() {
  group('RazConversationController & Visual Stacking', () {
    test('records tool turns with artifacts properly', () {
      final container = ProviderContainer(
        overrides: [
          currentUidProvider.overrideWith((ref) => 'test-user'),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(
        razConversationControllerProvider(RazAudience.player).notifier,
      );

      const artifact = RazSummaryArtifact(
        title: 'Weekly Summary',
        bulletPoints: ['High readiness', 'Low fatigue'],
      );

      controller.recordToolTurn(
        userQuestion: 'How am I doing?',
        summary: 'All looking good.',
        artifact: artifact,
      );

      final state = container.read(razConversationControllerProvider(RazAudience.player));
      expect(state.messages.length, 2);
      expect(state.messages.last.artifact, isA<RazSummaryArtifact>());
      expect((state.messages.last.artifact as RazSummaryArtifact).title, 'Weekly Summary');
    });

    test('requestVisualArtifact records generated visual artifact', () async {
      const mockArtifact = RazFlowchartArtifact(
        title: 'Pressing Routine',
        steps: ['Sprint to wing', 'Cut passing lane'],
      );

      final container = ProviderContainer(
        overrides: [
          currentUidProvider.overrideWith((ref) => 'test-user'),
          sarvamVoiceServiceProvider.overrideWithValue(
            MockSarvamVoiceService(mockArtifact: mockArtifact),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(
        razConversationControllerProvider(RazAudience.player).notifier,
      );

      await controller.requestVisualArtifact('Pressing routine');

      final state = container.read(razConversationControllerProvider(RazAudience.player));
      expect(state.messages.length, 2);
      expect(state.messages.last.artifact, isA<RazFlowchartArtifact>());
      expect((state.messages.last.artifact as RazFlowchartArtifact).steps.length, 2);
    });
  });
}
