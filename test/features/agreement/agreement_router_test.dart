import '../../support/fake_quotation_repository.dart';
import '../../support/fake_tender_repository.dart';
import '../../support/fake_agreement_repository.dart';
import '../../support/fake_ai_preaward_service.dart';
import '../../support/fake_project_draft_repository.dart';
import 'package:buildzync_mobile_flutter/app/routes/app_router.dart';
import 'package:buildzync_mobile_flutter/features/agreement/presentation/providers/agreement_providers.dart';
import 'package:buildzync_mobile_flutter/features/agreement/presentation/screens/agreement_review_screen.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/user_session.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/quotations/presentation/providers/quotation_providers.dart';
import 'package:buildzync_mobile_flutter/features/tenders/presentation/providers/tender_providers.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Agreement Navigation & Router Tests (M3-05)', () {
    testWidgets('Router navigates cleanly to AgreementReviewScreen via select route',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          tenderRepositoryProvider.overrideWith((_) => FakeTenderRepository(seedInitialData: true)),
          projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
          quotationRepositoryProvider.overrideWith((_) => FakeQuotationRepository(seedInitialData: true)),
          agreementRepositoryProvider.overrideWith((_) => FakeAgreementRepository(seedInitialData: true)),
          authNotifierProvider.overrideWith(
            () => _MockAuthenticatedNotifier(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final router = container.read(routerProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );

      // Deep link into quote selection agreement review
      router.go('/project/draft_colombo_villa_01/agreement/select/quote_cm_01');
      await tester.pumpAndSettle();

      expect(find.byType(AgreementReviewScreen), findsOneWidget);
      expect(find.text('Selection & Agreement'), findsOneWidget);
      expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
    });

    testWidgets('Router navigates cleanly to AgreementReviewScreen via direct route',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          tenderRepositoryProvider.overrideWith((_) => FakeTenderRepository(seedInitialData: true)),
          projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
          quotationRepositoryProvider.overrideWith((_) => FakeQuotationRepository(seedInitialData: true)),
          agreementRepositoryProvider.overrideWith((_) => FakeAgreementRepository(seedInitialData: true)),
          authNotifierProvider.overrideWith(
            () => _MockAuthenticatedNotifier(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final router = container.read(routerProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );

      // Deep link into direct path agreement review
      router.go('/project/draft_colombo_villa_01/agreement/direct');
      await tester.pumpAndSettle();

      expect(find.byType(AgreementReviewScreen), findsOneWidget);
      expect(find.text('Direct Contractor Agreement'), findsOneWidget);
    });

    testWidgets('Router navigates cleanly to AgreementReviewScreen via agreementId route',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          tenderRepositoryProvider.overrideWith((_) => FakeTenderRepository(seedInitialData: true)),
          projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
          quotationRepositoryProvider.overrideWith((_) => FakeQuotationRepository(seedInitialData: true)),
          agreementRepositoryProvider.overrideWith((_) => FakeAgreementRepository(seedInitialData: true)),
          authNotifierProvider.overrideWith(
            () => _MockAuthenticatedNotifier(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final router = container.read(routerProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );

      // Deep link into agreement review by ID
      router.go('/agreements/agr_colombo_villa_01');
      await tester.pumpAndSettle();

      expect(find.byType(AgreementReviewScreen), findsOneWidget);
      expect(find.text('Selection & Agreement'), findsOneWidget);
    });
  });
}

class _MockAuthenticatedNotifier extends AuthNotifier {
  @override
  AuthState build() {
    return AuthAuthenticated(
      UserSession(
        userId: 'owner_user_01',
        email: 'charan@buildzync.com',
        fullName: 'Charan Perera',
        accessToken: 'mock_token',
        expiresAt: DateTime.now().add(const Duration(days: 7)),
      ),
    );
  }
}
