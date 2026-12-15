import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/date_key.dart';

void main() {
  group('DateKey formatting & parsing', () {
    test('fromDateTime pads single-digit month and day', () {
      expect(DateKey.fromDateTime(DateTime(2026, 1, 5)), '2026-01-05');
      expect(DateKey.fromDateTime(DateTime(2026, 12, 15)), '2026-12-15');
    });

    test('fromDateTime ignores time-of-day components', () {
      expect(
        DateKey.fromDateTime(DateTime(2026, 6, 9, 0, 0, 1)),
        '2026-06-09',
      );
      expect(
        DateKey.fromDateTime(DateTime(2026, 6, 9, 23, 59, 59)),
        '2026-06-09',
      );
    });

    test('today uses injected clock', () {
      expect(
        DateKey.today(() => DateTime(2026, 7, 4, 23, 59)),
        '2026-07-04',
      );
    });

    test('parse accepts leap-year Feb 29 and rejects non-leap Feb 29', () {
      expect(DateKey.parse('2024-02-29'), DateTime(2024, 2, 29));
      expect(DateKey.parse('2000-02-29'), DateTime(2000, 2, 29));
      expect(() => DateKey.parse('2025-02-29'), throwsFormatException);
      expect(() => DateKey.parse('1900-02-29'), throwsFormatException);
    });

    test('parse rejects invalid month/day counts and bad separators', () {
      for (final bad in [
        '',
        '2026-00-10',
        '2026-13-01',
        '2026-04-31',
        '2026-06-31',
        '2026-09-31',
        '2026-11-31',
        '2026-01-00',
        '2026-01-32',
        '2026/01/01',
        '26-01-01',
        '2026-1-1',
      ]) {
        expect(() => DateKey.parse(bad), throwsFormatException);
        expect(DateKey.isValid(bad), isFalse);
        expect(DateKey.tryParse(bad), isNull);
      }
    });

    test('isValid returns true for valid month end dates', () {
      for (final good in [
        '2026-01-31',
        '2026-02-28',
        '2024-02-29',
        '2026-03-31',
        '2026-04-30',
        '2026-07-31',
        '2026-08-31',
        '2026-12-31',
      ]) {
        expect(DateKey.isValid(good), isTrue);
      }
    });
  });

  group('DateKey calendar arithmetic', () {
    test('addDays crosses month, year, and leap boundaries accurately', () {
      expect(DateKey.addDays('2026-01-31', 1), '2026-02-01');
      expect(DateKey.addDays('2026-12-31', 1), '2027-01-01');
      expect(DateKey.addDays('2027-01-01', -1), '2026-12-31');
      expect(DateKey.addDays('2024-02-28', 1), '2024-02-29');
      expect(DateKey.addDays('2024-02-29', 1), '2024-03-01');
      expect(DateKey.addDays('2025-02-28', 1), '2025-03-01');
    });

    test('addDays handles multi-year positive and negative offsets', () {
      expect(DateKey.addDays('2026-12-15', 0), '2026-12-15');
      expect(DateKey.addDays('2026-12-15', -365), '2025-12-15');
      expect(DateKey.addDays('2024-01-01', 366), '2025-01-01');
    });

    test('daysBetween handles DST transitions and leap years without off-by-one', () {
      expect(DateKey.daysBetween('2026-03-07', '2026-03-10'), 3);
      expect(DateKey.daysBetween('2026-10-31', '2026-11-03'), 3);
      expect(DateKey.daysBetween('2024-02-28', '2024-03-01'), 2);
      expect(DateKey.daysBetween('2025-02-28', '2025-03-01'), 1);
      expect(DateKey.daysBetween('2026-05-10', '2026-05-10'), 0);
      expect(DateKey.daysBetween('2026-05-10', '2026-05-05'), -5);
    });

    test('range returns inclusive chronological keys across year boundaries', () {
      expect(
        DateKey.range('2026-12-30', '2027-01-02'),
        ['2026-12-30', '2026-12-31', '2027-01-01', '2027-01-02'],
      );
      expect(DateKey.range('2026-12-15', '2026-12-15'), ['2026-12-15']);
      expect(DateKey.range('2026-12-16', '2026-12-15'), isEmpty);
    });

    test('trailingDays returns exact counts for week and month windows', () {
      final week = DateKey.trailingDays('2026-12-15', 7);
      expect(week.length, 7);
      expect(week.first, '2026-12-09');
      expect(week.last, '2026-12-15');

      final month = DateKey.trailingDays('2026-03-05', 30);
      expect(month.length, 30);
      expect(month.first, '2026-02-04');
      expect(month.last, '2026-03-05');

      expect(DateKey.trailingDays('2026-12-15', 1), ['2026-12-15']);
      expect(DateKey.trailingDays('2026-12-15', 0), isEmpty);
      expect(DateKey.trailingDays('2026-12-15', -2), isEmpty);
    });

    test('validates century leap-year rules 1900 vs 2000', () {
      expect(DateKey.isValid('2000-02-29'), isTrue);
      expect(DateKey.isValid('1900-02-29'), isFalse);
      expect(DateKey.isValid('2026-04-31'), isFalse);
      expect(DateKey.isValid('2026-00-10'), isFalse);
    });

    test('tryParse returns DateTime for valid keys and null for non-numeric strings', () {
      expect(DateKey.tryParse('2026-08-19'), DateTime(2026, 8, 19));
      expect(DateKey.tryParse('abcd-ef-gh'), isNull);
      expect(DateKey.tryParse('2026-12-15T10:00'), isNull);
    });

    test('addDays crosses century leap-day 2000-02-29 cleanly', () {
      expect(DateKey.addDays('2000-02-28', 1), '2000-02-29');
      expect(DateKey.addDays('2000-02-29', 1), '2000-03-01');
      expect(DateKey.addDays('1900-02-28', 1), '1900-03-01');
    });

    test('trailingDays crosses leap Feb 29 and New Year accurately', () {
      final leapWeek = DateKey.trailingDays('2024-03-03', 7);
      expect(leapWeek, [
        '2024-02-26',
        '2024-02-27',
        '2024-02-28',
        '2024-02-29',
        '2024-03-01',
        '2024-03-02',
        '2024-03-03',
      ]);

      final nyWeek = DateKey.trailingDays('2027-01-03', 7);
      expect(nyWeek.first, '2026-12-28');
      expect(nyWeek.last, '2027-01-03');
    });

    test('daysBetween is antisymmetric for arbitrary date pairs', () {
      expect(DateKey.daysBetween('2026-01-01', '2026-12-31'), 364);
      expect(DateKey.daysBetween('2026-12-31', '2026-01-01'), -364);
    });

    test('range spans leap month end to next month cleanly', () {
      final span = DateKey.range('2024-02-27', '2024-03-02');
      expect(span, ['2024-02-27', '2024-02-28', '2024-02-29', '2024-03-01', '2024-03-02']);
    });

    test('isValid rejects whitespace-padded or 5-digit year keys', () {
      expect(DateKey.isValid(' 2026-12-15'), isFalse);
      expect(DateKey.isValid('2026-12-15 '), isFalse);
      expect(DateKey.isValid('20260-12-15'), isFalse);
    });

    test('fromDateTime formats midnight and end-of-year consistently', () {
      expect(DateKey.fromDateTime(DateTime(2026, 12, 31, 23, 59, 59, 999)), '2026-12-31');
      expect(DateKey.fromDateTime(DateTime(2026, 1, 1, 0, 0, 0)), '2026-01-01');
    });
  });
}
