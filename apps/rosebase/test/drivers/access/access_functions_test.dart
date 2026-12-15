import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/access_functions.dart';
import 'package:rosebase/drivers/access/access_sql.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Database db;

  setUpAll(() {
    db = sqlite3.openInMemory();
    registerAccessFunctions(db);
    db.execute('''
      CREATE TABLE t (n INTEGER, s TEXT COLLATE NOCASE, d DATETIME);
      INSERT INTO t VALUES
        (1, 'Apple', '2024-01-31 00:00:00'),
        (2, NULL, '2024-02-29 12:30:00'),
        (4, 'banana', NULL),
        (5, 'cherry', '1899-12-29 06:00:00');
    ''');
  });

  tearDownAll(() => db.close());

  /// The value of Access expression [expression].
  Object? v(String expression) =>
      db.select(translateAccessSql('SELECT $expression AS v')).single['v'];

  /// The values of Access query [sql]'s first column.
  List<Object?> column(String sql) => [
    for (final row in db.select(translateAccessSql(sql))) row.values.first,
  ];

  group('operators', () {
    for (final (expression, expected) in [
      ('"a" & Null & 1.5', 'a1.5'),
      ('Null & Null', null),
      ('"a" + "b"', 'ab'),
      ('"1" + 2', 3),
      ('"a" + Null', null),
      ('7 / 2', 3.5),
      ('1 / 0', null),
      (r'7.6 \ 2', 4),
      ('-7 Mod 3', -1),
      ('2 ^ 10', 1024.0),
      ('#2024-01-31# + 1', '2024-02-01 00:00:00'),
      ('#2024-03-01# - #2024-02-01#', 29.0),
      ('#2024-03-01 12:00# - 0.5', '2024-03-01 00:00:00'),
      ('True Xor False', 1),
      ('False Imp Null', 1),
    ]) {
      test('$expression is $expected', () => expect(v(expression), expected));
    }
  });

  group('functions', () {
    for (final (expression, expected) in [
      ('IIf(Null, 1, 2)', 2),
      ('Nz(Null)', ''),
      ('Nz(Null, 0)', 0),
      ('IsNull(Null)', 1),
      ('Switch(1 > 2, "a", 2 > 1, "b")', 'b'),
      ('Choose(2, "a", "b", "c")', 'b'),
      ('Len(12345)', 5),
      (r'Left$("abcdef", 2) & Right("abcdef", 2)', 'abef'),
      ('Mid("abcdef", 2, 3) & Mid("abcdef", 5)', 'bcdef'),
      ('InStr("Hello", "L")', 3),
      ('InStr(4, "Hello", "l")', 4),
      ('InStr(1, "Hello", "L", 0)', 0),
      ('InStrRev("a.b.c", ".")', 4),
      ('Replace("aXbXc", "X", "-")', 'a-b-c'),
      ('Replace("aXbXc", "X", "-", 3)', 'b-c'),
      ('Trim("  a b  ") & "|"', 'a b|'),
      ('UCase("abc") & LCase("DEF")', 'ABCdef'),
      ('StrComp("abc", "ABC")', 0),
      ('String(3, "x") & Space(2) & "|"', 'xxx  |'),
      ('Val(" 12 34abc")', 1234),
      ('Val("3.5e2")', 350.0),
      ('Str(5)', ' 5'),
      ('CStr(0.1 + 0.2)', '0.3'),
      ('CInt(2.5) & CInt(3.5)', '24'),
      ('Round(0.125, 2) & Round(2.5)', '0.122'),
      ('Int(-2.5) & Fix(-2.5)', '-3-2'),
      ('Sgn(-3)', -1),
      ('Year(#3/15/2021#) & Month(#3/15/2021#) & Day(#3/15/2021#)', '2021315'),
      ('Hour(#13:45:10#) & Minute(#13:45:10#) & Second(#13:45:10#)', '134510'),
      ('Weekday(#2024-01-07#)', 1),
      ('Weekday(#2024-01-07#, 2)', 7),
      ('DateSerial(2024, 2, 30)', '2024-03-01 00:00:00'),
      ('DateSerial(24, 1, 1)', '2024-01-01 00:00:00'),
      ('TimeSerial(25, 0, 0)', '1899-12-31 01:00:00'),
      ('DateValue(#2024-05-06 07:08#)', '2024-05-06 00:00:00'),
      ('DateAdd("m", 1, #1/31/2024#)', '2024-02-29 00:00:00'),
      ('DateAdd("yyyy", -1, #2/29/2024#)', '2023-02-28 00:00:00'),
      ('DateAdd("h", 30, #1/1/2024#)', '2024-01-02 06:00:00'),
      ('DateDiff("d", #1/1/2024#, #3/1/2024#)', 60),
      ('DateDiff("yyyy", #12/31/2023#, #1/1/2024#)', 1),
      ('DateDiff("m", #1/31/2024#, #2/1/2024#)', 1),
      ('DateDiff("ww", #1/6/2024#, #1/7/2024#)', 1),
      ('DateDiff("h", #1/1/2024 23:59#, #1/2/2024 00:01#)', 1),
      ('DatePart("q", #8/1/2024#)', 3),
      ('DatePart("y", #2/1/2024#)', 32),
      ('DatePart("ww", #1/7/2024#)', 2),
      ('MonthName(2) & WeekdayName(1, True)', 'FebruarySun'),
      ('CDate("1/2/2024")', '2024-01-02 00:00:00'),
      ('IsDate("2/30/2024") & IsDate("2/28/2024")', '01'),
      ('IsNumeric("1.5") & IsNumeric("x")', '10'),
    ]) {
      test('$expression is $expected', () => expect(v(expression), expected));
    }

    test('Date and Now give today', () {
      final today = DateTime.now();
      final date = v('Date()')! as String;
      expect(
        date,
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')} 00:00:00',
      );
      expect((v('Now()')! as String).substring(0, 10), date.substring(0, 10));
    });
  });

  group('Format', () {
    for (final (expression, expected) in [
      ('Format(1234.5, "#,##0.00")', '1,234.50'),
      ('Format(-1234.5, "Currency")', r'($1,234.50)'),
      ('Format(0.256, "Percent")', '25.60%'),
      ('Format(5, "000")', '005'),
      ('Format(0, "0;(0);""zero""")', 'zero'),
      ('Format(12345, "0.00E+00")', '1.23E+04'),
      (
        'Format(#3/5/2024 14:07:09#, "yyyy-mm-dd hh:nn:ss")',
        '2024-03-05 14:07:09',
      ),
      (
        'Format(#3/5/2024 14:07:09#, "dddd, mmmm d, yyyy")',
        'Tuesday, March 5, 2024',
      ),
      ('Format(#3/5/2024 14:07:09#, "h:mm AM/PM")', '2:07 PM'),
      ('Format(#3/5/2024#, "Medium Date")', '05-Mar-24'),
      ('Format(#3/5/2024 14:07:09#, "General Date")', '3/5/2024 2:07:09 PM'),
      ('Format(1, "Yes/No")', 'Yes'),
      ('Format("abc", ">")', 'ABC'),
    ]) {
      test('$expression is $expected', () => expect(v(expression), expected));
    }
  });

  group('Like', () {
    for (final (pattern, expected) in [
      ('a*', ['Apple']),
      ('*an*', ['banana']),
      ('?pple', ['Apple']),
      ('[a-b]*', ['Apple', 'banana']),
      ('[!a-b]*', ['cherry']),
      ('*[aeiou]', ['Apple', 'banana']),
    ]) {
      test('$pattern matches $expected, without regard to case', () {
        expect(
          column('SELECT s FROM t WHERE s Like "$pattern" ORDER BY n'),
          expected,
        );
      });
    }

    test('# is one digit', () {
      expect(v('"a1b" Like "a#b"'), 1);
      expect(v('"axb" Like "a#b"'), 0);
    });
  });

  test('text compares without regard to case', () {
    expect(column('SELECT n FROM t WHERE s = "APPLE"'), [1]);
  });

  group('aggregates', () {
    for (final (expression, expected) in [
      ('First(s)', 'Apple'),
      ('Last(n)', 5),
      ('Var(n)', closeTo(3.3333, 1e-4)),
      ('VarP(n)', closeTo(2.5, 1e-9)),
      ('StDev(n)', closeTo(1.8257, 1e-4)),
      ('StDevP(n)', closeTo(1.5811, 1e-4)),
    ]) {
      test('$expression is $expected', () {
        expect(column('SELECT $expression FROM (SELECT * FROM t ORDER BY n)'), [
          expected,
        ]);
      });
    }
  });
}
