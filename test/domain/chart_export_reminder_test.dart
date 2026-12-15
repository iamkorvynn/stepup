import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/chart_series.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/export_formatter.dart';
import 'package:stepup/domain/reminder_schedule.dart';
import 'package:stepup/domain/step_milestone.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/domain/weekly_trend.dart';

void main() {
  group('ChartSeriesBuilder', () {
    test('builds 7-day week and 30-day month series including empty days', () {
      final week = ChartSeriesBuilder.build(
        range: ChartRange.week,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 6400,
            goalSteps: 10000,
            updatedAtMillis: 100,
          ),
        ],
      );
      expect(week.points.length, 7);
      expect(week.startDateKey, '2026-12-09');
      expect(week.endDateKey, '2026-12-15');
      expect(week.points.last.isToday, isTrue);
      expect(week.points.last.steps, 6400);
      expect(week.hasAnySteps, isTrue);
      expect(week.maxY, greaterThanOrEqualTo(11000));

      final month = ChartSeriesBuilder.build(
        range: ChartRange.month,
        todayKey: '2026-12-15',
        defaultGoalSteps: 8000,
        records: const [],
      );
      expect(month.points.length, 30);
      expect(month.hasAnySteps, isFalse);
      expect(month.goalLine, 8000);
    });

    test('scales maxY above peaks exceeding daily goal', () {
      final series = ChartSeriesBuilder.build(
        range: ChartRange.week,
        todayKey: '2026-12-15',
        defaultGoalSteps: 8000,
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 22400,
            goalSteps: 8000,
            updatedAtMillis: 100,
          ),
        ],
      );
      expect(series.maxY, greaterThan(22400));
    });

    test('supports shifting windowOffset backward and clamps negative offset', () {
      final prevWeek = ChartSeriesBuilder.build(
        range: ChartRange.week,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: const [],
        windowOffset: 1,
      );
      expect(prevWeek.endDateKey, '2026-12-08');
      expect(prevWeek.startDateKey, '2026-12-02');
      expect(prevWeek.points.any((p) => p.isToday), isFalse);

      final clamped = ChartSeriesBuilder.build(
        range: ChartRange.week,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: const [],
        windowOffset: -3,
      );
      expect(clamped.endDateKey, '2026-12-15');
    });

    test('preserves per-day historical goalSnapshot on ChartBarPoint', () {
      final series = ChartSeriesBuilder.build(
        range: ChartRange.week,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-14',
            sensorSteps: 6000,
            goalSteps: 5000,
            updatedAtMillis: 100,
          ),
        ],
      );
      final dec14 = series.points.firstWhere((p) => p.dateKey == '2026-12-14');
      final dec15 = series.points.firstWhere((p) => p.dateKey == '2026-12-15');
      expect(dec14.goalSteps, 5000);
      expect(dec14.goalMet, isTrue);
      expect(dec14.hasRecord, isTrue);
      expect(dec15.goalSteps, 10000);
      expect(dec15.hasRecord, isFalse);
    });

    test('clamps minimum maxY to 1000 when default goal and steps are very small', () {
      final series = ChartSeriesBuilder.build(
        range: ChartRange.week,
        todayKey: '2026-12-15',
        defaultGoalSteps: 200,
        records: const [],
      );
      expect(series.maxY, 1000);
      expect(ChartRange.week.label, '7 Days');
      expect(ChartRange.month.label, '30 Days');
    });

    test('builds 30-day window offset crossing month boundaries chronologically', () {
      final prevMonth = ChartSeriesBuilder.build(
        range: ChartRange.month,
        todayKey: '2026-03-01',
        defaultGoalSteps: 10000,
        records: const [],
        windowOffset: 1,
      );
      expect(prevMonth.points.length, 30);
      expect(prevMonth.endDateKey, '2026-01-30');
      expect(prevMonth.startDateKey, '2026-01-01');
    });
  });

  group('ReminderSchedule', () {
    test('computes next occurrence today or tomorrow depending on current time', () {
      final morning = DateTime(2026, 12, 15, 8, 0);
      expect(
        ReminderSchedule.nextOccurrence(now: morning, hour: 9, minute: 30),
        DateTime(2026, 12, 15, 9, 30),
      );
      expect(
        ReminderSchedule.nextOccurrence(
          now: morning,
          hour: 9,
          minute: 30,
          skipToday: true,
        ),
        DateTime(2026, 12, 16, 9, 30),
      );

      final exactMinute = DateTime(2026, 12, 15, 9, 30);
      expect(
        ReminderSchedule.nextOccurrence(now: exactMinute, hour: 9, minute: 30),
        DateTime(2026, 12, 16, 9, 30),
      );

      final night = DateTime(2026, 12, 15, 22, 0);
      expect(
        ReminderSchedule.nextOccurrence(now: night, hour: 9, minute: 30),
        DateTime(2026, 12, 16, 9, 30),
      );
    });

    test('formats times and describes all reminder combinations accurately', () {
      expect(ReminderSchedule.formatTime24Or12(0, 5), '12:05 AM');
      expect(ReminderSchedule.formatTime24Or12(12, 0), '12:00 PM');
      expect(ReminderSchedule.formatTime24Or12(13, 45), '1:45 PM');
      expect(ReminderSchedule.formatTime24Or12(20, 30), '8:30 PM');

      expect(
        ReminderSchedule.describeStatus(
          settings: const UserSettings(),
          todayGoalMet: false,
        ),
        'Reminders off',
      );

      final activePaused = ReminderSchedule.describeStatus(
        settings: const UserSettings(
          reminderEnabled: true,
          reminderHour: 9,
          reminderMinute: 0,
          eveningNudgeEnabled: true,
          eveningNudgeHour: 20,
          eveningNudgeMinute: 0,
        ),
        todayGoalMet: true,
      );
      expect(activePaused, contains('Daily at 9:00 AM'));
      expect(activePaused, contains('Evening nudge paused'));

      final activePending = ReminderSchedule.describeStatus(
        settings: const UserSettings(
          eveningNudgeEnabled: true,
          eveningNudgeHour: 20,
          eveningNudgeMinute: 15,
        ),
        todayGoalMet: false,
      );
      expect(activePending, 'Nudge at 8:15 PM if under goal');
    });

    test('handles midnight, noon, and month-end rollover in nextOccurrence', () {
      expect(
        ReminderSchedule.nextOccurrence(
          now: DateTime(2026, 12, 31, 23, 59),
          hour: 0,
          minute: 0,
        ),
        DateTime(2027, 1, 1, 0, 0),
      );
      expect(
        ReminderSchedule.nextOccurrence(
          now: DateTime(2026, 2, 28, 22, 0),
          hour: 8,
          minute: 15,
        ),
        DateTime(2026, 3, 1, 8, 15),
      );
      expect(ReminderSchedule.formatTime24Or12(0, 0), '12:00 AM');
      expect(ReminderSchedule.formatTime24Or12(23, 59), '11:59 PM');
    });

    test('describes daily-only and combined under-goal reminder statuses', () {
      const dailyOnly = UserSettings(
        reminderEnabled: true,
        reminderHour: 7,
        reminderMinute: 5,
      );
      expect(
        ReminderSchedule.describeStatus(
          settings: dailyOnly,
          todayGoalMet: true,
        ),
        'Daily at 7:05 AM',
      );

      const bothActive = UserSettings(
        reminderEnabled: true,
        reminderHour: 8,
        reminderMinute: 30,
        eveningNudgeEnabled: true,
        eveningNudgeHour: 19,
        eveningNudgeMinute: 45,
      );
      expect(
        ReminderSchedule.describeStatus(
          settings: bothActive,
          todayGoalMet: false,
        ),
        'Daily at 8:30 AM · Nudge at 7:45 PM if under goal',
      );
    });
  });

  group('ExportFormatter', () {
    test('exports empty history cleanly in JSON and CSV', () {
      final jsonStr = ExportFormatter.toJson(
        records: const [],
        settings: const UserSettings(),
        exportedAt: DateTime.utc(2026, 12, 15),
      );
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(decoded['records'], isEmpty);

      final csv = ExportFormatter.toCsv(
        records: const [],
        settings: const UserSettings(),
      );
      expect(csv.trim().split('\n').length, 1);
    });

    test('exports sorted JSON and CSV with escaped commas, quotes, and newlines', () {
      const settings = UserSettings(dailyStepGoal: 8000);
      const records = [
        DailyStepRecord(
          dateKey: '2026-12-15',
          sensorSteps: 5000,
          manualSteps: 1000,
          goalSteps: 8000,
          note: 'Walk, "park"\nLoop',
          updatedAtMillis: 100,
        ),
        DailyStepRecord(
          dateKey: '2026-12-14',
          sensorSteps: 8500,
          manualSteps: 0,
          goalSteps: 8000,
          updatedAtMillis: 90,
        ),
      ];

      final jsonStr = ExportFormatter.toJson(
        records: records,
        settings: settings,
        exportedAt: DateTime.utc(2026, 12, 15, 12),
      );
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(decoded['app'], 'StepUp');
      final exportedRecords = decoded['records'] as List<dynamic>;
      expect(exportedRecords.length, 2);
      expect(
        (exportedRecords.first as Map<String, dynamic>)['date'],
        '2026-12-14',
      );

      final csv = ExportFormatter.toCsv(records: records, settings: settings);
      expect(csv, contains('2026-12-14,8500,0,8500'));
      expect(csv, contains('"Walk, ""park""\nLoop"'));
    });

    test('omits empty notes in JSON and includes computed distanceMeters and caloriesKcal', () {
      const settings = UserSettings(
        strideLengthMeters: 0.80,
        weightKg: 75.0,
      );
      final jsonStr = ExportFormatter.toJson(
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 5000,
            manualSteps: 500,
            goalSteps: 10000,
            note: '',
            updatedAtMillis: 100,
          ),
        ],
        settings: settings,
        exportedAt: DateTime.utc(2026, 12, 15, 9, 30),
      );
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(decoded['schemaVersion'], 1);
      final rec = (decoded['records'] as List<dynamic>).single
          as Map<String, dynamic>;
      expect(rec.containsKey('note'), isFalse);
      expect(rec['distanceMeters'], 4400.0);
      expect((rec['caloriesKcal'] as num).toDouble(), greaterThan(0));
    });

    test('escapes carriage returns in CSV notes and leaves plain notes unquoted', () {
      final csv = ExportFormatter.toCsv(
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-13',
            sensorSteps: 3000,
            goalSteps: 10000,
            note: 'Plain walk',
            updatedAtMillis: 1,
          ),
          DailyStepRecord(
            dateKey: '2026-12-14',
            sensorSteps: 4000,
            goalSteps: 10000,
            note: 'Line1\rLine2',
            updatedAtMillis: 2,
          ),
        ],
        settings: const UserSettings(),
      );
      expect(csv, contains('Plain walk\n'));
      expect(csv, contains('"Line1\rLine2"'));
    });
  });

  group('StepMilestone & WeeklyTrendCalculator', () {
    test('evaluates all 5 StepMilestone tiers accurately', () {
      expect(StepMilestone.evaluate(steps: 0, goalSteps: 10000).title, 'Fresh start');
      expect(StepMilestone.evaluate(steps: 2000, goalSteps: 10000).title, 'Building momentum');
      expect(StepMilestone.evaluate(steps: 5500, goalSteps: 10000).title, 'Past halfway');
      expect(StepMilestone.evaluate(steps: 8000, goalSteps: 10000).title, 'Final push');
      expect(StepMilestone.evaluate(steps: 10000, goalSteps: 10000).isGoalReached, isTrue);
      expect(StepMilestone.evaluate(steps: 15000, goalSteps: 10000).title, 'Unstoppable stride');
    });

    test('WeeklyTrendCalculator compares current 7d vs previous 7d', () {
      expect(
        WeeklyTrendCalculator.compare(
          records: const [],
          endDateKey: '2026-12-15',
        ),
        WeeklyTrendComparison.empty,
      );

      final comp = WeeklyTrendCalculator.compare(
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-05',
            sensorSteps: 10000,
            goalSteps: 10000,
            updatedAtMillis: 1,
          ),
          DailyStepRecord(
            dateKey: '2026-12-12',
            sensorSteps: 15000,
            goalSteps: 10000,
            updatedAtMillis: 1,
          ),
        ],
        endDateKey: '2026-12-15',
      );
      expect(comp.hasComparison, isTrue);
      expect(comp.currentWindowTotal, 15000);
      expect(comp.previousWindowTotal, 10000);
      expect(comp.deltaSteps, 5000);
      expect(comp.percentChange, closeTo(50.0, 1e-6));
    });

    test('ChartSeriesBuilder handles leap-year February in 30-day series cleanly', () {
      final series = ChartSeriesBuilder.build(
        range: ChartRange.month,
        todayKey: '2024-03-01',
        defaultGoalSteps: 10000,
        records: const [
          DailyStepRecord(
            dateKey: '2024-02-29',
            sensorSteps: 10500,
            goalSteps: 10000,
            updatedAtMillis: 1,
          ),
        ],
      );
      expect(series.points.length, 30);
      final leapPt = series.points.firstWhere((p) => p.dateKey == '2024-02-29');
      expect(leapPt.steps, 10500);
      expect(leapPt.goalMet, isTrue);
    });

    test('ExportFormatter CSV header lists all expected columns in order', () {
      final csv = ExportFormatter.toCsv(
        records: const [],
        settings: const UserSettings(),
      );
      expect(
        csv.trim(),
        'date,sensor_steps,manual_steps,total_steps,goal_steps,goal_met,distance_m,calories_kcal,note',
      );
    });

    test('ExportFormatter JSON exports settings metadata and chronological record order', () {
      final jsonStr = ExportFormatter.toJson(
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 2000,
            goalSteps: 10000,
            updatedAtMillis: 2,
          ),
          DailyStepRecord(
            dateKey: '2026-12-10',
            sensorSteps: 4000,
            goalSteps: 10000,
            updatedAtMillis: 1,
          ),
        ],
        settings: const UserSettings(dailyStepGoal: 9000),
        exportedAt: DateTime.utc(2026, 12, 15),
      );
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      final settingsMap = decoded['settings'] as Map<String, dynamic>;
      expect(settingsMap['dailyStepGoal'], 9000);
      final list = decoded['records'] as List<dynamic>;
      expect((list[0] as Map<String, dynamic>)['date'], '2026-12-10');
      expect((list[1] as Map<String, dynamic>)['date'], '2026-12-15');
    });

    test('ChartSeriesBuilder shifts 7-day windowOffset across New Year boundary cleanly', () {
      final shifted = ChartSeriesBuilder.build(
        range: ChartRange.week,
        todayKey: '2027-01-04',
        defaultGoalSteps: 10000,
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-26',
            sensorSteps: 11200,
            goalSteps: 10000,
            updatedAtMillis: 1,
          ),
        ],
        windowOffset: 1,
      );
      expect(shifted.startDateKey, '2026-12-22');
      expect(shifted.endDateKey, '2026-12-28');
      expect(shifted.points.firstWhere((p) => p.dateKey == '2026-12-26').steps, 11200);
    });
  });
}
