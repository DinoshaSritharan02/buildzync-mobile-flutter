import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/app/app.dart';
import 'package:buildzync_mobile_flutter/app/routes/app_router.dart';
import 'package:buildzync_mobile_flutter/app/routes/route_paths.dart';

void main() {
  group('GoRouter & Navigation Tests (Dev5 & Dev6 Integration Seam)', () {
    testWidgets('navigates from WelcomeScreen to AuthScreen', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: BuildZyncApp(),
        ),
      );

      expect(find.text('BUILDZYNC'), findsOneWidget);

      // Tap 'Get Started (Sign In / Register)' button
      final getStartedBtn = find.text('Get Started (Sign In / Register)');
      expect(getStartedBtn, findsOneWidget);
      await tester.tap(getStartedBtn);
      await tester.pumpAndSettle();

      // Verify AuthScreen is pushed
      expect(find.text('Sign In / Register'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Sign In with Email'), findsOneWidget);
    });

    testWidgets('navigates directly to Dev6 Workspace with tab bar', (tester) async {
      final container = ProviderContainer();
      final router = container.read(routerProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );

      // Navigate to Dev6 workspace route directly
      router.go(RoutePaths.workspace.replaceFirst(':projectId', 'proj-colombo-residence-01'));
      await tester.pumpAndSettle();

      // Verify Dev6 Project Workspace Shell loaded
      expect(find.text('Modern 3-Story Luxury Residence'), findsOneWidget);
      expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Progress'), findsOneWidget);
      expect(find.text('Documents'), findsOneWidget);
      expect(find.text('Finance'), findsOneWidget);
      expect(find.text('Actions'), findsOneWidget);
    });
  });
}
