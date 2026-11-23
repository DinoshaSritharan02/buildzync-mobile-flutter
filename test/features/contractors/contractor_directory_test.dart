import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/features/contractors/presentation/providers/contractor_providers.dart';
import 'package:buildzync_mobile_flutter/features/contractors/presentation/screens/contractor_directory_screen.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildTestableWidget({
  required Widget child,
  Size size = const Size(393, 852),
}) {
  return ProviderScope(
    overrides: [
      isMockAuthEnabledProvider.overrideWithValue(true),
      isMockContractorsEnabledProvider.overrideWithValue(true),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: child,
      ),
    ),
  );
}

void main() {
  group('ContractorDirectoryScreen Widget Tests (OWN-SCR-006 / M2-07)', () {
    testWidgets('Renders AppBar, search input, filter chips and contractor cards',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(child: const ContractorDirectoryScreen()),
      );
      await tester.pumpAndSettle();

      // Verify Title & Search
      expect(find.text('Find Verified Contractors'), findsOneWidget);
      expect(
          find.text('Search company, district or CIDA grade...'), findsOneWidget);

      // Verify Filter Chips
      expect(find.text('Saved Only'), findsOneWidget);
      expect(find.text('Residential'), findsOneWidget);
      expect(find.text('Eco Villas'), findsOneWidget);
      expect(find.text('Commercial'), findsOneWidget);

      // Verify Seeded Contractors
      expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
      expect(find.text('Lanka Heritage Builders'), findsOneWidget);
      expect(find.text('Southern Coastal Engineering'), findsOneWidget);

      // Verify CIDA Grades
      expect(find.text('CIDA C1'), findsOneWidget);
      expect(find.text('CIDA C2'), findsWidgets);
    });

    testWidgets('Filtering by search query updates results dynamically',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(child: const ContractorDirectoryScreen()),
      );
      await tester.pumpAndSettle();

      // Enter search text 'Kandy'
      await tester.enterText(
          find.byType(TextField).first, 'Kandy');
      await tester.pumpAndSettle();

      // Only Lanka Heritage Builders should match
      expect(find.text('Lanka Heritage Builders'), findsOneWidget);
      expect(find.text('PrimeBuild Construction Ltd'), findsNothing);
    });

    testWidgets('Searching non-existent contractor displays empty results view',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(child: const ContractorDirectoryScreen()),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byType(TextField).first, 'NonExistentFirmXYZ');
      await tester.pumpAndSettle();

      expect(find.text('No Contractors Found'), findsOneWidget);
      expect(find.text('Reset All Filters'), findsOneWidget);

      // Tap Reset All Filters restores list
      await tester.tap(find.text('Reset All Filters'));
      await tester.pumpAndSettle();

      expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
    });

    testWidgets('Tapping Bookmark icon toggles saved contractor status',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(child: const ContractorDirectoryScreen()),
      );
      await tester.pumpAndSettle();

      // Tap bookmark on first contractor
      final bookmarkButton = find.byTooltip('Remove Bookmark').first;
      expect(bookmarkButton, findsOneWidget);

      await tester.tap(bookmarkButton);
      await tester.pumpAndSettle();

      // Now should show Save Contractor tooltip
      expect(find.byTooltip('Save Contractor'), findsWidgets);
    });

    testWidgets('Tapping AI Matchmaker banner expands AI 01 recommendations',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(child: const ContractorDirectoryScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('AI Contractor Matchmaker'), findsOneWidget);
      expect(find.text('AI 01'), findsOneWidget);

      // Tap to expand
      await tester.tap(find.text('AI Contractor Matchmaker'));
      await tester.pumpAndSettle();

      // Should show Target District dropdown and match results
      expect(find.text('Target District:'), findsOneWidget);
      expect(find.text('Colombo'), findsOneWidget);
      expect(find.textContaining('Fit'), findsWidgets);
    });

    testWidgets('Renders responsively across 360, 393, and 412 viewports',
        (tester) async {
      final viewports = [
        const Size(360, 640),
        const Size(393, 852),
        const Size(412, 915),
      ];

      for (final size in viewports) {
        await tester.pumpWidget(
          _buildTestableWidget(
            child: const ContractorDirectoryScreen(),
            size: size,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Find Verified Contractors'), findsOneWidget);
      }
    });
  });
}
