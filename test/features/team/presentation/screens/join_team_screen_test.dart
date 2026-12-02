import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vikzar/core/errors/failure.dart';
import 'package:vikzar/core/result/result.dart';
import 'package:vikzar/design_system/theme/app_theme.dart';
import 'package:vikzar/features/team/data/repositories/team_repository_impl.dart';
import 'package:vikzar/features/team/domain/models/team.dart';
import 'package:vikzar/features/team/domain/repositories/team_repository.dart';
import 'package:vikzar/features/team/presentation/screens/join_team_screen.dart';

class _FakeTeamRepository implements TeamRepository {
  _FakeTeamRepository({this.joinResult});

  final Result<String>? joinResult;

  @override
  Future<Result<String>> joinTeamWithInvite({required String inviteCode}) async {
    return joinResult ?? const Result.success('team-123');
  }

  @override
  Future<Result<({String teamId, String inviteCode})>> createTeam({
    required String name,
    String? ageGroup,
  }) async => throw UnimplementedError();

  @override
  Future<Result<Team?>> getTeam(String teamId) async => throw UnimplementedError();

  @override
  Future<Result<void>> joinTeamAsCoach({required String teamId}) async => throw UnimplementedError();

  @override
  Future<Result<String>> createTeamInvite({required String teamId, bool regenerate = false, String role = 'player'}) async =>
      throw UnimplementedError();

  @override
  Stream<Result<List<TeamMember>>> watchRoster(String teamId) => const Stream.empty();
}

void main() {
  group('JoinTeamScreen', () {
    testWidgets('renders invite code input and join button', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            teamRepositoryProvider.overrideWithValue(_FakeTeamRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const JoinTeamScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Join a Team'), findsOneWidget);
      expect(find.text('Invite code'), findsOneWidget);
      expect(find.text('Join'), findsOneWidget);
    });

    testWidgets('shows error when invite code redemption fails', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            teamRepositoryProvider.overrideWithValue(
              _FakeTeamRepository(
                joinResult: const Result.failure(
                  CloudFailure(message: 'not-found'),
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const JoinTeamScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final input = find.byType(TextField);
      await tester.enterText(input, 'INVALID');
      await tester.pump();
      await tester.tap(find.text('Join'));
      await tester.pumpAndSettle();

      expect(
        find.text('This invite code is invalid or has expired. Check the code and try again.'),
        findsOneWidget,
      );
    });
  });
}
