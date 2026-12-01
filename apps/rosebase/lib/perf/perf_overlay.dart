import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../grid/grid_paint_stats.dart';
import 'frame_stats.dart';

/// Small live panel with frame and grid paint statistics.
class PerfOverlay extends StatefulWidget {
  const PerfOverlay({super.key, required this.frames, required this.paint});

  final FrameStats frames;
  final GridPaintStats paint;

  @override
  State<PerfOverlay> createState() => _PerfOverlayState();
}

class _PerfOverlayState extends State<PerfOverlay> {
  late final Timer _timer;
  FrameSummary _summary = FrameSummary([]);
  ({int paintMicros, int textBuilt, int deferredCells}) _paintMax = (
    paintMicros: 0,
    textBuilt: 0,
    deferredCells: 0,
  );
  int _lastPaintCount = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final paintCount = widget.paint.paintCount;
      final painted = paintCount != _lastPaintCount;
      _lastPaintCount = paintCount;
      setState(() {
        _summary = widget.frames.recent();
        final max = widget.paint.takeMax();
        if (painted) _paintMax = max;
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = _summary;
    final lines = [
      'frames/s   ${s.frames}',
      'ui   avg ${s.ui.avgMs.toStringAsFixed(1)}  max ${s.ui.maxMs.toStringAsFixed(1)} ms',
      'gpu  avg ${s.raster.avgMs.toStringAsFixed(1)}  max ${s.raster.maxMs.toStringAsFixed(1)} ms',
      'grid paint max ${(_paintMax.paintMicros / 1000).toStringAsFixed(2)} ms',
      'new text/frame ${_paintMax.textBuilt}  deferred ${_paintMax.deferredCells}',
      'drawn: ${widget.paint.lastSprites} glyphs, ${widget.paint.lastParagraphs} paragraphs',
      'atlas ${widget.paint.atlasGlyphs} glyphs  cache ${widget.paint.cacheSize}',
      if (kDebugMode) 'DEBUG build: use --profile',
    ];
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.inverseSurface.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Text(
            lines.join('\n'),
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              height: 1.35,
              color: theme.colorScheme.onInverseSurface,
            ),
          ),
        ),
      ),
    );
  }
}
