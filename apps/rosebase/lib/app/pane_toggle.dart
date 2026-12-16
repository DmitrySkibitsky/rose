import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../state/pane_sizes.dart';

/// The button that shows the settings' categories over the page where the
/// window is too narrow for them, and folds them away again; elsewhere they
/// cannot be hidden. Its icon is a window with the pane's side filled while
/// the pane is shown and empty while it is not.
class const PaneToggle({super.key}) extends ConsumerWidget {
  static const _pane = Pane.settingsCategories;

  /// The toggle's side, fixed so that [hiddenWidth] holds at any visual
  /// density, in logical pixels.
  static const _size = 32.0;

  /// The width a hidden pane keeps in sight: the toggle, at its band's
  /// edge, with the band's padding (4) on both sides, in logical pixels.
  static const hiddenWidth = _size + 2 * 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = _pane.watchShown(context, ref);
    final l = context.l10n;
    return IconButton(
      tooltip: shown
          ? l.hideSettingsCategoriesTooltip
          : l.showSettingsCategoriesTooltip,
      iconSize: 18,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: _size, height: _size),
      style: const ButtonStyle(tapTargetSize: .shrinkWrap),
      onPressed: () => _pane.toggle(ref),
      // The button sets the icon colour for its state below itself.
      icon: Builder(
        builder: (context) => CustomPaint(
          size: const Size.square(18),
          painter: _PaneIconPainter(
            color: IconTheme.of(context).color ?? Colors.grey,
            // The categories fold towards the page's start; the icon's
            // filled side is the one they come back to.
            atEnd: true,
            shown: shown,
          ),
        ),
      ),
    );
  }
}

class const _PaneIconPainter({
  required final Color color,
  required final bool atEnd,
  required final bool shown,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 1.5;
    final frame = Rect.fromLTWH(
      size.width * 0.1,
      size.height * 0.18,
      size.width * 0.8,
      size.height * 0.64,
    ).deflate(stroke / 2);
    final split = atEnd
        ? frame.right - frame.width * 0.36
        : frame.left + frame.width * 0.36;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final corner = Radius.circular(size.width * 0.12);
    if (shown) {
      final side = atEnd
          ? Rect.fromLTRB(split, frame.top, frame.right, frame.bottom)
          : Rect.fromLTRB(frame.left, frame.top, split, frame.bottom);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          side,
          topLeft: atEnd ? Radius.zero : corner,
          bottomLeft: atEnd ? Radius.zero : corner,
          topRight: atEnd ? corner : Radius.zero,
          bottomRight: atEnd ? corner : Radius.zero,
        ),
        Paint()..color = color,
      );
    }
    canvas.drawRRect(RRect.fromRectAndRadius(frame, corner), line);
    canvas.drawLine(
      Offset(split, frame.top),
      Offset(split, frame.bottom),
      line,
    );
  }

  @override
  bool shouldRepaint(_PaneIconPainter old) =>
      old.color != color || old.atEnd != atEnd || old.shown != shown;
}
