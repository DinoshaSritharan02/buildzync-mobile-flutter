import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/shared/widgets/dual_progress_bar.dart';

void main() {
  group('DualProgressBar Widget Tests', () {
    testWidgets('renders reported and accepted percentage labels', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DualProgressBar(
              reportedProgress: 0.65,
              acceptedProgress: 0.40,
            ),
          ),
        ),
      );

      expect(find.text('Reported: '), findsOneWidget);
      expect(find.text('65%'), findsOneWidget);
      expect(find.text('Accepted: '), findsOneWidget);
      expect(find.text('40%'), findsOneWidget);
    });

    testWidgets('clamps progress values within 0.0 and 1.0 safely', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DualProgressBar(
              reportedProgress: 1.5, // should clamp to 100%
              acceptedProgress: -0.2, // should clamp to 0%
            ),
          ),
        ),
      );

      expect(find.text('100%'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
    });

    testWidgets('hides labels when showLabels is false', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DualProgressBar(
              reportedProgress: 0.50,
              acceptedProgress: 0.30,
              showLabels: false,
            ),
          ),
        ),
      );

      expect(find.text('Reported: '), findsNothing);
      expect(find.text('Accepted: '), findsNothing);
    });
  });
}
