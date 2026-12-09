import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/screens/project_messages_screen.dart';

void main() {
  late MockWorkspaceRepository repository;

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  Widget buildMessagesTestWidget({String projectId = 'colombo-villa-active'}) {
    return ProviderScope(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        home: ProjectMessagesScreen(projectId: projectId),
      ),
    );
  }

  group('OWN-SCR-030: ProjectMessagesScreen Widget Tests', () {
    testWidgets('renders contractor PM header and chronological chat bubbles without AI translation/voice controls', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildMessagesTestWidget());
      await tester.pumpAndSettle();

      // Screen title and PM header
      expect(find.text('Project Messages'), findsOneWidget);
      expect(find.text('Eng. Nuwan Bandara'), findsOneWidget);
      expect(find.text('Authorized PM'), findsOneWidget);

      // AI language filter bar, formalize, and voice tools are removed
      expect(find.text('Read in:'), findsNothing);
      expect(find.text('EN (English)'), findsNothing);
      expect(find.text('Speak message'), findsNothing);
      expect(find.text('Translate & Formalize EN'), findsNothing);

      // Chat bubbles
      expect(find.text('Good morning Mr. Perera. Site excavation completed yesterday. Foundation casting begins on Thursday.'), findsOneWidget);
      expect(find.text('Thank you Nuwan. Please ensure soil compaction test reports are uploaded to the documents tab before pouring.'), findsOneWidget);
    });

    testWidgets('typing a draft keeps the message editable', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildMessagesTestWidget());
      await tester.pumpAndSettle();

      // Enter quick draft notes
      await tester.enterText(
        find.widgetWithText(TextField, 'Type a message to contractor...'),
        'Please verify tile grout waterproof additive',
      );
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.widgetWithText(TextField, 'Type a message to contractor...'));
      expect(field.controller?.text, 'Please verify tile grout waterproof additive');
    });

    testWidgets('sending message appends new bubble and clears composer', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildMessagesTestWidget());
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Type a message to contractor...'),
        'New site observation from Charan Perera.',
      );
      await tester.pumpAndSettle();

      // Tap Send icon
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();

      // New bubble appears
      expect(find.text('New site observation from Charan Perera.'), findsOneWidget);

      // Composer cleared
      final field = tester.widget<TextField>(find.widgetWithText(TextField, 'Type a message to contractor...'));
      expect(field.controller?.text.isEmpty, isTrue);
    });

    testWidgets('unconfirmed project displays confirmation lock banner and disables composer', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildMessagesTestWidget(projectId: 'unconfirmed-project'));
      await tester.pumpAndSettle();

      // Confirmation lock banner is visible
      expect(find.textContaining('Messaging Locked: Formal project chat unlocks'), findsOneWidget);
      expect(find.text('Messaging locked until agreement confirmed'), findsOneWidget);

      // Composer is disabled
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.enabled, isFalse);
    });
  });
}
