import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:buildzync_mobile_flutter/app/app.dart';

void main() {
  testWidgets(
    'BuildZync App loads with Riverpod, Material 3 and Welcome Screen',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: BuildZyncApp(),
        ),
      );

      // Verify Welcome Screen Branding is rendered
      expect(find.text('BUILDZYNC'), findsOneWidget);
      expect(find.text('Project Owner Mobile Workspace'), findsOneWidget);
      expect(find.text('Get Started (Sign In / Register)'), findsOneWidget);
      expect(find.text('View Active Project (Dev6 Demo)'), findsOneWidget);
      expect(find.byType(MaterialApp), findsOneWidget);
    },
  );
}
