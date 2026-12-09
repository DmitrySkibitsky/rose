import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';

import '../../state/query_tab.dart';

/// What the editor shows of the statements a console ran, by code line
/// (from 0): an outcome beside a statement's first line, its time after its
/// last.
typedef StatementMarks = ({
  Map<int, StatementOutcome> outcomes,
  Map<int, Duration> times,
});

const StatementMarks noStatementMarks = (outcomes: {}, times: {});

/// The marks of [runs] (sorted by start) whose text is still in place in
/// [text]: an edited statement loses its marks. Leading and trailing
/// whitespace of a statement's range does not count as its lines.
StatementMarks statementMarks(String text, List<StatementRun> runs) {
  if (runs.isEmpty) return noStatementMarks;
  final outcomes = <int, StatementOutcome>{};
  final times = <int, Duration>{};
  var line = 0;
  var at = 0;
  // Offsets come in ascending order, so the newlines are counted once.
  int lineAt(int offset) {
    for (; at < offset; at++) {
      if (text.codeUnitAt(at) == 0x0A) line++;
    }
    return line;
  }

  for (final run in runs) {
    if (run.end > text.length ||
        text.substring(run.start, run.end) != run.sql) {
      continue;
    }
    final body = run.sql.trim();
    if (body.isEmpty) continue;
    final first = run.start + run.sql.indexOf(body);
    if (first < at) continue;
    outcomes[lineAt(first)] = run.outcome;
    final last = lineAt(first + body.length - 1);
    if (run.elapsed case final elapsed?) times[last] = elapsed;
  }
  return (outcomes: outcomes, times: times);
}

/// [statementMarks] of an editor's text, computed again only when the text
/// or the runs change.
class StatementMarksNotifier extends ChangeNotifier {
  StatementMarksNotifier(this.controller) {
    controller.addListener(_textChanged);
  }

  final CodeLineEditingController controller;

  List<StatementRun> _runs = const [];
  Object? _codeLines;
  StatementMarks? _marks;

  set runs(List<StatementRun> runs) {
    if (identical(runs, _runs)) return;
    _runs = runs;
    _invalidate();
  }

  StatementMarks get marks =>
      _marks ??= statementMarks(_runs.isEmpty ? '' : controller.text, _runs);

  void _textChanged() {
    // The controller also notifies for the caret and the selection.
    if (identical(controller.codeLines, _codeLines)) return;
    _codeLines = controller.codeLines;
    if (_runs.isNotEmpty) _invalidate();
  }

  void _invalidate() {
    _marks = null;
    notifyListeners();
  }

  @override
  void dispose() {
    controller.removeListener(_textChanged);
    super.dispose();
  }
}

/// The editor's visible lines, as its line-number column gets them, for
/// painters outside that column.
class EditorLines extends ChangeNotifier {
  CodeIndicatorValueNotifier? _source;

  /// Taken from the editor's indicator builder on every build.
  set source(CodeIndicatorValueNotifier source) {
    if (identical(source, _source)) return;
    _source?.removeListener(notifyListeners);
    _source = source..addListener(notifyListeners);
    notifyListeners();
  }

  /// Lines with their offsets in the text field, scrolling applied.
  List<CodeLineRenderParagraph> get paragraphs =>
      _source?.value?.paragraphs ?? const [];

  @override
  void dispose() {
    _source?.removeListener(notifyListeners);
    super.dispose();
  }
}

/// A statement's outcome, centred in its column beside the line numbers,
/// on the statement's first line.
class OutcomePainter extends CustomPainter {
  OutcomePainter({
    required this.lines,
    required this.marks,
    required this.succeeded,
    required this.failed,
    required this.iconSize,
  }) : super(repaint: Listenable.merge([lines, marks]));

  final CodeIndicatorValueNotifier lines;
  final StatementMarksNotifier marks;
  final Color succeeded;
  final Color failed;

  /// In logical pixels.
  final double iconSize;

  @override
  void paint(Canvas canvas, Size size) {
    final outcomes = marks.marks.outcomes;
    if (outcomes.isEmpty) return;
    canvas.clipRect(Offset.zero & size);
    for (final p
        in lines.value?.paragraphs ?? const <CodeLineRenderParagraph>[]) {
      final outcome = outcomes[p.index];
      if (outcome == null) continue;
      final (icon, color) = switch (outcome) {
        StatementOutcome.succeeded => (Icons.check, succeeded),
        StatementOutcome.failed => (Icons.close, failed),
      };
      final painter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            fontFamily: icon.fontFamily,
            package: icon.fontPackage,
            fontSize: iconSize,
            height: 1,
            color: color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(
          (size.width - painter.width) / 2,
          p.top + (p.preferredLineHeight - painter.height) / 2,
        ),
      );
      painter.dispose();
    }
  }

  @override
  bool shouldRepaint(OutcomePainter old) =>
      old.lines != lines ||
      old.marks != marks ||
      old.succeeded != succeeded ||
      old.failed != failed ||
      old.iconSize != iconSize;
}

/// A statement's time after the text of its last line, over the editor.
/// The text field starts where [gutter] ends.
class StatementTimePainter extends CustomPainter {
  StatementTimePainter({
    required this.lines,
    required this.marks,
    required this.gutter,
    required this.style,
    required this.label,
  }) : super(repaint: Listenable.merge([lines, marks]));

  final EditorLines lines;
  final StatementMarksNotifier marks;
  final GlobalKey gutter;
  final TextStyle style;
  final String Function(Duration elapsed) label;

  /// Between the end of the text and the time, in logical pixels.
  static const gap = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    final times = marks.marks.times;
    final left = gutter.currentContext?.size?.width;
    if (times.isEmpty || left == null) return;
    canvas.clipRect(Rect.fromLTRB(left, 0, size.width, size.height));
    for (final p in lines.paragraphs) {
      final elapsed = times[p.index];
      if (elapsed == null) continue;
      final end =
          p.paragraph.getOffset(TextPosition(offset: p.paragraph.length)) ??
          Offset.zero;
      final painter = TextPainter(
        text: TextSpan(text: label(elapsed), style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(left + p.offset.dx + end.dx + gap, p.top + end.dy),
      );
      painter.dispose();
    }
  }

  @override
  bool shouldRepaint(StatementTimePainter old) =>
      old.lines != lines ||
      old.marks != marks ||
      old.gutter != gutter ||
      old.style != style;
}
