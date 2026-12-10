import '../../app/branding.dart';

/// A bug report for the repository's form, filled in through its address:
/// GitHub fills a form's fields from query parameters named by their ids
/// (`.github/ISSUE_TEMPLATE/bug_report.yml`).
final class const ProblemReport({
  required final String version,
  required final String system,

  /// What of the log goes into the report; null leaves it out.
  final String? log,
}) {
  /// The longest address GitHub takes; longer ones are refused.
  static const maxLength = 8000;

  Uri get uri {
    final base = AppLink.newIssue.uri;
    return base.replace(
      queryParameters: {
        'template': 'bug_report.yml',
        'app': 'Rosebase (database client)',
        'version': version,
        'system': system,
        'logs': ?log,
      },
    );
  }

  /// The end of [log] that fits into the report's address: whole lines,
  /// dropped from the start. Empty if none fits.
  String fitLog(String log) {
    final trimmed = log.trimRight();
    // An encoded character takes at least one: no more than the address's
    // length can fit, and the first of those lines may be cut.
    final tail = trimmed.length > maxLength
        ? trimmed.substring(trimmed.length - maxLength)
        : trimmed;
    var lines = tail.split('\n');
    if (tail.length < trimmed.length) lines = lines.skip(1).toList();
    for (var i = 0; i < lines.length; i++) {
      final text = lines.sublist(i).join('\n');
      final report = ProblemReport(version: version, system: system, log: text);
      if (report.uri.toString().length <= maxLength) return text;
    }
    return '';
  }
}
