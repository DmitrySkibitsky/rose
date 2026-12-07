import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../state/keymap.dart';
import '../state/pane_sizes.dart';
import '../state/settings.dart';
import 'commands.dart';

/// The button that hides [pane] and shows it again. Its icon is a window
/// with the pane's side filled while the pane is shown and empty while it
/// is hidden.
class PaneToggle extends ConsumerWidget {
  /// Hides the database tree on the window's left.
  const PaneToggle.explorer({super.key})
    : pane = Pane.explorer,
      atEnd = false,
      command = DbCommand.toggleExplorer,
      _tooltips = _explorerTooltips;

  /// Hides the tab column on the window's right.
  const PaneToggle.tabColumn({super.key})
    : pane = Pane.tabColumn,
      atEnd = true,
      command = DbCommand.toggleTabColumn,
      _tooltips = _tabColumnTooltips;

  /// Shows the settings' categories where the window is too narrow for
  /// them; elsewhere they cannot be hidden.
  const PaneToggle.settingsCategories({super.key})
    : pane = Pane.settingsCategories,
      atEnd = true,
      command = null,
      _tooltips = _settingsCategoriesTooltips;

  final Pane pane;

  /// The pane sits on the right, not on the left.
  final bool atEnd;

  /// The command whose shortcut the tooltip names, if there is one.
  final CommandSpec? command;

  /// The tooltips to hide the pane and to show it.
  final (String, String) Function(AppLocalizations) _tooltips;

  /// The toggle's side, fixed so that [hiddenWidth] holds at any visual
  /// density, in logical pixels.
  static const _size = 32.0;

  /// The width a hidden pane keeps in sight: the toggle, at its band's
  /// edge, with the band's padding (4) on both sides, in logical pixels.
  static const hiddenWidth = _size + 2 * 4;

  static (String, String) _explorerTooltips(AppLocalizations l) =>
      (l.hideExplorerTooltip, l.showExplorerTooltip);

  static (String, String) _tabColumnTooltips(AppLocalizations l) =>
      (l.hideTabColumnTooltip, l.showTabColumnTooltip);

  static (String, String) _settingsCategoriesTooltips(AppLocalizations l) =>
      (l.hideSettingsCategoriesTooltip, l.showSettingsCategoriesTooltip);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = pane.watchShown(context, ref);
    final (hide, show) = _tooltips(context.l10n);
    return IconButton(
      tooltip: context.l10n.withShortcut(shown ? hide : show, switch (command) {
        final command? => ref.watch(keymapProvider).primary(command),
        null => null,
      }),
      iconSize: 18,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: _size, height: _size),
      style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      onPressed: () => pane.toggle(context, ref),
      // The button sets the icon colour for its state below itself.
      icon: Builder(
        builder: (context) => CustomPaint(
          size: const Size.square(18),
          painter: _PaneIconPainter(
            color: IconTheme.of(context).color ?? Colors.grey,
            atEnd: atEnd,
            shown: shown,
          ),
        ),
      ),
    );
  }
}

class _PaneIconPainter extends CustomPainter {
  const _PaneIconPainter({
    required this.color,
    required this.atEnd,
    required this.shown,
  });

  final Color color;
  final bool atEnd;
  final bool shown;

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
