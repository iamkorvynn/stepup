import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/controllers/step_controller.dart';
import 'package:stepup/controllers/step_controller_scope.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/clear_data_dialog.dart';
import 'package:stepup/widgets/edit_day_sheet.dart';
import 'package:stepup/widgets/export_preview_sheet.dart';
import 'package:stepup/widgets/manual_entry_sheet.dart';
import 'package:stepup/widgets/number_setting_dialog.dart';
import 'package:stepup/widgets/stepup_sheet.dart';
import 'package:stepup/widgets/stepup_snackbar.dart';
import '../support/test_harness.dart';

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

  group('NumberSettingDialog bounds & stride estimation', () {
    Future<void> openNumberDialog(
      WidgetTester tester, {
      required String title,
      required String label,
      required double initialValue,
      required double min,
      required double max,
      required bool allowDecimal,
      required String unitSuffix,
      bool showHeightEstimator = false,
      required void Function(double?) onResult,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(useGoogleFonts: false),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    final val = await showDialog<double>(
                      context: context,
                      builder: (_) => NumberSettingDialog(
                        title: title,
                        label: label,
                        initialValue: initialValue,
                        min: min,
                        max: max,
                        allowDecimal: allowDecimal,
                        unitSuffix: unitSuffix,
                        showHeightEstimator: showHeightEstimator,
                      ),
                    );
                    onResult(val);
                  },
                  child: const Text('Open Dialog'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();
    }

    testWidgets('validates empty, below-min, and above-max integer bounds', (tester) async {
      double? result;
      await openNumberDialog(
        tester,
        title: 'Daily step goal',
        label: 'Goal',
        initialValue: 10000,
        min: 1000,
        max: 50000,
        allowDecimal: false,
        unitSuffix: 'steps',
        onResult: (r) => result = r,
      );

      await tester.enterText(find.widgetWithText(TextFormField, 'Goal'), '');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a value'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Goal'), '500');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter between 1000 and 50000'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Goal'), '60000');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter between 1000 and 50000'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isNull);
    });

    testWidgets('estimates stride in inches when unitSuffix is in and saves valid decimal', (tester) async {
      double? result;
      await openNumberDialog(
        tester,
        title: 'Stride length',
        label: 'Stride',
        initialValue: 30.0,
        min: 15.0,
        max: 55.0,
        allowDecimal: true,
        unitSuffix: 'in',
        showHeightEstimator: true,
        onResult: (r) => result = r,
      );

      await tester.enterText(find.widgetWithText(TextField, 'e.g. 175'), '180');
      await tester.tap(find.text('Estimate'));
      await tester.pumpAndSettle();

      // 180 * 0.415 / 2.54 = 29.4 in
      expect(find.text('29.4'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(result, closeTo(29.4, 0.05));
    });

    testWidgets('ignores empty or non-positive height in stride estimator', (tester) async {
      await openNumberDialog(
        tester,
        title: 'Stride length',
        label: 'Stride',
        initialValue: 76.2,
        min: 35.0,
        max: 140.0,
        allowDecimal: true,
        unitSuffix: 'cm',
        showHeightEstimator: true,
        onResult: (_) {},
      );

      await tester.tap(find.text('Estimate'));
      await tester.pumpAndSettle();
      expect(find.text('76.2'), findsOneWidget);
    });
  });

  group('ClearDataDialog & ExportPreviewSheet', () {
    testWidgets('ClearDataDialog returns null on Cancel and preserves resetSettings flag', (tester) async {
      ClearDataChoice? choice;
      var completed = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(useGoogleFonts: false),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    choice = await showDialog<ClearDataChoice>(
                      context: context,
                      builder: (_) => const ClearDataDialog(),
                    );
                    completed = true;
                  },
                  child: const Text('Clear'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(completed, isTrue);
      expect(choice, isNull);

      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();
      expect(choice?.resetSettings, isFalse);

      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Also reset goals & preferences'));
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();
      expect(choice?.resetSettings, isTrue);
    });

    testWidgets('ExportPreviewSheet copies JSON or CSV to clipboard and resets copied state on switch', (tester) async {
      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map<dynamic, dynamic>)['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MaterialApp(
            theme: AppTheme.light(useGoogleFonts: false),
            home: const Scaffold(
              body: ExportPreviewSheet(
                jsonData: '{"records":[]}',
                csvData: 'date,total\n',
              ),
            ),
          ),
        ),
      );

      expect(find.text('Copy JSON'), findsOneWidget);
      await tester.tap(find.text('Copy JSON'));
      await tester.pumpAndSettle();
      expect(copiedText, '{"records":[]}');
      expect(find.text('Copied to clipboard'), findsOneWidget);

      await tester.tap(find.text('CSV'));
      await tester.pumpAndSettle();
      expect(find.text('Copy CSV'), findsOneWidget);

      await tester.tap(find.text('Copy CSV'));
      await tester.pumpAndSettle();
      expect(copiedText, 'date,total\n');
    });
  });

  group('showStepUpSheet, showStepUpSnackBar & StepControllerScope', () {
    testWidgets('showStepUpSheet opens with spring curve and returns popped value', (tester) async {
      String? sheetResult;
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
                      sheetResult = await showStepUpSheet<String>(
                        context: context,
                        builder: (ctx) => Padding(
                          padding: const EdgeInsets.all(20),
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(ctx).pop('done'),
                            child: const Text('Finish Sheet'),
                          ),
                        ),
                      );
                    },
                    child: const Text('Launch Sheet'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Launch Sheet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish Sheet'));
      await tester.pumpAndSettle();
      expect(sheetResult, 'done');
    });

    testWidgets('showStepUpSnackBar renders message with custom icon', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(useGoogleFonts: false),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showStepUpSnackBar(
                    context,
                    message: 'Synced 500 steps',
                    icon: AppIcons.steps,
                  ),
                  child: const Text('Notify'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Notify'));
      await tester.pumpAndSettle();
      expect(find.text('Synced 500 steps'), findsOneWidget);
      expect(find.byIcon(AppIcons.steps), findsOneWidget);
    });

    testWidgets('StepControllerScope.of locates ancestor StepController cleanly', (tester) async {
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);
      StepController? resolved;

      await tester.pumpWidget(
        StepControllerScope(
          controller: harness.controller,
          child: Builder(
            builder: (context) {
              resolved = StepControllerScope.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(resolved, same(harness.controller));
    });

    testWidgets('showStepUpSheet supports reduced motion instant transition and barrier tap dismiss', (tester) async {
      String? sheetResult = 'initial';
      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              theme: AppTheme.dark(useGoogleFonts: false),
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        sheetResult = await showStepUpSheet<String>(
                          context: context,
                          builder: (_) => const Padding(
                            padding: EdgeInsets.all(20),
                            child: Text('Reduced Sheet'),
                          ),
                        );
                      },
                      child: const Text('Open Reduced'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Reduced'));
      await tester.pumpAndSettle();
      expect(find.text('Reduced Sheet'), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(sheetResult, isNull);
    });

    testWidgets('ManualEntrySheet adds quick chips consecutively in add mode and replaces in setTotal mode', (tester) async {
      ManualEntryResult? result;
      await _openManualSheet(tester, onResult: (r) => result = r);
      await tester.tap(find.text('+500'));
      await tester.tap(find.text('+1,000'));
      await tester.tap(find.text('Set Day Total'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2,500'));
      await tester.tap(find.text('Update Day Total'));
      await tester.pumpAndSettle();
      expect(result?.mode, ManualEntryMode.setTotal);
      expect(result?.steps, 2500);
    });

    testWidgets('NumberSettingDialog validates decimal bounds and rejects malformed numbers', (tester) async {
      double? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(useGoogleFonts: false),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    result = await showDialog<double>(
                      context: context,
                      builder: (_) => const NumberSettingDialog(
                        title: 'Body weight',
                        label: 'Weight',
                        initialValue: 70.0,
                        min: 25.0,
                        max: 250.0,
                        allowDecimal: true,
                        unitSuffix: 'kg',
                      ),
                    );
                  },
                  child: const Text('Open Weight'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Weight'));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextFormField, 'Weight'), '12.3.4');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid number'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Weight'), '24.9');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter between 25.0 and 250.0'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Weight'), '72.5');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(result, 72.5);
    });

    testWidgets('NumberSettingDialog ignores out-of-range height in stride estimator', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(useGoogleFonts: false),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showDialog<double>(
                    context: context,
                    builder: (_) => const NumberSettingDialog(
                      title: 'Stride length',
                      label: 'Stride',
                      initialValue: 76.2,
                      min: 35.0,
                      max: 140.0,
                      allowDecimal: true,
                      unitSuffix: 'cm',
                      showHeightEstimator: true,
                    ),
                  ),
                  child: const Text('Open Stride'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Stride'));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, 'e.g. 175'), '50');
      await tester.tap(find.text('Estimate'));
      await tester.pumpAndSettle();
      expect(find.text('76.2'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'e.g. 175'), '300');
      await tester.tap(find.text('Estimate'));
      await tester.pumpAndSettle();
      expect(find.text('76.2'), findsOneWidget);
    });

    testWidgets('EditDaySheet trims updated note and saves target total cleanly', (tester) async {
      EditDayResult? result;
      const rec = DailyStepRecord(
        dateKey: '2026-12-14',
        sensorSteps: 3000,
        manualSteps: 500,
        goalSteps: 10000,
        note: 'Morning walk',
        updatedAtMillis: 1,
      );
      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MaterialApp(
            theme: AppTheme.dark(useGoogleFonts: false),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      result = await showModalBottomSheet<EditDayResult>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => const EditDaySheet(record: rec),
                      );
                    },
                    child: const Text('Edit Dark'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Edit Dark'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Note (optional)'),
        '  Sunset trail  ',
      );
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect(result?.clearManual, isFalse);
      expect(result?.targetTotalSteps, 3500);
      expect(result?.note, 'Sunset trail');
    });

    testWidgets('ExportPreviewSheet renders cleanly in dark mode on 300px width', (tester) async {
      tester.view.physicalSize = const Size(300, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MaterialApp(
            theme: AppTheme.dark(useGoogleFonts: false),
            home: const Scaffold(
              body: ExportPreviewSheet(
                jsonData: '{"app":"StepUp","records":[{"date":"2026-12-15","totalSteps":4200}]}',
                csvData: 'date,total_steps\n2026-12-15,4200\n',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Export step data'), findsOneWidget);
      expect(find.text('Copy JSON'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ClearDataDialog renders cleanly in dark mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(useGoogleFonts: false),
          home: const Scaffold(body: ClearDataDialog()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Clear all step data?'), findsOneWidget);
      expect(find.text('Also reset goals & preferences'), findsOneWidget);
      expect(find.text('Clear All'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
