import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/chart_series.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/export_formatter.dart';
import 'package:stepup/domain/reminder_schedule.dart';
import 'package:stepup/domain/user_settings.dart';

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

    test('supports shifting windowOffset backward', () {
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

      final night = DateTime(2026, 12, 15, 22, 0);
      expect(
        ReminderSchedule.nextOccurrence(now: night, hour: 9, minute: 30),
        DateTime(2026, 12, 16, 9, 30),
      );
    });

    test('formats times and describes reminder states accurately', () {
      expect(ReminderSchedule.formatTime24Or12(0, 5), '12:05 AM');
      expect(ReminderSchedule.formatTime24Or12(12, 0), '12:00 PM');
      expect(ReminderSchedule.formatTime24Or12(20, 30), '8:30 PM');

      expect(
        ReminderSchedule.describeStatus(
          settings: const UserSettings(),
          todayGoalMet: false,
        ),
        'Reminders off',
      );

      final activeStatus = ReminderSchedule.describeStatus(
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
      expect(activeStatus, contains('Daily at 9:00 AM'));
      expect(activeStatus, contains('Evening nudge paused'));
    });
  });

  group('ExportFormatter', () {
    test('exports sorted JSON and CSV with escaped notes', () {
      const settings = UserSettings(dailyStepGoal: 8000);
      const records = [
        DailyStepRecord(
          dateKey: '2026-12-15',
          sensorSteps: 5000,
          manualSteps: 1000,
          goalSteps: 8000,
          note: 'Walk, "park"',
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
      expect((exportedRecords.first as Map<String, dynamic>)['date'], '2026-12-14');

      final csv = ExportFormatter.toCsv(records: records, settings: settings);
      final lines = csv.trim().split('\n');
      expect(lines.length, 3);
      expect(lines.first, contains('total_steps'));
      expect(lines[1], startsWith('2026-12-14,8500,0,8500'));
      expect(lines[2], contains('"Walk, ""park"""'));
    });
  });
}
