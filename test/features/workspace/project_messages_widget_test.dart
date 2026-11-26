import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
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
    testWidgets('renders contractor PM header, trilingual filter bar, and chronological chat bubbles', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildMessagesTestWidget());
      await tester.pumpAndSettle();

      // Screen title and PM header
      expect(find.text('Project Messages'), findsOneWidget);
      expect(find.text('Eng. Nuwan Bandara'), findsOneWidget);
      expect(find.text('Authorized PM'), findsOneWidget);

      // Trilingual Language Filter Bar
      expect(find.text('Read in:'), findsOneWidget);
      expect(find.text('Original'), findsOneWidget);
      expect(find.text('EN (English)'), findsOneWidget);
      expect(find.text('தமிழ் (Tamil)'), findsOneWidget);
      expect(find.text('සිංහල (Sinhala)'), findsOneWidget);

      // Chat bubbles
      expect(find.text('Good morning Mr. Perera. Site excavation completed yesterday. Foundation casting begins on Thursday.'), findsOneWidget);
      expect(find.text('Thank you Nuwan. Please ensure soil compaction test reports are uploaded to the documents tab before pouring.'), findsOneWidget);

      // AI compose assistant tools
      expect(find.text('Voice Note (F18)'), findsOneWidget);
      expect(find.text('Translate & Formalize EN'), findsOneWidget);
    });

    testWidgets('switching read language displays trilingual AI preview block underneath original text', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildMessagesTestWidget());
      await tester.pumpAndSettle();

      // Tap EN (English)
      await tester.tap(find.text('EN (English)'));
      await tester.pumpAndSettle();

      // Message msg-04 was originally Tamil. Its EN preview should now be displayed!
      expect(find.text('AI Preview (EN):'), findsWidgets);
      expect(find.text('Hello, has the decision for master bathroom tiles arrived?'), findsOneWidget);
      // Original Tamil message is also preserved!
      expect(find.text('வணக்கம், மாஸ்டர் பாத்ரூம் டைல்ஸ் தெரிவு செய்ய வேண்டிய முடிவு வந்துள்ளதா?'), findsOneWidget);
    });

    testWidgets('typing draft and tapping Translate & Formalize EN inserts polished construction draft', (tester) async {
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

      // Tap Translate & Formalize EN
      await tester.tap(find.text('Translate & Formalize EN'));
      await tester.pumpAndSettle();

      // Composer text now contains formalized construction English
      final field = tester.widget<TextField>(find.widgetWithText(TextField, 'Type a message to contractor...'));
      expect(field.controller?.text, contains('Dear PM Nuwan, regarding our ongoing progress'));
    });

    testWidgets('tapping Voice Note (F18) opens voice sheet modal and applies draft', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildMessagesTestWidget());
      await tester.pumpAndSettle();

      // Tap Voice Note
      await tester.tap(find.text('Voice Note (F18)'));
      await tester.pumpAndSettle();

      // Voice sheet is displayed
      expect(find.text('Voice Note & Translation (F18)'), findsOneWidget);
      expect(find.text('Speaking Language:'), findsOneWidget);
      expect(find.text('Apply Draft'), findsOneWidget);

      // Tap Apply Draft
      await tester.tap(find.text('Apply Draft'));
      await tester.pumpAndSettle();

      // Voice sheet closed and draft inserted into composer
      expect(find.text('Voice Note & Translation (F18)'), findsNothing);
      final field = tester.widget<TextField>(find.widgetWithText(TextField, 'Type a message to contractor...'));
      expect(field.controller?.text.isNotEmpty, isTrue);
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
