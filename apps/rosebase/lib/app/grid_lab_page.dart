import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/gliding_scroll.dart';

import '../core/chunked_table.dart';
import '../core/columnar_table.dart';
import '../core/synthetic_table.dart';
import '../core/table_data.dart';
import '../features/results/result_side_panel.dart';
import '../grid/column_fitting.dart';
import '../grid/data_grid.dart';
import '../grid/grid_paint_stats.dart';
import '../grid/grid_style.dart';
import '../perf/frame_stats.dart';
import '../perf/perf_overlay.dart';
import '../perf/scroll_benchmark.dart';
import 'branding.dart';

/// Size of a synthetic data set.
class DatasetPreset {
  const DatasetPreset(this.rows, this.columns, {this.streamed = false});

  final int rows;
  final int columns;

  /// Rows arrive in chunks while the grid is already shown, like a query
  /// result being fetched.
  final bool streamed;

  String get label =>
      '${_compact(rows)} × ${_compact(columns)}${streamed ? ', streamed' : ''}';

  static String _compact(int n) => n >= 1000000 && n % 1000000 == 0
      ? '${n ~/ 1000000}M'
      : n >= 1000 && n % 1000 == 0
      ? '${n ~/ 1000}k'
      : '$n';
}

const presets = [
  DatasetPreset(10000, 300),
  DatasetPreset(100000, 300),
  DatasetPreset(1000000, 50),
  DatasetPreset(50000, 1000),
  DatasetPreset(1000000, 50, streamed: true),
];

/// Start-up options passed with `--dart-define`.
///
/// - `ROSEBASE_LAB=true` opens the lab instead of the query console.
/// - `ROSEBASE_PRESET=<index>` selects a preset.
/// - `ROSEBASE_TEXT=atlas|paragraph` selects the text renderer.
/// - `ROSEBASE_SCREENSHOT=<path>.png` saves the grid at the top and at a
///   fractional scroll offset (`<path>-scrolled.png`), then exits.
/// - `ROSEBASE_AUTOBENCH=true` runs the benchmark after loading, prints the
///   report to stdout and exits.
const _presetIndex = int.fromEnvironment('ROSEBASE_PRESET', defaultValue: 1);
const _textModeName = String.fromEnvironment('ROSEBASE_TEXT');
const _screenshotPath = String.fromEnvironment('ROSEBASE_SCREENSHOT');
const _autoBench = bool.fromEnvironment('ROSEBASE_AUTOBENCH');

/// Whether the app should open the grid lab instead of the query console:
/// `ROSEBASE_LAB=true`, or any of the lab's own start-up options.
const gridLabRequested =
    bool.fromEnvironment('ROSEBASE_LAB') || _autoBench || _screenshotPath != '';

/// Playground for the data grid: synthetic data, live stats, benchmark.
class GridLabPage extends StatefulWidget {
  const GridLabPage({super.key});

  @override
  State<GridLabPage> createState() => _GridLabPageState();
}

class _GridLabPageState extends State<GridLabPage> {
  final FrameStats _frameStats = FrameStats();
  final GridPaintStats _paintStats = GridPaintStats();
  final ScrollController _vertical = GlidingScrollController();
  final ScrollController _horizontal = GlidingScrollController();
  final GlobalKey _gridKey = GlobalKey();

  GridTextMode _textMode = GridTextMode.values.firstWhere(
    (m) => m.name == _textModeName,
    orElse: () => GridTextMode.atlas,
  );
  DatasetPreset _preset = presets[_presetIndex.clamp(0, presets.length - 1)];
  TableData? _table;
  StreamSubscription<ColumnarTable>? _stream;
  Duration? _generationTime;
  GridSelection? _selected;
  bool _benchmarkRunning = false;
  bool _showOverlay = true;
  bool _showValue = false;
  SidePanelTab _sideTab = SidePanelTab.record;
  final GlobalKey<DataGridState> _dataGrid = GlobalKey();

  void _toggleValue() => setState(() => _showValue = !_showValue);

  @override
  void initState() {
    super.initState();
    unawaited(
      _load(_preset).then((_) {
        if (_autoBench || _screenshotPath.isNotEmpty) {
          unawaited(_runStartupTasks());
        }
      }),
    );
  }

  @override
  void dispose() {
    unawaited(_stream?.cancel());
    _frameStats.dispose();
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  Future<void> _load(DatasetPreset preset) async {
    await _stream?.cancel();
    _stream = null;
    setState(() {
      _preset = preset;
      _selected = null;
      _generationTime = null;
      // Let the previous table be collected first. A streamed table keeps
      // the old one on screen until its first chunk arrives.
      if (!preset.streamed) _table = null;
    });
    final stopwatch = Stopwatch()..start();
    if (preset.streamed) return _loadStreamed(preset, stopwatch);
    final table = await generateSyntheticTable(
      rows: preset.rows,
      columns: preset.columns,
    );
    if (!mounted || preset != _preset) return;
    setState(() {
      _table = table;
      _generationTime = stopwatch.elapsed;
    });
  }

  Future<void> _loadStreamed(DatasetPreset preset, Stopwatch stopwatch) {
    final done = Completer<void>();
    ChunkedTable? table;
    _stream = streamSyntheticTable(rows: preset.rows, columns: preset.columns)
        .listen(
          (chunk) {
            final t = table ??= ChunkedTable(chunk.columns);
            t.append(chunk);
            setState(() => _table = t);
          },
          onDone: () {
            table?.complete();
            if (mounted) setState(() => _generationTime = stopwatch.elapsed);
            done.complete();
          },
        );
    return done.future;
  }

  Future<String> _benchmark() async {
    setState(() => _benchmarkRunning = true);
    try {
      final phases = await ScrollBenchmark(
        vertical: _vertical,
        horizontal: _horizontal,
        frames: _frameStats,
        paint: _paintStats,
        reload: _preset.streamed ? () => _load(_preset) : null,
      ).run();
      final table = _table!;
      return formatBenchmarkReport(
        'Rosebase grid benchmark: ${_preset.label} '
        '(${(_cellCount(table) / 1e6).toStringAsFixed(1)}M cells, '
        '${_mb(_sizeInBytes(table))}), text: ${_textMode.name}',
        phases,
      );
    } finally {
      if (mounted) setState(() => _benchmarkRunning = false);
    }
  }

  void _showCopied(TsvCopy copy) {
    final size = '${copy.rows} × ${copy.columns}';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          copy.truncated
              ? 'Copied the first $size cells of ${copy.requestedRows} rows: '
                    'the selection is larger than the copy limit'
              : 'Copied $size cells',
        ),
      ),
    );
  }

  Future<void> _runStartupTasks() async {
    // Give the window time to appear and settle.
    await Future<void>.delayed(const Duration(seconds: 2));
    while (!_vertical.hasClients) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (_screenshotPath.isNotEmpty) {
      await _saveScreenshot(_screenshotPath);
      _vertical.jumpTo(1234.5);
      _horizontal.jumpTo(777.25);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await _saveScreenshot(
        _screenshotPath.replaceFirst('.png', '-scrolled.png'),
      );
    }
    if (_autoBench) {
      final report = await _benchmark();
      stdout.writeln(report);
    }
    await stdout.flush();
    exit(0);
  }

  Future<void> _saveScreenshot(String path) async {
    final boundary =
        _gridKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    await File(path).writeAsBytes(png!.buffer.asUint8List());
    stdout.writeln('screenshot: $path');
  }

  Future<void> _runInteractiveBenchmark() async {
    final report = await _benchmark();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Benchmark'),
        content: SelectableText(
          report,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final table = _table;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Toolbar(
            preset: _preset,
            onPresetChanged: _benchmarkRunning ? null : _load,
            onBenchmark: table == null || _benchmarkRunning
                ? null
                : _runInteractiveBenchmark,
            benchmarkRunning: _benchmarkRunning,
            textMode: _textMode,
            onTextModeChanged: (m) => setState(() => _textMode = m),
            showOverlay: _showOverlay,
            onOverlayChanged: (v) => setState(() => _showOverlay = v),
            showValue: _showValue,
            onToggleValue: _toggleValue,
          ),
          const Divider(height: 1),
          Expanded(
            child: table == null
                ? const Center(child: CircularProgressIndicator())
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: RepaintBoundary(
                                key: _gridKey,
                                child: DataGrid(
                                  key: _dataGrid,
                                  data: table,
                                  textMode: _textMode,
                                  verticalController: _vertical,
                                  horizontalController: _horizontal,
                                  stats: _paintStats,
                                  onCopy: _showCopied,
                                  onOpenValue: _toggleValue,
                                  onSelectionChanged: (cell) =>
                                      setState(() => _selected = cell),
                                ),
                              ),
                            ),
                            if (_showOverlay)
                              Positioned(
                                right: 20,
                                bottom: 20,
                                child: PerfOverlay(
                                  frames: _frameStats,
                                  paint: _paintStats,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (_showValue) ...[
                        const VerticalDivider(width: 1),
                        SizedBox(
                          width: 380,
                          child: ResultSidePanel(
                            data: table,
                            cell: _selected?.focus,
                            tab: _sideTab,
                            onTab: (tab) => setState(() => _sideTab = tab),
                            onSelectColumn: (column, {required keyboard}) {
                              final row = _selected?.focus.row;
                              if (row == null) return;
                              _dataGrid.currentState?.select((
                                row: row,
                                column: column,
                              ), keyboard: keyboard);
                            },
                            onClose: _toggleValue,
                            headerHeight: GridStyle.headerHeightFor(13),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
          const Divider(height: 1),
          _StatusBar(
            table: table,
            generationTime: _generationTime,
            selected: _selected,
          ),
        ],
      ),
    );
  }
}

int _cellCount(TableData table) => table.rowCount * table.columns.length;

int _sizeInBytes(TableData table) => switch (table) {
  ColumnarTable t => t.sizeInBytes,
  ChunkedTable t => t.sizeInBytes,
  _ => 0,
};

String _selectionSize(TableData table, GridSelection selection) {
  final rows = selection.rowRange(table.rowCount);
  final columns = selection.columnRange(table.columns.length);
  return '${rows.last - rows.first + 1} × ${columns.last - columns.first + 1}'
      ' selected';
}

String _focusValue(TableData table, CellPosition cell) {
  final name = table.columns[cell.column].name;
  final value = table.isNull(cell.row, cell.column)
      ? nullCellText
      : table.format(cell.row, cell.column);
  return '$name @ row ${cell.row + 1}: $value';
}

String _mb(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(0)} MB';

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.preset,
    required this.onPresetChanged,
    required this.onBenchmark,
    required this.benchmarkRunning,
    required this.textMode,
    required this.onTextModeChanged,
    required this.showOverlay,
    required this.onOverlayChanged,
    required this.showValue,
    required this.onToggleValue,
  });

  final DatasetPreset preset;
  final ValueChanged<DatasetPreset>? onPresetChanged;
  final VoidCallback? onBenchmark;
  final bool benchmarkRunning;
  final GridTextMode textMode;
  final ValueChanged<GridTextMode> onTextModeChanged;
  final bool showOverlay;
  final ValueChanged<bool> onOverlayChanged;
  final bool showValue;
  final VoidCallback onToggleValue;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Text(appName, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(width: 24),
          const Text('Rows × columns:'),
          const SizedBox(width: 8),
          DropdownButton<DatasetPreset>(
            value: preset,
            items: [
              for (final p in presets)
                DropdownMenuItem(value: p, child: Text(p.label)),
            ],
            onChanged: onPresetChanged == null
                ? null
                : (p) => onPresetChanged!(p!),
          ),
          const SizedBox(width: 16),
          const Text('Text:'),
          const SizedBox(width: 8),
          DropdownButton<GridTextMode>(
            value: textMode,
            items: [
              for (final m in GridTextMode.values)
                DropdownMenuItem(value: m, child: Text(m.name)),
            ],
            onChanged: benchmarkRunning ? null : (m) => onTextModeChanged(m!),
          ),
          const SizedBox(width: 16),
          FilledButton.icon(
            onPressed: onBenchmark,
            icon: benchmarkRunning
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.speed),
            label: Text(benchmarkRunning ? 'Running…' : 'Run benchmark'),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Value panel (Shift+Enter)',
            isSelected: showValue,
            icon: const Icon(Icons.vertical_split_outlined),
            onPressed: onToggleValue,
          ),
          const SizedBox(width: 8),
          const Text('Stats'),
          Switch(value: showOverlay, onChanged: onOverlayChanged),
        ],
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({
    required this.table,
    required this.generationTime,
    required this.selected,
  });

  final TableData? table;
  final Duration? generationTime;
  final GridSelection? selected;

  @override
  Widget build(BuildContext context) {
    final table = this.table;
    final parts = <String>[
      if (table == null) 'Generating data…',
      if (table != null) ...[
        '${table.rowCount} rows, ${table.columns.length} columns',
        '${(_cellCount(table) / 1e6).toStringAsFixed(1)}M cells',
        _mb(_sizeInBytes(table)),
        if (generationTime != null)
          'generated in ${generationTime!.inMilliseconds} ms'
        else
          'loading…',
      ],
      if (table != null && selected != null) ...[
        _selectionSize(table, selected!),
        _focusValue(table, selected!.focus),
      ],
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Text(
        parts.join('   ·   '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
