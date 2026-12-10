import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/user_session.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/data/repositories/i_project_draft_repository.dart';
import 'package:buildzync_mobile_flutter/features/projects/domain/models/project_draft.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/my_projects_screen.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/active_project_models.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/mock_workspace_repository.dart';

class _StubAuthNotifier extends AuthNotifier {
  final AuthState _initial;
  _StubAuthNotifier(this._initial);

  @override
  AuthState build() => _initial;
}

class _EmptyDraftRepository implements IProjectDraftRepository {
  @override
  Future<void> deleteDraft(String id) async {}

  @override
  Future<ProjectDraft?> getDraftById(String id) async => null;

  @override
  Future<List<ProjectDraft>> getDrafts() async => const [];

  @override
  Future<ProjectDraft> saveDraft(ProjectDraft draft) async => draft;
}

void main() {
  testWidgets('renders Contractor Project Invitation card and accepts invite into workspace', (tester) async {
    final mockRepo = MockWorkspaceRepository();
    mockRepo.seedMockProjectInvite(
      const OwnerProjectInviteModel(
        id: 'pinv-test-1',
        projectId: 'proj-ctr-01',
        projectCode: 'CTR-1001',
        title: 'Kandy Hillside Residence',
        projectType: 'Residential',
        location: 'Peradeniya Road',
        district: 'Kandy',
        contractorName: 'Apex Turnkey Builders',
        contractorGrade: 'C1',
        inviteCode: 'BZ-K9P2M4',
        approvedContractMinorUnits: 1200000000,
        retentionPct: 5.0,
        defectLiabilityMonths: 12,
        startDate: '2026-12-10',
        expectedCompletionDate: '2027-08-10',
        milestonesCount: 2,
        status: 'PendingOwnerLink',
      ),
    );

    final session = UserSession(
      userId: 'usr-own-1',
      email: 'owner@test.lk',
      fullName: 'Owner Test',
      preferredLanguage: 'en',
      accessToken: 'tok',
      expiresAt: DateTime.now().add(const Duration(hours: 2)),
    );

    String? navigatedRoute;
    final router = GoRouter(
      initialLocation: '/projects',
      routes: [
        GoRoute(
          path: '/projects',
          builder: (_, _) => const MyProjectsScreen(),
        ),
        GoRoute(
          path: '/workspace/:projectId',
          builder: (_, state) {
            navigatedRoute = state.uri.toString();
            return const Scaffold(body: Text('Workspace Destination'));
          },
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(() => _StubAuthNotifier(AuthAuthenticated(session))),
          workspaceRepositoryProvider.overrideWithValue(mockRepo),
          ownerProjectsProvider.overrideWith((ref) async => const <ActiveProjectModel>[]),
          projectDraftRepositoryProvider.overrideWithValue(_EmptyDraftRepository()),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Contractor Project Invitations (1)'), findsOneWidget);
    expect(find.text('Kandy Hillside Residence'), findsOneWidget);
    expect(find.text('BZ-K9P2M4'), findsOneWidget);

    await tester.tap(find.text('Accept & Connect'));
    await tester.pumpAndSettle();

    expect(navigatedRoute, '/workspace/proj-ctr-01');
  });
}
