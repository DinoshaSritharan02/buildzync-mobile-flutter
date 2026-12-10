import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/shared/widgets/status_badge.dart';

void main() {
  group('StatusBadge Widget Tests', () {
    testWidgets('renders ACTIVE status with formatted label', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusBadge(status: 'ACTIVE'),
          ),
        ),
      );

      expect(find.text('Active'), findsOneWidget);
    });

    testWidgets('renders FLAGGED_ISSUE status with formatted label', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusBadge(status: 'FLAGGED_ISSUE'),
          ),
        ),
      );

      expect(find.text('Flagged Issue'), findsOneWidget);
    });

    testWidgets('renders TENDER status with formatted label', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusBadge(status: 'TENDER'),
          ),
        ),
      );

      expect(find.text('Tender'), findsOneWidget);
    });

    testWidgets('renders DRAFT status with formatted label', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusBadge(status: 'DRAFT'),
          ),
        ),
      );

      expect(find.text('Draft'), findsOneWidget);
    });
  });
}
