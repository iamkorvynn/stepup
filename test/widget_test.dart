import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/app.dart';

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

  testWidgets('StepUpApp opens directly to requested initialTabIndex and clamps out-of-range index', (tester) async {
    final harness = await StepUpTestHarness.create();
    addTearDown(harness.dispose);

    await tester.pumpWidget(harness.buildApp(initialTabIndex: 1));
    await tester.pumpAndSettle();
    expect(find.text('Trends, streaks & daily records'), findsOneWidget);

    await tester.pumpWidget(harness.buildApp(initialTabIndex: 99));
    await tester.pumpAndSettle();
    expect(find.text('Trends, streaks & daily records'), findsOneWidget);
  });

  testWidgets('StepUpApp honors forceReducedMotion and navigates backward across tabs', (tester) async {
    final harness = await StepUpTestHarness.create();
    addTearDown(harness.dispose);

    await tester.pumpWidget(
      StepUpApp(
        controller: harness.controller,
        useGoogleFonts: false,
        enableAmbientLoops: false,
        forceReducedMotion: true,
        initialTabIndex: 2,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Daily step goal'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Trends, streaks & daily records'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('of 10,000 steps'), findsOneWidget);
  });

  testWidgets('StepUpApp theme mode changes cross-fade between light and dark', (tester) async {
    final harness = await StepUpTestHarness.create();
    addTearDown(harness.dispose);

    await tester.pumpWidget(harness.buildApp(initialTabIndex: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('TodayScreen supports pull-to-refresh gesture cleanly', (tester) async {
    final harness = await StepUpTestHarness.create();
    addTearDown(harness.dispose);

    await tester.pumpWidget(harness.buildApp());
    await tester.pumpAndSettle();

    await tester.fling(find.byType(ListView).first, const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
