import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../grid/grid_paint_stats.dart';
import 'frame_stats.dart';

/// Result of one scripted scroll phase.
class BenchmarkPhase {
  BenchmarkPhase(this.name, this.summary, this.paints, this.deferredCells);

  final String name;
  final FrameSummary summary;

  /// Grid paints during the phase and cells they left blank (text budget).
  final int paints;
  final int deferredCells;
}

/// Scripted scrolling scenarios that produce reproducible frame timings.
class ScrollBenchmark {
  ScrollBenchmark({
    required this.vertical,
    required this.horizontal,
    required this.frames,
    required this.paint,
    this.reload,
  });

  final ScrollController vertical;
  final ScrollController horizontal;
  final FrameStats frames;
  final GridPaintStats paint;

  /// Reloads a streamed table; completes when all rows have arrived. When
  /// set, the benchmark starts with scrolling while rows arrive.
  final Future<void> Function()? reload;

  Future<List<BenchmarkPhase>> run() async {
    final v = vertical.position;
    final h = horizontal.position;
    final reload = this.reload;
    return [
      if (reload != null)
        // Each arriving chunk grows the scroll range: layout and repaint
        // while the user is scrolling.
        await _phase('vertical, rows arriving', () {
          vertical.jumpTo(0);
          horizontal.jumpTo(0);
        }, () => Future.wait([reload(), _animate(vertical, 15000, 5)])),
      // Typical mouse-wheel speed: content changes gradually, so most text
      // comes from the cache.
      await _phase('vertical, wheel speed', () {
        vertical.jumpTo(0);
        horizontal.jumpTo(0);
      }, () => _animate(vertical, math.min(v.maxScrollExtent, 15000), 5)),
      // Dragging the scrollbar across the whole table: every frame shows
      // brand-new rows, the cache does not help. Worst case for text layout.
      await _phase(
        'vertical, whole table',
        () => vertical.jumpTo(0),
        () => _animate(vertical, v.maxScrollExtent, 6),
      ),
      await _phase(
        'horizontal, all columns',
        () => horizontal.jumpTo(0),
        () => _animate(horizontal, h.maxScrollExtent, 6),
      ),
      await _phase(
        'diagonal',
        () {
          vertical.jumpTo(v.maxScrollExtent);
          horizontal.jumpTo(h.maxScrollExtent);
        },
        () =>
            Future.wait([_animate(vertical, 0, 6), _animate(horizontal, 0, 6)]),
      ),
    ];
  }

  Future<BenchmarkPhase> _phase(
    String name,
    VoidCallback setUp,
    Future<void> Function() body,
  ) async {
    setUp();
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final paintsBefore = paint.paintCount;
    final deferredBefore = paint.totalDeferredCells;
    frames.startRecording();
    await body();
    // Frame timings are delivered in batches; wait for the last one.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return BenchmarkPhase(
      name,
      FrameSummary(frames.stopRecording()),
      paint.paintCount - paintsBefore,
      paint.totalDeferredCells - deferredBefore,
    );
  }

  Future<void> _animate(ScrollController c, double to, int seconds) {
    if ((c.offset - to).abs() < 1) return Future.value();
    return c.animateTo(
      to,
      duration: Duration(seconds: seconds),
      curve: Curves.linear,
    );
  }
}

/// Plain-text table with the benchmark results.
String formatBenchmarkReport(String title, List<BenchmarkPhase> phases) {
  final mode = kReleaseMode
      ? 'release'
      : kProfileMode
      ? 'profile'
      : 'DEBUG (not representative!)';
  final buffer = StringBuffer()
    ..writeln(title)
    ..writeln('mode: $mode')
    ..writeln()
    ..writeln(
      '${'phase'.padRight(24)}'
      '${_cols(['frames', 'ui avg', 'ui p90', 'ui p99', 'ui max', 'gpu avg', 'gpu p99', '>8ms', '>16ms', 'blank/f'])}',
    );
  for (final p in phases) {
    final s = p.summary;
    final blank = p.paints == 0 ? 0.0 : p.deferredCells / p.paints;
    buffer.writeln(
      '${p.name.padRight(24)}'
      '${_cols(['${s.frames}', _ms(s.ui.avgMs), _ms(s.ui.percentileMs(0.9)), _ms(s.ui.percentileMs(0.99)), _ms(s.ui.maxMs), _ms(s.raster.avgMs), _ms(s.raster.percentileMs(0.99)), '${s.over8ms}', '${s.over16ms}', blank.toStringAsFixed(1)])}',
    );
  }
  buffer
    ..writeln()
    ..writeln('times in ms; ui = Dart build/layout/paint, gpu = raster thread;')
    ..writeln('blank/f = cells per frame left blank by the text budget');
  return buffer.toString();
}

String _cols(List<String> values) => values.map((v) => v.padLeft(9)).join();

String _ms(double value) => value.toStringAsFixed(2);
