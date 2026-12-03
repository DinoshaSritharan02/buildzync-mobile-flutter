import '../../support/fake_ai_matchmaker_service.dart';
import '../../support/fake_contractor_repository.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/user_session.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/features/contractors/presentation/providers/contractor_providers.dart';
import 'package:buildzync_mobile_flutter/features/contractors/presentation/screens/contractor_profile_screen.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Widget _buildProfileWidget({
  required String contractorId,
  bool isAuthenticated = true,
}) {
  final router = GoRouter(
    initialLocation: '/contractors/$contractorId',
    routes: [
      GoRoute(
        path: '/contractors/:contractorId',
        builder: (context, state) => ContractorProfileScreen(
          contractorId: state.pathParameters['contractorId'] ?? contractorId,
        ),
      ),
      GoRoute(
        path: '/contractors/:contractorId/direct-intake',
        builder: (context, state) =>
            const Scaffold(body: Text('Direct Intake Screen')),
      ),
      GoRoute(
        path: '/contractor/:contractorId',
        builder: (context, state) => ContractorProfileScreen(
          contractorId: state.pathParameters['contractorId'] ?? contractorId,
        ),
      ),
      GoRoute(
        path: '/contractor/:contractorId/direct-intake',
        builder: (context, state) =>
            const Scaffold(body: Text('Direct Intake Screen')),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const Scaffold(body: Text('Auth Screen')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      contractorRepositoryProvider.overrideWith((_) => FakeContractorRepository()),
        aiMatchmakerServiceProvider.overrideWith((_) => FakeAiMatchmakerService()),
      authNotifierProvider.overrideWith(
        () => _TestAuthNotifier(isAuthenticated),
      ),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
    ),
  );
}

class _TestAuthNotifier extends AuthNotifier {
  final bool _auth;
  _TestAuthNotifier(this._auth);

  @override
  AuthState build() {
    if (_auth) {
      return AuthAuthenticated(
        UserSession(
          userId: 'test_owner_01',
          email: 'owner@example.com',
          fullName: 'Test Owner',
          accessToken: 'mock_token',
          expiresAt: DateTime.now().add(const Duration(days: 7)),
        ),
      );
    }
    return const AuthUnauthenticated();
  }
}

void main() {
  group('ContractorProfileScreen Widget Tests (OWN-SCR-007 / M2-07)', () {
    testWidgets('Renders contractor credentials, stats, portfolio and reviews',
        (tester) async {
      tester.view.physicalSize = const Size(393, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildProfileWidget(contractorId: 'contractor_primebuild_01'),
      );
      await tester.pumpAndSettle();

      // Verify Header & KPIs
      expect(find.text('PrimeBuild Construction Ltd'), findsAtLeastNWidgets(1));
      expect(find.text('CIDA C1'), findsOneWidget);
      expect(find.text('14+ Yrs'), findsOneWidget);
      expect(find.text('48'), findsOneWidget);
      expect(find.text('4.9 ★'), findsOneWidget);

      // Verify Specialties
      expect(find.text('Residential'), findsOneWidget);
      expect(find.text('Eco Villas'), findsOneWidget);
      expect(find.text('Commercial'), findsOneWidget);

      // Verify Portfolio Projects (default tab)
      expect(find.textContaining('Portfolio ('), findsOneWidget);
      expect(find.text('Modern Two-Storey Residence'), findsOneWidget);
      expect(find.text('Minimalist Contemporary Bungalow'), findsWidgets);

      // Switch to Reviews tab and verify Client Reviews
      await tester.tap(find.textContaining('Reviews ('));
      await tester.pumpAndSettle();
      expect(find.text('Dr. Rohan Samarasinghe'), findsOneWidget);
      expect(find.text('Kumari Wickramasinghe'), findsOneWidget);

      // Verify Direct Engagement CTA
      expect(find.text('Request Direct Quotation'), findsOneWidget);
    });

    testWidgets('Tapping portfolio card opens full-screen PhotoViewerModal',
        (tester) async {
      tester.view.physicalSize = const Size(393, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildProfileWidget(contractorId: 'contractor_primebuild_01'),
      );
      await tester.pumpAndSettle();

      // Tap on first portfolio project card
      await tester.tap(find.text('Modern Two-Storey Residence'));
      await tester.pumpAndSettle();

      // PhotoViewerModal dialog should be displayed with zoom instructions
      expect(find.textContaining('Pinch or double tap to zoom in'), findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget);

      // Tap close button pops dialog
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.textContaining('Pinch or double tap to zoom in'), findsNothing);
    });

    testWidgets('Sticky CTA displays and responds to tap', (tester) async {
      tester.view.physicalSize = const Size(393, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildProfileWidget(
          contractorId: 'contractor_primebuild_01',
          isAuthenticated: true,
        ),
      );
      await tester.pumpAndSettle();

      final ctaButton = find.text('Request Direct Quotation');
      await tester.ensureVisible(ctaButton);
      await tester.pumpAndSettle();
      expect(ctaButton, findsOneWidget);

      await tester.tap(ctaButton);
      await tester.pumpAndSettle();

      // Navigated to Direct Intake Screen
      expect(find.text('Direct Intake Screen'), findsOneWidget);
    });
  });
}
