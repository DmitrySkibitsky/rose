import 'dart:io';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_ui/gliding_scroll.dart';

import '../drivers/connection_profile.dart';
import '../features/editor/sql_highlight.dart';
import '../perf/frame_stats.dart';
import '../perf/scroll_benchmark.dart'
    show formatBenchmarkReport, BenchmarkPhase;

/// `--dart-define=ROSEBASE_EDITOR_BENCH=true`: measures the SQL editor on a
/// 10,000-line script (scrolling, then typing in the middle), prints the
/// report and exits.
const editorBenchRequested = bool.fromEnvironment('ROSEBASE_EDITOR_BENCH');

class EditorBenchPage extends StatefulWidget {
  const EditorBenchPage({super.key});

  @override
  State<EditorBenchPage> createState() => _EditorBenchPageState();
}

class _EditorBenchPageState extends State<EditorBenchPage> {
  static const lines = int.fromEnvironment(
    'ROSEBASE_EDITOR_LINES',
    defaultValue: 10000,
  );
  final _controller = CodeLineEditingController.fromText(_script(lines));
  // The page lives until the process exits: its controllers are not
  // disposed.
  final _scroll = CodeScrollController(
    verticalScroller: GlidingScrollController(),
    horizontalScroller: GlidingScrollController(),
  );
  final _frames = FrameStats();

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
      await _phase('typing at line 5000', () async {
        scroller.jumpTo(scroller.position.maxScrollExtent / 2);
        _controller.selection = const CodeLineSelection.collapsed(
          index: lines ~/ 2,
          offset: 0,
        );
        // About 60 characters a second, a fast typist.
        for (var i = 0; i < 300; i++) {
          _controller.replaceSelection('x');
          await Future<void>.delayed(const Duration(milliseconds: 16));
        }
      }),
    ];
    stdout.writeln(
      formatBenchmarkReport('SQL editor benchmark: $lines lines', phases),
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
          codeTheme: sqlHighlightTheme(DriverKind.postgres, context),
        ),
        indicatorBuilder: (context, editing, chunk, notifier) =>
            DefaultCodeLineNumber(controller: editing, notifier: notifier),
      ),
    );
  }
}
