import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/core/temporal.dart';

void main() {
  group('TemporalKind.ofDeclaredType', () {
    test('reads the types of every driver', () {
      const kinds = {
        'date': TemporalKind.date,
        'DATE': TemporalKind.date,
        'time without time zone': TemporalKind.time,
        'time(3) with time zone': TemporalKind.time,
        'timetz': TemporalKind.time,
        'time': TemporalKind.time,
        'timestamp without time zone': TemporalKind.dateTime,
        'timestamp(6) with time zone': TemporalKind.dateTime,
        'datetime(6)': TemporalKind.dateTime,
        'DATETIME': TemporalKind.dateTime,
        'timestamp': TemporalKind.dateTime,
      };
      for (final MapEntry(:key, :value) in kinds.entries) {
        expect(TemporalKind.ofDeclaredType(key), value, reason: key);
      }
    });

    test('other types and arrays of dates are none', () {
      for (final type in [
        '',
        'text',
        'interval',
        'year(4)',
        'date[]',
        'timestamp without time zone[]',
        'varchar(10)',
      ]) {
        expect(TemporalKind.ofDeclaredType(type), isNull, reason: type);
      }
    });
  });

  group('TemporalValue', () {
    test('keeps fractional seconds, the zone and the separator', () {
      const text = '2024-02-29T23:59:58.123456+05:30';
      final value = TemporalValue.parse(text, TemporalKind.dateTime)!;
      expect(value.date, DateTime(2024, 2, 29));
      expect((value.hour, value.minute, value.second), (23, 59, 58));
      expect(value.format(TemporalKind.dateTime), text);
      expect(
        value.copyWith(day: 1).format(TemporalKind.dateTime),
        '2024-02-01T23:59:58.123456+05:30',
      );
    });

    test('reads a date, a time and a date without its time', () {
      expect(
        TemporalValue.parse('2024-01-02', TemporalKind.date)?.date,
        DateTime(2024, 1, 2),
      );
      expect(
        TemporalValue.parse(
          '07:05',
          TemporalKind.time,
        )?.format(TemporalKind.time),
        '07:05:00',
      );
      expect(
        TemporalValue.parse('12:00:00+03', TemporalKind.time)?.zone,
        '+03',
      );
      expect(
        TemporalValue.parse(
          '2024-01-02',
          TemporalKind.dateTime,
        )?.format(TemporalKind.dateTime),
        '2024-01-02 00:00:00',
      );
    });

    test('impossible values and other text are none', () {
      for (final (text, kind) in [
        ('', TemporalKind.date),
        ('2023-02-29', TemporalKind.date),
        ('0000-00-00', TemporalKind.date),
        ('2024-01-02 BC', TemporalKind.date),
        ('2024-01-02 10:00', TemporalKind.date),
        ('infinity', TemporalKind.dateTime),
        ('2024-01-02 24:00:00', TemporalKind.dateTime),
        ('838:59:59', TemporalKind.time),
        ('-01:00:00', TemporalKind.time),
        ('12:00:00 Europe/Paris', TemporalKind.time),
      ]) {
        expect(TemporalValue.parse(text, kind), isNull, reason: text);
      }
    });

    test('now keeps a zone in the local offset, and the separator', () {
      final zoned = TemporalValue.parse(
        '2024-01-02T03:04:05.5+00',
        TemporalKind.dateTime,
      )!.now();
      expect(zoned.zone, formatOffset(DateTime.now().timeZoneOffset));
      expect(zoned.fraction, '');
      expect(zoned.separator, 'T');
      expect(const TemporalValue().now().zone, '');
    });

    test('offsets are written with hours and minutes', () {
      expect(formatOffset(const Duration(hours: 3)), '+03:00');
      expect(formatOffset(const Duration(hours: -5, minutes: -30)), '-05:30');
    });
  });
}
