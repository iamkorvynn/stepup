import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/date_key.dart';

void main() {
  group('DateKey', () {
    test('fromDateTime pads single-digit month and day', () {
      expect(DateKey.fromDateTime(DateTime(2026, 1, 5)), '2026-01-05');
      expect(DateKey.fromDateTime(DateTime(2026, 12, 15)), '2026-12-15');
    });

    test('today uses injected clock', () {
      expect(
        DateKey.today(() => DateTime(2026, 7, 4, 23, 59)),
        '2026-07-04',
      );
    });

    test('parse parses valid keys and rejects invalid calendar dates', () {
      expect(DateKey.parse('2024-02-29'), DateTime(2024, 2, 29));
      expect(() => DateKey.parse('2025-02-29'), throwsFormatException);
      expect(() => DateKey.parse('2026-13-01'), throwsFormatException);
      expect(() => DateKey.parse('2026-04-31'), throwsFormatException);
      expect(() => DateKey.parse('not-a-date'), throwsFormatException);
      expect(() => DateKey.parse('2026/01/01'), throwsFormatException);
    });

    test('tryParse and isValid handle invalid formats without throwing', () {
      expect(DateKey.isValid('2026-02-28'), isTrue);
      expect(DateKey.isValid('2026-02-30'), isFalse);
      expect(DateKey.tryParse('bad'), isNull);
    });

    test('addDays crosses month, year, and leap boundaries accurately', () {
      expect(DateKey.addDays('2026-01-31', 1), '2026-02-01');
      expect(DateKey.addDays('2026-12-31', 1), '2027-01-01');
      expect(DateKey.addDays('2027-01-01', -1), '2026-12-31');
      expect(DateKey.addDays('2024-02-28', 1), '2024-02-29');
      expect(DateKey.addDays('2024-02-29', 1), '2024-03-01');
      expect(DateKey.addDays('2025-02-28', 1), '2025-03-01');
    });

    test('daysBetween handles DST transitions without off-by-one errors', () {
      expect(DateKey.daysBetween('2026-03-07', '2026-03-10'), 3);
      expect(DateKey.daysBetween('2026-10-31', '2026-11-03'), 3);
      expect(DateKey.daysBetween('2026-05-10', '2026-05-10'), 0);
      expect(DateKey.daysBetween('2026-05-10', '2026-05-05'), -5);
    });

    test('range returns inclusive chronological keys or empty when inverted', () {
      expect(
        DateKey.range('2026-12-13', '2026-12-15'),
        ['2026-12-13', '2026-12-14', '2026-12-15'],
      );
      expect(DateKey.range('2026-12-15', '2026-12-15'), ['2026-12-15']);
      expect(DateKey.range('2026-12-16', '2026-12-15'), isEmpty);
    });

    test('trailingDays returns exact count ending on endKey', () {
      expect(
        DateKey.trailingDays('2026-12-15', 7),
        [
          '2026-12-09',
          '2026-12-10',
          '2026-12-11',
          '2026-12-12',
          '2026-12-13',
          '2026-12-14',
          '2026-12-15',
        ],
      );
      expect(DateKey.trailingDays('2026-12-15', 0), isEmpty);
      expect(DateKey.trailingDays('2026-12-15', -2), isEmpty);
    });
  });
}
