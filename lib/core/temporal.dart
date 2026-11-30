/// Date and time values as the cell editor's picker reads and writes them.
library;

/// What a date or time column holds.
enum TemporalKind {
  date(hasDate: true, hasTime: false),
  time(hasDate: false, hasTime: true),
  dateTime(hasDate: true, hasTime: true);

  const TemporalKind({required this.hasDate, required this.hasTime});

  final bool hasDate;
  final bool hasTime;

  static final _typeName = RegExp(r'^\s*([a-z]+)');

  /// The kind of a column declared as [type] (PostgreSQL's `format_type`,
  /// MariaDB's `COLUMN_TYPE` or what a SQLite table was created with); null
  /// for any other type, arrays of dates included.
  static TemporalKind? ofDeclaredType(String type) {
    final lower = type.toLowerCase().trimRight();
    if (lower.endsWith(']')) return null;
    return switch (_typeName.firstMatch(lower)?.group(1)) {
      'date' => date,
      'time' || 'timetz' => time,
      'timestamp' || 'timestamptz' || 'datetime' => dateTime,
      _ => null,
    };
  }
}

/// A date and a time of day as written in a cell. What the picker does not
/// change is kept as written: fractional seconds, a time zone offset and
/// the separator between the date and the time.
class TemporalValue {
  const TemporalValue({
    this.year = 1970,
    this.month = 1,
    this.day = 1,
    this.hour = 0,
    this.minute = 0,
    this.second = 0,
    this.fraction = '',
    this.zone = '',
    this.separator = ' ',
  });

  /// [time]'s wall clock to the second, without a time zone.
  factory TemporalValue.of(DateTime time) => TemporalValue(
    year: time.year,
    month: time.month,
    day: time.day,
    hour: time.hour,
    minute: time.minute,
    second: time.second,
  );

  final int year;
  final int month;
  final int day;
  final int hour;
  final int minute;
  final int second;

  /// `.` and digits, or empty.
  final String fraction;

  /// `Z`, `+03`, `-05:30` or empty.
  final String zone;

  /// ` ` or `T`.
  final String separator;

  DateTime get date => DateTime(year, month, day);

  static final _date = RegExp(r'^(\d{4})-(\d{2})-(\d{2})');
  static final _time = RegExp(
    r'^(\d{2}):(\d{2})(?::(\d{2})(\.\d+)?)?(Z|[+-]\d{2}(?::?\d{2})?)?$',
  );

  /// Reads [text] as a value of [kind]: `yyyy-MM-dd`, `HH:mm[:ss[.f]]`
  /// with an optional zone, or both joined by a space or `T` (the time may
  /// be left out). Null for anything else, an impossible date or time, or
  /// a year outside 1..9999.
  static TemporalValue? parse(String text, TemporalKind kind) {
    var rest = text.trim();
    var (year, month, day) = (1970, 1, 1);
    var separator = ' ';
    if (kind.hasDate) {
      final m = _date.firstMatch(rest);
      if (m == null) return null;
      (year, month, day) = (
        int.parse(m[1]!),
        int.parse(m[2]!),
        int.parse(m[3]!),
      );
      if (year < 1 ||
          month < 1 ||
          month > 12 ||
          day < 1 ||
          day > DateTime(year, month + 1, 0).day) {
        return null;
      }
      rest = rest.substring(m.end);
      if (rest.isEmpty) {
        return TemporalValue(year: year, month: month, day: day);
      }
      if (!kind.hasTime || (rest[0] != ' ' && rest[0] != 'T')) return null;
      separator = rest[0];
      rest = rest.substring(1);
    }
    final m = _time.firstMatch(rest);
    if (m == null) return null;
    final hour = int.parse(m[1]!);
    final minute = int.parse(m[2]!);
    final second = int.parse(m[3] ?? '0');
    if (hour > 23 || minute > 59 || second > 59) return null;
    return TemporalValue(
      year: year,
      month: month,
      day: day,
      hour: hour,
      minute: minute,
      second: second,
      fraction: m[4] ?? '',
      zone: m[5] ?? '',
      separator: separator,
    );
  }

  /// The text of a [kind] cell: `yyyy-MM-dd`, `HH:mm:ss` or both.
  String format(TemporalKind kind) {
    final date = '${_pad(year, 4)}-${_pad(month, 2)}-${_pad(day, 2)}';
    final time =
        '${_pad(hour, 2)}:${_pad(minute, 2)}:${_pad(second, 2)}$fraction$zone';
    return switch (kind) {
      TemporalKind.date => date,
      TemporalKind.time => time,
      TemporalKind.dateTime => '$date$separator$time',
    };
  }

  TemporalValue copyWith({
    int? year,
    int? month,
    int? day,
    int? hour,
    int? minute,
    int? second,
    String? fraction,
    String? zone,
  }) => TemporalValue(
    year: year ?? this.year,
    month: month ?? this.month,
    day: day ?? this.day,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    second: second ?? this.second,
    fraction: fraction ?? this.fraction,
    zone: zone ?? this.zone,
    separator: separator,
  );

  /// The current local time; with a zone, written in the local offset so
  /// the server reads the same instant whatever its session's zone.
  TemporalValue now() {
    final now = DateTime.now();
    return copyWith(
      year: now.year,
      month: now.month,
      day: now.day,
      hour: now.hour,
      minute: now.minute,
      second: now.second,
      fraction: '',
      zone: zone.isEmpty ? '' : formatOffset(now.timeZoneOffset),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TemporalValue &&
      other.year == year &&
      other.month == month &&
      other.day == day &&
      other.hour == hour &&
      other.minute == minute &&
      other.second == second &&
      other.fraction == fraction &&
      other.zone == zone &&
      other.separator == separator;

  @override
  int get hashCode => Object.hash(
    year,
    month,
    day,
    hour,
    minute,
    second,
    fraction,
    zone,
    separator,
  );

  @override
  String toString() => format(TemporalKind.dateTime);
}

/// `+03:00`, `-05:30`.
String formatOffset(Duration offset) {
  final minutes = offset.inMinutes.abs();
  return '${offset.isNegative ? '-' : '+'}'
      '${_pad(minutes ~/ 60, 2)}:${_pad(minutes % 60, 2)}';
}

String _pad(int value, int width) => value.toString().padLeft(width, '0');
