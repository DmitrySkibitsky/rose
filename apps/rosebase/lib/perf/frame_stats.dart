import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/scheduler.dart';

/// Timing of one rendered frame, as reported by the engine.
class FrameSample {
  const FrameSample({
    required this.uiMicros,
    required this.rasterMicros,
    required this.endMicros,
  });

  factory FrameSample.fromTiming(FrameTiming t) => FrameSample(
    uiMicros: t.buildDuration.inMicroseconds,
    rasterMicros: t.rasterDuration.inMicroseconds,
    endMicros: t.timestampInMicroseconds(FramePhase.rasterFinish),
  );

  /// UI thread time: build + layout + paint (Dart code).
  final int uiMicros;

  /// Raster thread time: turning the layer tree into GPU commands.
  final int rasterMicros;

  final int endMicros;
}

/// Aggregate of a set of [FrameSample]s.
class FrameSummary {
  FrameSummary(List<FrameSample> samples)
    : frames = samples.length,
      ui = Distribution([for (final s in samples) s.uiMicros]),
      raster = Distribution([for (final s in samples) s.rasterMicros]),
      over8ms = samples.where((s) => _slowest(s) > 8333).length,
      over16ms = samples.where((s) => _slowest(s) > 16667).length;

  final int frames;
  final Distribution ui;
  final Distribution raster;

  /// Frames that would miss a 120 Hz deadline.
  final int over8ms;

  /// Frames that would miss a 60 Hz deadline (visible jank).
  final int over16ms;

  // UI and raster threads run in parallel (pipelined), so the frame rate is
  // bounded by the slower of the two, not by their sum.
  static int _slowest(FrameSample s) => math.max(s.uiMicros, s.rasterMicros);
}

/// Sorted frame durations with summary helpers.
class Distribution {
  Distribution(List<int> values) : _sorted = values..sort();

  final List<int> _sorted;

  double get avgMs => _sorted.isEmpty
      ? 0
      : _sorted.reduce((a, b) => a + b) / _sorted.length / 1000;

  double percentileMs(double p) {
    if (_sorted.isEmpty) return 0;
    final index = ((_sorted.length - 1) * p).round();
    return _sorted[index] / 1000;
  }

  double get maxMs => _sorted.isEmpty ? 0 : _sorted.last / 1000;
}

/// Collects engine frame timings for the live overlay and benchmarks.
class FrameStats {
  FrameStats() {
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  final ListQueue<FrameSample> _recent = ListQueue();
  final Stopwatch _sinceLastTimings = Stopwatch()..start();
  List<FrameSample>? _recording;

  void _onTimings(List<FrameTiming> timings) {
    _sinceLastTimings.reset();
    for (final t in timings) {
      final sample = FrameSample.fromTiming(t);
      _recent.add(sample);
      _recording?.add(sample);
    }
    // Keep about one second of history.
    final newest = _recent.last.endMicros;
    while (_recent.isNotEmpty && newest - _recent.first.endMicros > 1000000) {
      _recent.removeFirst();
    }
  }

  /// Frames during the last second, or an empty summary when idle.
  ///
  /// Flutter renders only when something changes, so an idle app reports
  /// no frames at all; that is expected.
  FrameSummary recent() {
    // The engine batches timings (~every 100 ms in profile mode).
    if (_sinceLastTimings.elapsedMilliseconds > 600) return FrameSummary([]);
    return FrameSummary(_recent.toList());
  }

  void startRecording() => _recording = [];

  List<FrameSample> stopRecording() {
    final samples = _recording ?? [];
    _recording = null;
    return samples;
  }

  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
  }
}
