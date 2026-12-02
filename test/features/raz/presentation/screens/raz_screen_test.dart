import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vikzar/design_system/theme/app_theme.dart';
import 'package:vikzar/features/raz/data/services/sarvam_voice_service.dart';
import 'package:vikzar/features/raz/domain/artifacts/raz_artifact.dart';
import 'package:vikzar/features/raz/domain/repositories/raz_repository.dart';
import 'package:vikzar/features/raz/presentation/controllers/raz_conversation_controller.dart';
import 'package:vikzar/features/raz/presentation/screens/raz_screen.dart';
import 'package:vikzar/features/raz/presentation/widgets/raz_artifact_card.dart';
import 'package:vikzar/services/local_storage/shared_preferences_provider.dart';
import 'package:vikzar/shared/models/workspace_type.dart';
import 'package:vikzar/shared/providers/current_uid_provider.dart';

class _MockSarvamVoiceService extends SarvamVoiceService {
  _MockSarvamVoiceService({this.mockArtifact});

  final RazArtifact? mockArtifact;

  @override
  Future<RazArtifact?> generateVisual(String topic) async {
    return mockArtifact;
  }
}

void main() {
  group('RazScreen', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    testWidgets('renders Player RAZ screen with prompt chips and input field', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            currentUidProvider.overrideWith((ref) => 'test-user'),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const RazScreen(workspace: WorkspaceType.player),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('RAZ'), findsOneWidget);
      expect(find.text('How did I train today?'), findsOneWidget);
      expect(find.text('How is my recovery?'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('renders Coach RAZ screen with coach prompt chips', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            currentUidProvider.overrideWith((ref) => 'test-user'),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const RazScreen(workspace: WorkspaceType.coach),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('RAZ'), findsOneWidget);
      expect(find.text('Who needs attention?'), findsOneWidget);
      expect(find.text('Squad readiness summary'), findsOneWidget);
    });

    testWidgets('renders tactical visual artifact card inside message list', (tester) async {
      const mockArtifact = RazFlowchartArtifact(
        title: 'High-Press Phase 1',
        steps: ['Front three step up', 'Midfield covers passing lane', 'Win ball in final third'],
      );

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          currentUidProvider.overrideWith((ref) => 'test-user'),
          sarvamVoiceServiceProvider.overrideWithValue(
            _MockSarvamVoiceService(mockArtifact: mockArtifact),
          ),
        ],
      );

      final controller = container.read(
        razConversationControllerProvider(RazAudience.coach).notifier,
      );
      controller.recordToolTurn(
        userQuestion: 'Generate 4-3-3 high press drill',
        summary: 'Here is your high-press tactical drill.',
        artifact: mockArtifact,
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const RazScreen(workspace: WorkspaceType.coach),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('High-Press Phase 1'), findsOneWidget);
      expect(find.byType(RazArtifactCard), findsOneWidget);
    });
  });
}
