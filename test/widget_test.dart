import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/test_harness.dart';

void main() {
  testWidgets(
    'StepUpApp starts completely empty with zero steps and navigates all tabs',
    (tester) async {
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Today'), findsWidgets);
      expect(find.text('0'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Your day is a blank trail'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Your day is a blank trail'), findsOneWidget);

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('No step history yet'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('No step history yet'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Daily step goal'), findsOneWidget);
    },
  );
}
