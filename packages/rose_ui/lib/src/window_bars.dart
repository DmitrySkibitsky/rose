import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'ui_strings.dart';

/// The band across the top of the window: the app's mark at the start, a
/// field in the middle of the window, the app's buttons at the end and,
/// where the app draws its own title bar, the window's buttons after them.
class const TitleBar({
  super.key,
  required final Widget leading,

  /// Kept in the middle of the window while the sides leave room for it,
  /// at most [centerWidth] wide; left out with less than [minCenterWidth].
  final Widget? center,
  final List<Widget> trailing = const [],

  /// The window's buttons ([WindowButtons]); null where the desktop draws
  /// the title bar.
  final Widget? windowButtons,

  /// The pointer is dragged on the bar's free space: the desktop moves the
  /// window.
  final VoidCallback? onMove,

  /// A double click on the bar's free space.
  final VoidCallback? onDoubleTap,
}) extends StatelessWidget {
  /// In logical pixels at the base text size.
  static const height = 38.0;
  static const centerWidth = 360.0;
  static const minCenterWidth = 160.0;

  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final font = UiFont.of(context);
    return Container(
      height: font.scale(height) + 1,
      decoration: BoxDecoration(
        color: shades.chrome,
        border: Border(bottom: BorderSide(color: shades.line)),
      ),
      child: Stack(
        children: [
          // Under the bar's content: only its free space reaches it, so the
          // buttons' clicks are not held back to tell a double click.
          Positioned.fill(
            child: GestureDetector(
              behavior: .opaque,
              onPanStart: onMove == null ? null : (_) => onMove!(),
              onDoubleTap: onDoubleTap,
            ),
          ),
          CustomMultiChildLayout(
            delegate: _TitleBarLayout(
              centerWidth: font.scale(centerWidth),
              gap: 10,
              // The window's buttons reach the window's edge.
              endInset: windowButtons == null ? 10 : 0,
              textDirection: Directionality.of(context),
            ),
            children: [
              LayoutId(id: _Slot.leading, child: leading),
              if (center case final center?)
                LayoutId(
                  id: _Slot.center,
                  child: LayoutBuilder(
                    builder: (context, constraints) =>
                        constraints.maxWidth < font.scale(minCenterWidth)
                        ? const SizedBox.shrink()
                        : center,
                  ),
                ),
              LayoutId(
                id: _Slot.trailing,
                child: Row(
                  mainAxisSize: .min,
                  spacing: 4,
                  children: [...trailing, ?windowButtons],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _Slot() {
  leading,
  center,
  trailing,
}

/// The sides at their own widths, [gap] in from the bar's start and
/// [endInset] from its end; the center in the middle of the bar when it fits
/// between them, moved aside or narrowed when it does not. The insets do not
/// move the middle: the window's buttons come and go without moving it.
final class _TitleBarLayout({
  required final double centerWidth,
  required final double gap,
  required final double endInset,
  required final TextDirection textDirection,
}) extends MultiChildLayoutDelegate {
  @override
  void performLayout(Size size) {
    final height = BoxConstraints.tightFor(height: size.height);
    final room = math.max(0.0, size.width - gap - endInset);
    final trailing = layoutChild(
      _Slot.trailing,
      height.copyWith(minWidth: 0, maxWidth: room),
    );
    final leading = layoutChild(
      _Slot.leading,
      height.copyWith(
        minWidth: 0,
        maxWidth: math.max(0, room - trailing.width - gap),
      ),
    );
    final ltr = textDirection == .ltr;
    double startOf(double width, double x) => ltr ? x : size.width - x - width;
    positionChild(_Slot.leading, Offset(startOf(leading.width, gap), 0));
    final trailingStart = size.width - endInset - trailing.width;
    positionChild(
      _Slot.trailing,
      Offset(startOf(trailing.width, trailingStart), 0),
    );
    if (!hasChild(_Slot.center)) return;
    final from = gap + leading.width + gap;
    final to = trailingStart - gap;
    final width = math.max(0.0, math.min(centerWidth, to - from));
    final center = layoutChild(
      _Slot.center,
      BoxConstraints(maxWidth: width, maxHeight: size.height),
    );
    final x = math.min(
      math.max((size.width - center.width) / 2, from),
      math.max(from, to - center.width),
    );
    positionChild(
      _Slot.center,
      Offset(startOf(center.width, x), (size.height - center.height) / 2),
    );
  }

  @override
  bool shouldRelayout(_TitleBarLayout old) =>
      old.centerWidth != centerWidth ||
      old.gap != gap ||
      old.endInset != endInset ||
      old.textDirection != textDirection;
}

/// The field in the middle of the title bar that opens the search of
/// everything: it looks like a field and acts like a button.
class const CommandField({
  super.key,
  required final String hint,

  /// The keys of the same command, as the keymap names them; null for
  /// none.
  final String? keys,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final font = UiFont.of(context);
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: shades.muted);
    return Semantics(
      button: true,
      label: hint,
      excludeSemantics: true,
      child: Material(
        color: shades.background,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: shades.line),
          borderRadius: BorderRadius.circular(7),
        ),
        clipBehavior: .antiAlias,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: onPressed,
          hoverColor: shades.hover,
          child: SizedBox(
            height: font.scale(26),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                spacing: 8,
                children: [
                  Icon(Icons.search, size: 15, color: shades.muted),
                  Expanded(
                    child: Text(
                      hint,
                      style: style,
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                  ),
                  if (keys case final keys?) KeyHint(keys),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A command's keys, as a key cap beside what it does.
class const KeyHint(final String keys, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final size = UiFont.of(context).text(10.5);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        border: Border.all(color: shades.line),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        keys,
        maxLines: 1,
        style: TextStyle(
          fontFamily: AppFonts.of(context).code,
          fontSize: size,
          height: 16 / 10.5,
          color: shades.muted,
        ),
      ),
    );
  }
}

/// A button of the window that an app drawing its own title bar can show.
enum WindowButton() {
  minimize,
  maximize,
  close,
}

/// The window's minimize, maximize and close buttons, for an app that
/// draws its own title bar; only those in [shown].
class const WindowButtons({
  super.key,
  required final bool maximized,
  required final VoidCallback onMinimize,
  required final VoidCallback onToggleMaximize,
  required final VoidCallback onClose,
  final Set<WindowButton> shown = const {.minimize, .maximize, .close},
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final strings = context.uiStrings;
    return Row(
      mainAxisSize: .min,
      children: [
        for (final button in WindowButton.values)
          if (shown.contains(button))
            switch (button) {
              .minimize => _WindowButton(
                strings.minimizeWindow,
                .minimize,
                onMinimize,
              ),
              .maximize when maximized => _WindowButton(
                strings.restoreWindow,
                .restore,
                onToggleMaximize,
              ),
              .maximize => _WindowButton(
                strings.maximizeWindow,
                .maximize,
                onToggleMaximize,
              ),
              .close => _WindowButton(strings.closeWindow, .close, onClose),
            },
      ],
    );
  }
}

enum _Glyph() {
  minimize,
  maximize,
  restore,
  close,
}

class const _WindowButton(
  final String label,
  final _Glyph glyph,
  final VoidCallback onPressed,
) extends StatefulWidget {
  @override
  State<_WindowButton> createState() => _WindowButtonState();
}

class _WindowButtonState() extends State<_WindowButton> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final closing = widget.glyph == .close;
    final fill = !_hovered
        ? null
        : closing
        ? shades.danger
        : shades.hover;
    final ink = _hovered && closing ? Colors.white : shades.secondary;
    return Tooltip(
      message: widget.label,
      child: Semantics(
        button: true,
        label: widget.label,
        excludeSemantics: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: widget.onPressed,
            child: ColoredBox(
              color: fill ?? Colors.transparent,
              child: SizedBox(
                width: 44,
                height: double.infinity,
                child: CustomPaint(painter: _GlyphPainter(widget.glyph, ink)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The buttons' thin glyphs, 10 logical pixels across, as desktops draw
/// them.
final class _GlyphPainter(final _Glyph glyph, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = .stroke
      ..strokeWidth = 1.1;
    final c = size.center(Offset.zero);
    const r = 5.0;
    switch (glyph) {
      case .minimize:
        canvas.drawLine(c + const Offset(-r, 0), c + const Offset(r, 0), paint);
      case .maximize:
        canvas.drawRect(
          Rect.fromCenter(center: c, width: 2 * r, height: 2 * r),
          paint,
        );
      case .restore:
        canvas.drawRect(
          Rect.fromLTWH(c.dx - r, c.dy - r + 2, 2 * r - 2, 2 * r - 2),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r + 2, c.dy - r + 2)
            ..lineTo(c.dx - r + 2, c.dy - r)
            ..lineTo(c.dx + r, c.dy - r)
            ..lineTo(c.dx + r, c.dy + r - 2)
            ..lineTo(c.dx + r - 2, c.dy + r - 2),
          paint,
        );
      case .close:
        canvas.drawLine(
          c + const Offset(-r, -r),
          c + const Offset(r, r),
          paint,
        );
        canvas.drawLine(
          c + const Offset(r, -r),
          c + const Offset(-r, r),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}

/// The band across the bottom of the window: what the active tab is
/// connected to and what its last work did.
class const StatusBar({
  super.key,

  /// From the start; those that may be long are [Flexible].
  required final List<Widget> start,

  /// At the end, at their own widths.
  final List<Widget> end = const [],
}) extends StatelessWidget {
  /// In logical pixels at the base text size.
  static const height = 26.0;

  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final font = UiFont.of(context);
    return Container(
      height: font.scale(height) + 1,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: shades.chrome,
        border: Border(top: BorderSide(color: shades.line)),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(fontSize: font.text(11.5), color: shades.secondary),
        maxLines: 1,
        overflow: .ellipsis,
        child: Row(
          spacing: 14,
          children: [
            Expanded(child: Row(spacing: 14, children: start)),
            ...end,
          ],
        ),
      ),
    );
  }
}

/// A dot in a colour that says how something stands (connected, failed).
class const StatusDot(final Color color, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 7,
    height: 7,
    decoration: BoxDecoration(color: color, shape: .circle),
  );
}
