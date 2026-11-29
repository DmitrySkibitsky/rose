import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/features/editor/statement_marks.dart';
import 'package:wingbase/state/query_tab.dart';

StatementRun ok(int start, String sql, int ms) => StatementRun(
  start: start,
  sql: sql,
  outcome: StatementOutcome.succeeded,
  elapsed: Duration(milliseconds: ms),
);

void main() {
  test('an outcome on the first line, the time on the last', () {
    const text = 'SELECT 1;\nSELECT\n  2;\n';
    final marks = statementMarks(text, [
      ok(0, 'SELECT 1;', 37),
      ok(9, '\nSELECT\n  2;', 8),
    ]);
    expect(marks.outcomes, {
      0: StatementOutcome.succeeded,
      1: StatementOutcome.succeeded,
    });
    expect(marks.times, {
      0: const Duration(milliseconds: 37),
      2: const Duration(milliseconds: 8),
    });
  });

  test('a failure has an outcome and no time', () {
    final marks = statementMarks('SELEC 1;', [
      const StatementRun(
        start: 0,
        sql: 'SELEC 1;',
        outcome: StatementOutcome.failed,
      ),
    ]);
    expect(marks.outcomes, {0: StatementOutcome.failed});
    expect(marks.times, isEmpty);
  });

  test('an edited or moved statement loses its marks', () {
    final runs = [ok(0, 'SELECT 1;', 1), ok(10, 'SELECT 2;', 2)];
    expect(statementMarks('SELECT 1;\nSELECT 3;', runs).times.keys, [0]);
    expect(statementMarks('\nSELECT 1;\nSELECT 2;', runs).times, isEmpty);
    expect(statementMarks('SELECT 1;', runs).times.keys, [0]);
  });
}
