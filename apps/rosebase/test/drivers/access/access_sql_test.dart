import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/access_dates.dart';
import 'package:rosebase/drivers/access/access_sql.dart';
import 'package:rosebase/drivers/database_connection.dart';

void main() {
  String t(String sql) => translateAccessSql(sql);

  group('translateAccessSql', () {
    test('passes plain SQL through, keeping names as written', () {
      expect(
        t('SELECT a, t.b FROM t WHERE a = 1 ORDER BY b DESC;'),
        'SELECT a, t.b FROM t WHERE (a = 1) ORDER BY b DESC',
      );
    });

    test('quotes bracketed names and reads ! as a member', () {
      expect(
        t('SELECT [Order Date], [My Table]![Col] FROM [My Table]'),
        'SELECT "Order Date", "My Table"."Col" FROM "My Table"',
      );
    });

    test('double quotes make a string, as in Access', () {
      expect(t('SELECT "it\'s ""x"""'), "SELECT 'it''s \"x\"'");
    });

    test('a date literal becomes the text the copy holds dates in', () {
      expect(
        t('SELECT * FROM t WHERE d >= #1/31/2024# AND d < #2024-02-01 13:05#'),
        "SELECT * FROM t WHERE ((d >= '2024-01-31 00:00:00') "
        "AND (d < '2024-02-01 13:05:00'))",
      );
    });

    test('& joins below + and above comparisons, as Access ranks them', () {
      expect(
        t('SELECT a + b & c = d'),
        'SELECT (acc_op_concat(acc_op_add(a, b), c) = d)',
      );
    });

    test('arithmetic keeps Access precedence', () {
      expect(
        t(r'SELECT -2 ^ 2, 7 \ 2 * 3, 7 Mod 3 + 1'),
        'SELECT (- acc_op_power(2, 2)), acc_op_intdiv(7, (2 * 3)), '
        'acc_op_add(acc_op_mod(7, 3), 1)',
      );
    });

    test('Not, And and Or nest as written', () {
      expect(
        t('SELECT * FROM t WHERE NOT a = 1 OR b Is Not Null AND c Like "x*"'),
        'SELECT * FROM t WHERE ((NOT (a = 1)) OR ((b IS NOT NULL) '
        "AND (c LIKE 'x*')))",
      );
    });

    test('Between, In and Exists take their operands', () {
      expect(
        t(
          'SELECT * FROM t WHERE a Not Between 1 And 2 And b In (1, 2) '
          'And Exists (SELECT 1 FROM u)',
        ),
        'SELECT * FROM t WHERE (((a NOT BETWEEN 1 AND 2) AND (b IN (1, 2))) '
        'AND EXISTS (SELECT 1 FROM u))',
      );
    });

    test("Access' functions run as theirs, others as SQLite's", () {
      expect(
        t(r'SELECT IIf(Nz(a) = "", Left$(b, 2), Count(*)), substr(c, 1)'),
        "SELECT acc_iif((acc_nz(a) = ''), acc_left(b, 2), Count(*)), "
        'substr(c, 1)',
      );
    });

    test('True and False are the 1 and 0 of Yes/No columns', () {
      expect(
        t('SELECT * FROM t WHERE f = True'),
        'SELECT * FROM t WHERE (f = 1)',
      );
    });

    test('TOP becomes a LIMIT at the end of its query', () {
      expect(
        t('SELECT TOP 5 * FROM (SELECT DISTINCTROW TOP 2 a FROM t) ORDER BY a'),
        'SELECT * FROM (SELECT a FROM t LIMIT 2) ORDER BY a LIMIT 5',
      );
    });

    test('joins in parentheses stay as Access nests them', () {
      expect(
        t(
          'SELECT * FROM (a INNER JOIN b ON a.x = b.x) LEFT JOIN c ON b.y = c.y',
        ),
        'SELECT * FROM (a INNER JOIN b ON (a.x = b.x)) LEFT JOIN c ON (b.y = c.y)',
      );
    });

    test('an UPDATE assigns its columns without their table', () {
      expect(
        t('UPDATE [My T] SET [My T].[A] = "x" & B, C = C + 1 WHERE D = 2'),
        'UPDATE "My T" SET "A" = acc_op_concat(\'x\', B), '
        'C = acc_op_add(C, 1) WHERE (D = 2)',
      );
    });

    test('an alias is quoted, a keyword such as join too', () {
      expect(
        t('SELECT a AS join, b AS [My B] FROM t AS x'),
        'SELECT a AS "join", b AS "My B" FROM t AS "x"',
      );
    });

    test('Yes and No are True and False', () {
      expect(
        t('SELECT * FROM t WHERE a = Yes OR b = No'),
        'SELECT * FROM t WHERE ((a = 1) OR (b = 0))',
      );
    });

    test('a domain function and a reference to a form become functions', () {
      expect(
        t('SELECT DLookUp("[B]", "My T", "[A] = 1"), Forms![Main]!City'),
        "SELECT acc_dlookup('[B]', 'My T', '[A] = 1'), "
        "acc_form('Main', 'City')",
      );
    });

    test('declared parameters are read, the declaration dropped', () {
      expect(
        t(
          'PARAMETERS [Which year] Short, [Forms]![F]![C] Text (255); '
          'SELECT a FROM t WHERE y = [Which year] AND c = [Forms]![F]![C]',
        ),
        "SELECT a FROM t WHERE ((y = acc_param('Which year')) AND "
        "(c = acc_form('F', 'C')))",
      );
    });

    test('TOP n PERCENT takes that part of the rows, rounded up', () {
      expect(
        t('SELECT TOP 25 PERCENT a FROM t ORDER BY a'),
        'SELECT a FROM t ORDER BY a LIMIT (SELECT CAST(COUNT(*) * 25 / 100.0 '
        'AS INTEGER) + (COUNT(*) * 25 / 100.0 > CAST(COUNT(*) * 25 / 100.0 '
        'AS INTEGER)) FROM (SELECT a FROM t ORDER BY a))',
      );
    });

    test('a crosstab query is built from its pivot values', () {
      final crosstab = parseCrosstab(
        'TRANSFORM Sum([Points]) AS Total SELECT Team FROM Results '
        "WHERE Year = 2024 GROUP BY Team PIVOT Place IN ('1st', '2nd');",
      )!;
      expect(crosstab.listed, ["'1st'", "'2nd'"]);
      expect(
        crosstab.valuesQuery,
        'SELECT DISTINCT (Place) AS [pivot] FROM Results WHERE Year = 2024 '
        'ORDER BY 1',
      );
      expect(
        crosstab.query(['"x"', 'Null'], ['x', '<>']),
        'SELECT Team, Sum(IIf((Place) = "x", [Points], Null)) AS [x], '
        'Sum(IIf((Place) Is Null, [Points], Null)) AS [<>] '
        'FROM Results WHERE Year = 2024 GROUP BY Team',
      );
      expect(parseCrosstab('SELECT 1'), isNull);
    });

    test('a later column may use an earlier alias, as in Access', () {
      expect(
        t('SELECT a + 1 AS b, [b] * 2 AS c FROM t WHERE b > 0 ORDER BY c'),
        'SELECT acc_op_add(a, 1) AS "b", ((acc_op_add(a, 1)) * 2) AS "c" '
        'FROM t WHERE (b > 0) ORDER BY c',
      );
    });

    test('a column named as an SQLite keyword is quoted after a dot', () {
      expect(
        t('SELECT Units.Order FROM Units'),
        'SELECT Units."Order" FROM Units',
      );
    });

    test('a crosstab query in parentheses is expanded where it is', () {
      expect(
        expandCrosstabs(
          'SELECT * FROM (TRANSFORM Count(*) SELECT a FROM t GROUP BY a '
          'PIVOT b) AS x',
          (c) => 'SELECT ${c.function}',
        ),
        'SELECT * FROM (SELECT Count) AS x',
      );
    });

    test('WITH OWNERACCESS OPTION is dropped', () {
      expect(t('SELECT a FROM t WITH OWNERACCESS OPTION;'), 'SELECT a FROM t');
    });

    test('a CASE expression keeps its parts', () {
      expect(
        t("SELECT CASE WHEN a = 1 THEN 'x' ELSE 'y' END & 'z'"),
        "SELECT acc_op_concat(CASE WHEN (a = 1) THEN 'x' ELSE 'y' END, 'z')",
      );
    });

    for (final (sql, message, offset) in [
      // A crosstab query is built by the copy, which reads its pivot.
      ('TRANSFORM Count(a) SELECT b FROM t PIVOT c', 'Crosstab queries', 0),
      ('SELECT a FROM t IN "other.mdb"', 'Tables in other databases', 16),
    ]) {
      test('refuses ${message.toLowerCase()} where they start', () {
        expect(
          () => t(sql),
          throwsA(
            isA<SqlException>()
                .having((e) => e.message, 'message', startsWith(message))
                .having((e) => e.offset, 'offset', offset),
          ),
        );
      });
    }

    test('an unterminated string or date says where it starts', () {
      expect(
        () => t("SELECT 'abc"),
        throwsA(isA<SqlException>().having((e) => e.offset, 'offset', 7)),
      );
      expect(
        () => t('SELECT #13/45/2020#'),
        throwsA(
          isA<SqlException>()
              .having((e) => e.message, 'message', 'Not a date: #13/45/2020#')
              .having((e) => e.offset, 'offset', 7),
        ),
      );
    });
  });

  group('action queries', () {
    test('an UPDATE of joined tables finds its rows by a SELECT', () {
      expect(
        t(
          'UPDATE Heats INNER JOIN CompEvents AS c ON Heats.Heat = c.Heat '
          'SET c.Points = [Place] * 2, c.Memo = "x" WHERE Heats.Status = 3;',
        ),
        'UPDATE "CompEvents" SET "Points" = "__j"."__v0", "Memo" = "__j"."__v1" '
        'FROM (SELECT "c".rowid AS "__rid", (("Place" * 2)) '
        'AS "__v0", (\'x\') AS "__v1" FROM Heats INNER JOIN CompEvents AS "c" '
        'ON (Heats.Heat = c.Heat) WHERE (Heats.Status = 3)) AS "__j" '
        'WHERE "CompEvents".rowid = "__j"."__rid"',
      );
    });

    test('an UPDATE of joined tables names the table it sets', () {
      expect(
        () => t('UPDATE a INNER JOIN b ON a.x = b.x SET y = 1'),
        throwsA(isA<SqlException>()),
      );
      expect(
        () => t('UPDATE a INNER JOIN b ON a.x = b.x SET a.y = 1, b.y = 2'),
        throwsA(isA<SqlException>()),
      );
    });

    test('a DELETE drops the list of what it deletes', () {
      expect(
        t(
          'DELETE Table1.col1, Table1.col2 FROM Table1 '
          'WHERE (((Table1.col1)>"blah"));',
        ),
        "DELETE FROM Table1 WHERE ((((Table1.col1) > 'blah')))",
      );
      expect(t('DELETE * FROM t'), 'DELETE FROM t');
    });

    test('a DELETE from joined tables deletes the rows its SELECT finds', () {
      expect(
        t(
          'DELETE CompEvents.* FROM CompEvents INNER JOIN Events '
          'ON CompEvents.E_Code = Events.E_Code WHERE Events.Sex = "M"',
        ),
        'DELETE FROM "CompEvents" WHERE rowid IN (SELECT "CompEvents".rowid '
        'FROM CompEvents INNER JOIN Events ON '
        "(CompEvents.E_Code = Events.E_Code) WHERE (Events.Sex = 'M'))",
      );
    });

    test('an UPDATE of one table is translated as it is', () {
      expect(
        t('UPDATE Competitors SET Competitors.Age = Val([Age]) + 1'),
        'UPDATE Competitors SET Age = acc_op_add(acc_val("Age"), 1)',
      );
    });
  });

  group('parseAccessDate', () {
    for (final (text, expected) in [
      ('12/31/1999', '1999-12-31 00:00:00'),
      ('2024-02-29', '2024-02-29 00:00:00'),
      ('1/2/24', '2024-01-02 00:00:00'),
      ('1/2/45', '1945-01-02 00:00:00'),
      ('15-Mar-2021', '2021-03-15 00:00:00'),
      ('March 15, 2021', '2021-03-15 00:00:00'),
      ('3/15/2021 1:05:09 PM', '2021-03-15 13:05:09'),
      ('3/15/2021 12:00 AM', '2021-03-15 00:00:00'),
      ('17:30', '1899-12-30 17:30:00'),
      ('2024-01-02 03:04:05.5', '2024-01-02 03:04:05.500'),
    ]) {
      test('reads $text', () {
        expect(formatAccessDate(parseAccessDate(text)!), expected);
      });
    }

    for (final text in ['2/30/2024', '13/1/2024', 'soon', '25:00', '']) {
      test('refuses "$text"', () => expect(parseAccessDate(text), isNull));
    }
  });
}
