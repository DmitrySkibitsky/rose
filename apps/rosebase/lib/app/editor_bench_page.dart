import 'dart:io';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_ui/rose_ui.dart';

import '../features/editor/sql_completion.dart';
import '../features/editor/sql_editor.dart';
import '../features/editor/sql_highlight.dart';
import '../perf/frame_stats.dart';
import '../perf/scroll_benchmark.dart'
    show formatBenchmarkReport, BenchmarkPhase;

/// `--dart-define=ROSEBASE_EDITOR_BENCH=true`: measures the SQL editor on a
/// 10,000-line script (`ROSEBASE_EDITOR_LINES` for another size): scrolling,
/// then typing in the middle with completion worked out for each key,
/// prints the report and exits.
const editorBenchRequested = bool.fromEnvironment('ROSEBASE_EDITOR_BENCH');

class const EditorBenchPage({super.key}) extends StatefulWidget {
  @override
  State<EditorBenchPage> createState() => _EditorBenchPageState();
}

class _EditorBenchPageState() extends State<EditorBenchPage> {
  static const lines = int.fromEnvironment(
    'ROSEBASE_EDITOR_LINES',
    defaultValue: 10000,
  );

  /// `ROSEBASE_EDITOR_LONG=true`: a dump's INSERT statements of about
  /// 1,500 characters a line, wrapped, over the 4 MB the editor's own
  /// highlighting takes from 3,000 lines on.
  static const long = bool.fromEnvironment('ROSEBASE_EDITOR_LONG');

  late final SqlLineHighlighter _highlighter = SqlLineHighlighter(
    .postgres,
    repaint: () => _controller.forceRepaint(),
  );
  late final CodeLineEditingController _controller = CodeLineEditingController(
    codeLines: CodeLines.fromText(long ? _dump(lines) : _script(lines)),
    spanBuilder: _highlighter.build,
  );
  // The page lives until the process exits: its controllers are not
  // disposed.
  final _scroll = CodeScrollController(
    verticalScroller: GlidingScrollController(),
    horizontalScroller: GlidingScrollController(),
  );
  final _frames = FrameStats();

  /// What working out completion took for each key typed, in microseconds.
  final _completion = <int>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  static String _script(int lines) {
    final rnd = Random(7);
    const tables = ['orders', 'customers', 'products', 'order_items'];
    return List.generate(lines, (i) {
      final t = tables[i % tables.length];
      return switch (i % 5) {
        0 => '-- report ${i ~/ 5}: totals per day',
        1 => "SELECT id, name, created_at FROM $t WHERE status = 'paid'",
        2 => '  AND total > ${rnd.nextInt(1000)} ORDER BY created_at DESC;',
        3 =>
          'UPDATE $t SET note = \'checked\' WHERE id = ${rnd.nextInt(99999)};',
        _ =>
          'INSERT INTO $t (id, total) VALUES (${rnd.nextInt(99999)}, ${rnd.nextDouble()});',
      };
    }).join('\n');
  }

  static String _dump(int lines) {
    final columns = List.generate(40, (i) => 'column_$i').join(',');
    return List.generate(lines, (i) {
      final values = List.generate(
        40,
        (c) => c % 4 == 0 ? 'NULL' : "'value $i of column $c'",
      ).join(',');
      return 'INSERT INTO mytable($columns) VALUES ($values);';
    }).join('\n');
  }

  Future<BenchmarkPhase> _phase(
    String name,
    Future<void> Function() body,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _frames.startRecording();
    await body();
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return BenchmarkPhase(name, FrameSummary(_frames.stopRecording()), 0, 0);
  }

  Future<void> _run() async {
    // Let highlighting of the whole script finish first.
    await Future<void>.delayed(const Duration(seconds: 3));
    final scroller = _scroll.verticalScroller;
    final phases = [
      await _phase('scroll, whole script', () async {
        await scroller.animateTo(
          scroller.position.maxScrollExtent,
          duration: const Duration(seconds: 6),
          curve: Curves.linear,
        );
      }),
      // A drag of the scrollbar: a screen of new lines at every frame.
      await _phase('drag, whole script', () async {
        scroller.jumpTo(0);
        await Future<void>.delayed(const Duration(milliseconds: 400));
        await scroller.animateTo(
          scroller.position.maxScrollExtent,
          duration: const Duration(seconds: 2),
          curve: Curves.linear,
        );
      }),
      // Back up: lines above the first in view are laid out again.
      await _phase('drag up, whole script', () async {
        await scroller.animateTo(
          0,
          duration: const Duration(seconds: 2),
          curve: Curves.linear,
        );
      }),
      await _phase('typing at line ${lines ~/ 2}', () async {
        scroller.jumpTo(scroller.position.maxScrollExtent / 2);
        _controller.selection = const CodeLineSelection.collapsed(
          index: lines ~/ 2,
          offset: 0,
        );
        // About 60 characters a second, a fast typist.
        for (var i = 0; i < 300; i++) {
          _controller.replaceSelection('x');
          final watch = Stopwatch()..start();
          final (:sql, :caret) = statementAtCaret(
            _controller.codeLines,
            _controller.selection,
            .postgres,
          );
          suggest(
            statement: sql,
            caret: caret,
            source: const _BenchSchema(),
            keywords: sqlKeywords,
          );
          _completion.add(watch.elapsedMicroseconds);
          await Future<void>.delayed(const Duration(milliseconds: 16));
        }
      }),
    ];
    _completion.sort();
    String at(double p) =>
        (_completion[((_completion.length - 1) * p).round()] / 1000)
            .toStringAsFixed(2);
    stdout
      ..writeln(
        formatBenchmarkReport('SQL editor benchmark: $lines lines', phases),
      )
      ..writeln(
        'completion per key (ms): median ${at(0.5)}, p90 ${at(0.9)}, '
        'max ${at(1)}',
      );
    await stdout.flush();
    exit(0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CodeEditor(
        controller: _controller,
        scrollController: _scroll,
        style: CodeEditorStyle(
          fontSize: 14,
          fontFamily: 'monospace',
          codeTheme: sqlHighlightTheme(.postgres, context),
        ),
        indicatorBuilder: (context, editing, chunk, notifier) =>
            DefaultCodeLineNumber(controller: editing, notifier: notifier),
      ),
    );
  }
}

/// The tables of the benchmark's script, for completion.
class const _BenchSchema() implements CompletionSource {
  @override
  List<String> get tables => const [
    'orders',
    'customers',
    'products',
    'order_items',
  ];

  @override
  List<String> get schemas => const [];

  @override
  List<String>? tablesIn(String schema) => null;

  @override
  List<({String name, String type})>? columnsOf(String table) => const [
    (name: 'id', type: 'integer'),
    (name: 'total', type: 'numeric'),
  ];
}
