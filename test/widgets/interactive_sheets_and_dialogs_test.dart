import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/edit_day_sheet.dart';
import 'package:stepup/widgets/manual_entry_sheet.dart';

Future<ManualEntryResult?> _openManualSheet(
  WidgetTester tester, {
  String todayKey = '2026-12-15',
  int currentDaySteps = 2000,
  int Function(String dateKey)? stepsLookup,
  String? initialDateKey,
  ManualEntryMode initialMode = ManualEntryMode.add,
  bool allowDateSwitch = true,
  void Function(ManualEntryResult?)? onResult,
}) async {
  ManualEntryResult? captured;
  await tester.pumpWidget(
    MotionConfig(
      enableAmbientLoops: false,
      child: MaterialApp(
        theme: AppTheme.light(useGoogleFonts: false),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  captured = await showModalBottomSheet<ManualEntryResult>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => ManualEntrySheet(
                      todayKey: todayKey,
                      currentDaySteps: currentDaySteps,
                      stepsLookup: stepsLookup,
                      initialDateKey: initialDateKey,
                      initialMode: initialMode,
                      allowDateSwitch: allowDateSwitch,
                    ),
                  );
                  onResult?.call(captured);
                },
                child: const Text('Open Sheet'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open Sheet'));
  await tester.pumpAndSettle();
  return captured;
}

void main() {
  group('ManualEntrySheet edge validation & date selection', () {
    testWidgets('rejects 0 steps in add mode and allows 0 in setTotal mode', (tester) async {
      ManualEntryResult? result;
      await _openManualSheet(tester, onResult: (r) => result = r);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Steps to add'),
        '0',
      );
      await tester.tap(find.text('Save Added Steps'));
      await tester.pumpAndSettle();
      expect(find.text('Enter at least 1 step to add'), findsOneWidget);

      await tester.tap(find.text('Set Day Total'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Target total steps'),
        '0',
      );
      await tester.tap(find.text('Update Day Total'));
      await tester.pumpAndSettle();
      expect(result?.mode, ManualEntryMode.setTotal);
      expect(result?.steps, 0);
    });

    testWidgets('rejects entries exceeding 250,000 steps', (tester) async {
      await _openManualSheet(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Steps to add'),
        '250001',
      );
      await tester.tap(find.text('Save Added Steps'));
      await tester.pumpAndSettle();
      expect(find.text('Maximum 250,000 steps per entry'), findsOneWidget);
    });

    testWidgets('hides date switcher chip when allowDateSwitch is false', (tester) async {
      await _openManualSheet(tester, allowDateSwitch: false);
      expect(find.byType(ActionChip), findsNWidgets(4));
      expect(find.textContaining('Today ('), findsNothing);
    });

    testWidgets('shows date chip when allowDateSwitch is true and uses initialDateKey', (tester) async {
      await _openManualSheet(
        tester,
        initialDateKey: '2026-12-13',
        allowDateSwitch: true,
      );
      expect(find.text('Sun, Dec 13'), findsOneWidget);
    });

    testWidgets('switches date via date picker and loads stepsLookup in setTotal mode', (tester) async {
      ManualEntryResult? result;
      await _openManualSheet(
        tester,
        initialMode: ManualEntryMode.setTotal,
        stepsLookup: (key) => key == '2026-12-10' ? 6400 : 0,
        onResult: (r) => result = r,
      );

      await tester.tap(find.textContaining('Today ('));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Thu, Dec 10'), findsOneWidget);
      expect(find.text('6400'), findsOneWidget);

      await tester.tap(find.text('Update Day Total'));
      await tester.pumpAndSettle();
      expect(result?.dateKey, '2026-12-10');
      expect(result?.steps, 6400);
    });

    testWidgets('omits whitespace-only activity note from ManualEntryResult', (tester) async {
      ManualEntryResult? result;
      await _openManualSheet(tester, onResult: (r) => result = r);
      await tester.tap(find.text('+2,500'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Activity note (optional)'),
        '   ',
      );
      await tester.tap(find.text('Save Added Steps'));
      await tester.pumpAndSettle();
      expect(result?.steps, 2500);
      expect(result?.note, isNull);
    });
  });

  group('EditDaySheet breakdown, validation & actions', () {
    Future<void> openEditSheet(
      WidgetTester tester,
      DailyStepRecord record,
      void Function(EditDayResult?) onResult,
    ) async {
      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MaterialApp(
            theme: AppTheme.light(useGoogleFonts: false),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      final r = await showModalBottomSheet<EditDayResult>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => EditDaySheet(record: record),
                      );
                      onResult(r);
                    },
                    child: const Text('Edit'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
    }

    testWidgets('hides Clear Manual button when manualSteps is zero', (tester) async {
      const rec = DailyStepRecord(
        dateKey: '2026-12-14',
        sensorSteps: 4500,
        manualSteps: 0,
        goalSteps: 10000,
        updatedAtMillis: 1,
      );
      await openEditSheet(tester, rec, (_) {});
      expect(find.text('Clear Manual'), findsNothing);
      expect(find.text('+0'), findsOneWidget);
    });

    testWidgets('displays negative manual adjustment without plus prefix', (tester) async {
      const rec = DailyStepRecord(
        dateKey: '2026-12-14',
        sensorSteps: 6000,
        manualSteps: -1500,
        goalSteps: 10000,
        updatedAtMillis: 1,
      );
      await openEditSheet(tester, rec, (_) {});
      expect(find.text('-1,500'), findsOneWidget);
      expect(find.text('4500'), findsOneWidget);
      expect(find.text('Clear Manual'), findsOneWidget);
    });

    testWidgets('validates empty and over-limit total steps', (tester) async {
      const rec = DailyStepRecord(
        dateKey: '2026-12-14',
        sensorSteps: 4000,
        goalSteps: 10000,
        updatedAtMillis: 1,
      );
      await openEditSheet(tester, rec, (_) {});

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Total steps for this day'),
        '',
      );
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a step count'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Total steps for this day'),
        '250001',
      );
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect(find.text('Maximum 250,000 steps'), findsOneWidget);
    });

    testWidgets('saves updated total and clears note when emptied', (tester) async {
      EditDayResult? result;
      const rec = DailyStepRecord(
        dateKey: '2026-12-14',
        sensorSteps: 5000,
        manualSteps: 500,
        goalSteps: 10000,
        note: 'Old note',
        updatedAtMillis: 1,
      );
      await openEditSheet(tester, rec, (r) => result = r);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Total steps for this day'),
        '8200',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Note (optional)'),
        '   ',
      );
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(result?.clearManual, isFalse);
      expect(result?.targetTotalSteps, 8200);
      expect(result?.note, '');
    });
  });
}
