import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/features/settings/problem_report.dart';

void main() {
  const report = ProblemReport(version: '0.3.0+5', system: 'NixOS 26.05');

  test("the report fills the form's fields by their ids", () {
    final uri = const ProblemReport(
      version: '0.3.0+5',
      system: 'NixOS 26.05',
      log: 'a\nb',
    ).uri;
    expect(uri.path, '/DmitrySkibitsky/rose/issues/new');
    expect(uri.queryParameters, {
      'template': 'bug_report.yml',
      'app': 'Rosebase (database client)',
      'version': '0.3.0+5',
      'system': 'NixOS 26.05',
      'logs': 'a\nb',
    });
    expect(report.uri.queryParameters, isNot(contains('logs')));
  });

  test('a short log fits whole', () {
    expect(report.fitLog('one\ntwo\n\n'), 'one\ntwo');
  });

  test('a long log keeps its last whole lines that fit', () {
    final lines = [for (var i = 0; i < 2000; i++) 'line $i: ${'x' * 40}'];
    final fitted = report.fitLog(lines.join('\n'));
    expect(fitted, endsWith(lines.last));
    expect(lines, containsAllInOrder(fitted.split('\n')));
    expect(
      ProblemReport(
        version: '0.3.0+5',
        system: 'NixOS 26.05',
        log: fitted,
      ).uri.toString().length,
      lessThanOrEqualTo(ProblemReport.maxLength),
    );
    final oneMore =
        '${lines[lines.length - fitted.split('\n').length - 1]}'
        '\n$fitted';
    expect(
      ProblemReport(
        version: '0.3.0+5',
        system: 'NixOS 26.05',
        log: oneMore,
      ).uri.toString().length,
      greaterThan(ProblemReport.maxLength),
    );
  });

  test('a line too long to fit leaves nothing', () {
    expect(report.fitLog('x' * 10000), isEmpty);
  });
}
