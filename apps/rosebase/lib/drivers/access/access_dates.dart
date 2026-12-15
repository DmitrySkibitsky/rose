// Dates as the copy holds them: text in the reader's format, which sorts
// and compares as the dates do (docs/architecture/008-access.md#values).

/// [value] as the reader writes a Date/Time value:
/// `YYYY-MM-DD HH:MM:SS`, with milliseconds when there are any.
String formatAccessDate(DateTime value) {
  final ms = value.millisecond;
  return '${value.year.toString().padLeft(4, '0')}-${_two(value.month)}-'
      '${_two(value.day)} ${_two(value.hour)}:${_two(value.minute)}:'
      '${_two(value.second)}${ms == 0 ? '' : '.${ms.toString().padLeft(3, '0')}'}';
}

String _two(int n) => n.toString().padLeft(2, '0');

/// The day Access counts its dates from.
final accessEpoch = DateTime.utc(1899, 12, 30);

/// [value] as an Access date number: days since [accessEpoch], the time of
/// day as the fraction, which is positive also for days before it.
double accessSerial(DateTime value) {
  final day = DateTime.utc(value.year, value.month, value.day);
  final days = day.difference(accessEpoch).inDays;
  final time =
      value.difference(day).inMicroseconds / Duration.microsecondsPerDay;
  return days >= 0 ? days + time : days - time;
}

/// The date of an Access date number.
DateTime fromAccessSerial(double serial) {
  final days = serial.truncate();
  final time = ((serial - days).abs() * Duration.microsecondsPerDay).round();
  return accessEpoch.add(Duration(days: days, microseconds: time));
}

/// Whether [text] is a date as the reader writes one.
bool isAccessDateText(String text) => _iso.hasMatch(text);

const englishMonths = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];

/// From Sunday, as Access counts the days of the week.
const englishWeekdays = [
  'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', //
  'Saturday',
];

final _iso = RegExp(
  r'^(\d{4})-(\d\d)-(\d\d)(?: (\d\d):(\d\d):(\d\d)(?:\.(\d{1,7}))?)?$',
);

/// The date in [text] as Access reads a date literal (`#…#` without the
/// signs) or a string it converts: in the US order whatever the locale, a
/// time alone on 1899-12-30. Null if [text] is not a date.
DateTime? parseAccessDate(String text) {
  if (_iso.firstMatch(text) case final m?) {
    final fraction = (m[7] ?? '').padRight(6, '0').substring(0, 6);
    final value = DateTime.utc(
      int.parse(m[1]!),
      int.parse(m[2]!),
      int.parse(m[3]!),
      int.parse(m[4] ?? '0'),
      int.parse(m[5] ?? '0'),
      int.parse(m[6] ?? '0'),
      0,
      int.parse(fraction),
    );
    return value.month == int.parse(m[2]!) && value.day == int.parse(m[3]!)
        ? value
        : null;
  }
  var rest = text.trim();
  String? time;
  if (_timeAtEnd.firstMatch(rest) case final t?) {
    time = t[1];
    rest = rest.substring(0, t.start).trim();
  }
  if (time == null && rest.isEmpty) return null;
  int year = 1899, month = 12, day = 30;
  if (rest.isNotEmpty) {
    final parts = _parseDate(rest);
    if (parts == null) return null;
    (year, month, day) = parts;
  }
  var hour = 0, minute = 0, second = 0;
  if (time != null) {
    final t = _time.firstMatch(time)!;
    hour = int.parse(t[1]!);
    minute = int.parse(t[2] ?? '0');
    second = int.parse(t[3] ?? '0');
    if (t[4]?.toUpperCase() case final meridiem?) {
      if (hour < 1 || hour > 12) return null;
      hour = hour % 12 + (meridiem.startsWith('P') ? 12 : 0);
    }
    if (hour > 23 || minute > 59 || second > 59) return null;
  }
  return DateTime.utc(year, month, day, hour, minute, second);
}

(int, int, int)? _parseDate(String text) {
  final words = text
      .split(RegExp(r'[\s,/\-.]+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.length != 3) return null;
  int? month = _monthNumber(words[0]);
  int? day, year;
  if (month != null) {
    // mmm d yyyy
    day = int.tryParse(words[1]);
    year = int.tryParse(words[2]);
  } else if (_monthNumber(words[1]) case final m?) {
    // d mmm yyyy
    month = m;
    day = int.tryParse(words[0]);
    year = int.tryParse(words[2]);
  } else if (words[0].length == 4) {
    // yyyy-mm-dd
    year = int.tryParse(words[0]);
    month = int.tryParse(words[1]);
    day = int.tryParse(words[2]);
  } else {
    // m/d/yyyy
    month = int.tryParse(words[0]);
    day = int.tryParse(words[1]);
    year = int.tryParse(words[2]);
  }
  if (month == null || day == null || year == null) return null;
  if (words.last.length <= 2 && year < 100) {
    year += year < 30 ? 2000 : 1900;
  }
  final check = DateTime.utc(year, month, day);
  if (year < 100 || year > 9999 || check.month != month || check.day != day) {
    return null;
  }
  return (year, month, day);
}

int? _monthNumber(String word) {
  if (word.length < 3) return null;
  final lower = word.toLowerCase();
  for (final (i, name) in englishMonths.indexed) {
    if (name.toLowerCase().startsWith(lower) ||
        (lower.length > 3 && lower.startsWith(name.toLowerCase()))) {
      return i + 1;
    }
  }
  return null;
}

final _timeAtEnd = RegExp(
  r'(?:^|\s)(\d{1,2}:\d{1,2}(?::\d{1,2})?\s*(?:[AaPp][Mm]?)?|\d{1,2}\s*[AaPp][Mm])$',
);
final _time = RegExp(
  r'^(\d{1,2})(?::(\d{1,2}))?(?::(\d{1,2}))?\s*([AaPp][Mm]?)?$',
);
