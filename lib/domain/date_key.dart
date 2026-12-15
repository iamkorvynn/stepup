/// Calendar-date utilities keyed by local `YYYY-MM-DD` strings.
///
/// Using calendar-date arithmetic (`DateTime(year, month, day + delta)` and
/// `DateTime.utc` for day differences) avoids off-by-one bugs across daylight
/// saving time transitions.
class DateKey {
  const DateKey._();

  static final RegExp _pattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  static String fromDateTime(DateTime dateTime) {
    final year = dateTime.year.toString().padLeft(4, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final day = dateTime.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static String today([DateTime Function()? now]) {
    final dt = now != null ? now() : DateTime.now();
    return fromDateTime(dt);
  }

  static DateTime parse(String key) {
    final parsed = tryParse(key);
    if (parsed == null) {
      throw FormatException('Invalid YYYY-MM-DD date key: "$key"');
    }
    return parsed;
  }

  static DateTime? tryParse(String key) {
    final match = _pattern.firstMatch(key);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final dt = DateTime(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) {
      return null;
    }
    return dt;
  }

  static bool isValid(String key) => tryParse(key) != null;

  static String addDays(String key, int days) {
    final dt = parse(key);
    final shifted = DateTime(dt.year, dt.month, dt.day + days);
    return fromDateTime(shifted);
  }

  static int daysBetween(String startKey, String endKey) {
    final start = parse(startKey);
    final end = parse(endKey);
    final utcStart = DateTime.utc(start.year, start.month, start.day);
    final utcEnd = DateTime.utc(end.year, end.month, end.day);
    return utcEnd.difference(utcStart).inDays;
  }

  static List<String> range(String startKey, String endKey) {
    final diff = daysBetween(startKey, endKey);
    if (diff < 0) return const [];
    return List<String>.generate(
      diff + 1,
      (index) => addDays(startKey, index),
    );
  }

  static List<String> trailingDays(String endKey, int count) {
    if (count <= 0) return const [];
    final startKey = addDays(endKey, -(count - 1));
    return range(startKey, endKey);
  }
}
