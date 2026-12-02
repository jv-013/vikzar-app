import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vikzar/design_system/theme/app_theme.dart';
import 'package:vikzar/features/onboarding/presentation/screens/player/connect_pod_screen.dart';

void main() {
  group('ConnectPodScreen', () {
    testWidgets('renders unassigned pod state and allows skipping via continue anyway', (tester) async {
      var didNavigate = false;
      final router = GoRouter(
        initialLocation: '/connect-pod',
        routes: [
          GoRoute(
            path: '/connect-pod',
            builder: (context, state) => const ConnectPodScreen(),
          ),
          GoRoute(
            path: '/onboarding/player/complete',
            builder: (context, state) {
              didNavigate = true;
              return const Scaffold(body: Text('Complete Screen'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: AppTheme.dark(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Connect your first Vikzar Pod.'), findsOneWidget);
      expect(find.text('Not yet assigned'), findsOneWidget);
      expect(find.text('Continue anyway'), findsOneWidget);

      await tester.tap(find.text('Continue anyway'));
      await tester.pumpAndSettle();

      expect(didNavigate, isTrue);
      expect(find.text('Complete Screen'), findsOneWidget);
    });
  });
}
