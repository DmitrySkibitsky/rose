import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../core/table_data.dart';
import '../core/temporal.dart';
import '../l10n/l10n.dart';
import 'column_fitting.dart';
import 'grid_selection.dart';
import 'grid_style.dart';
import 'temporal_picker.dart';

/// How a table's cells are edited, in the coordinates of the table a view
/// shows: one set of rules for every view that edits them, such as the
/// grid and the record's fields.
class const CellEditing({
  /// Takes `cell`'s new value: null for NULL.
  required final void Function(CellPosition cell, String? value) setValue,

  /// Cells that can be edited; all when null.
  final bool Function(CellPosition cell)? canEdit,

  /// Date and time cells, whose editor has a picker.
  final TemporalKind? Function(CellPosition cell)? temporalKind,
}) {
  bool canEditCell(CellPosition cell) => canEdit?.call(cell) ?? true;
}

/// How an edit of a cell ends.
enum CellEditEnd() {
  /// Enter.
  commit,

  /// Escape: the value stays as it was.
  cancel,

  /// Tab: on to the next column.
  next,

  /// Shift+Tab: back to the previous column.
  previous,

  /// The keyboard left the editor and its picker.
  left;

  bool get commits => this != cancel;
}

/// One edit of a cell, wherever its editor is shown (over the grid's
/// cell, in a field of the record): the text it starts with and the value
/// it ends with.
class CellEdit._(
  final TextEditingController text, {
  required final bool wasNull,
  required final TemporalKind? kind,

  /// The picker shows when the editor opens: typing into the cell is
  /// entering the value by hand.
  required final bool opensPicker,
}) {
  /// An edit of [data]'s [cell] with its value, or with [typed] (the
  /// first character typed into a cell replaces its value). [kind] gives
  /// a date or time cell a picker, open unless the value is typed.
  factory of(
    TableData data,
    CellPosition cell, {
    String? typed,
    TemporalKind? kind,
  }) {
    final wasNull = data.isNull(cell.row, cell.column);
    final text = typed ?? (wasNull ? '' : data.format(cell.row, cell.column));
    return CellEdit._(
      TextEditingController(text: text)
        ..selection = typed != null
            ? TextSelection.collapsed(offset: text.length)
            : TextSelection(baseOffset: 0, extentOffset: text.length),
      wasNull: wasNull,
      kind: kind,
      opensPicker: kind != null && typed == null,
    );
  }

  /// The value the edit ends with: a NULL cell left empty stays NULL, an
  /// empty value of another is ''.
  String? get value => text.text.isEmpty && wasNull ? null : text.text;

  void dispose() => text.dispose();
}

/// The editor of a [CellEdit]: a framed text field, and for a date or time
/// a picker under it, which Escape closes to type the value and the
/// field's icon opens again. Down sends the keyboard into the open picker
/// (its calendar, or its hours), Alt+Down opens it with the keyboard in
/// it; Escape there brings it back to the field. Takes the keyboard when
/// shown; [onEnd] hears once how the edit ended, and the owner removes it.
///
/// Give each edit its own editor (a key per edit): the picker's state is
/// the edit's.
class const CellEditor({
  super.key,
  required final CellEdit edit,

  /// The picker's look.
  required final GridStyle style,

  /// The value's text: as the cell shows it, for the value not to move.
  required final TextStyle textStyle,
  required final ValueChanged<CellEditEnd> onEnd,

  /// Space before the value inside the frame, in logical pixels.
  final double textInset = 0,

  /// From the editor's top, its frame included, to the top of the line of
  /// text, in logical pixels; null to centre the line.
  final double? textTop,
}) extends StatefulWidget {
  /// Width of the frame, in logical pixels.
  static const frame = 2.0;

  /// Width of the picker's icon for [fontSize], in logical pixels.
  static double iconWidth(double fontSize) => fontSize + 12;

  /// How wide an editor of [kind] must be for [text] in [textStyle] and
  /// the picker's icon after [textInset]: the icon never covers the
  /// value. Zero without a picker.
  static double widthFor(
    String text,
    TemporalKind? kind,
    TextStyle textStyle,
    double textInset,
  ) {
    if (kind == null) return 0;
    final painter = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: .ltr,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    // The caret takes a few pixels after the value, then the icon and the
    // frame.
    return (textInset +
            frame +
            width +
            4 +
            iconWidth(textStyle.fontSize ?? 13) +
            frame)
        .ceilToDouble();
  }

  @override
  State<CellEditor> createState() => _CellEditorState();
}

class _CellEditorState() extends State<CellEditor> {
  final FocusNode _editFocus = FocusNode(debugLabel: 'Cell editor');

  /// Around the picker, whose time fields take the keyboard from the editor
  /// without ending the edit.
  final FocusNode _pickerFocus = FocusNode(
    debugLabel: 'Cell editor picker',
    canRequestFocus: false,
    skipTraversal: true,
  );
  final OverlayPortalController _picker = OverlayPortalController();
  final _pickerKeyboard = TemporalPickerController();
  bool _ended = false;

  @override
  void initState() {
    super.initState();
    if (widget.edit.opensPicker) _picker.show();
    _editFocus.addListener(_focusChanged);
    _pickerFocus.addListener(_focusChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_ended) _editFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _editFocus
      ..removeListener(_focusChanged)
      ..dispose();
    _pickerFocus
      ..removeListener(_focusChanged)
      ..dispose();
    super.dispose();
  }

  void _end(CellEditEnd end) {
    if (_ended) return;
    _ended = true;
    widget.onEnd(end);
  }

  /// The edit ends when the keyboard leaves both the editor and the picker.
  void _focusChanged() {
    if (!_editFocus.hasFocus && !_pickerFocus.hasFocus) {
      _end(.left);
    }
  }

  /// Closes the picker; a time field that had the keyboard hands it back to
  /// the editor first, so the edit goes on.
  void _hidePicker() {
    if (_pickerFocus.hasFocus) _editFocus.requestFocus();
    if (_picker.isShowing) _picker.hide();
  }

  /// Opens the picker with the keyboard in it, once it is built.
  void _enterPicker() {
    if (_picker.isShowing) {
      _pickerKeyboard.enter();
      return;
    }
    _picker.show();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_ended) _pickerKeyboard.enter();
    });
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return .ignored;
    final keyboard = HardwareKeyboard.instance;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.escape when _picker.isShowing:
        _hidePicker();
        return .handled;
      case LogicalKeyboardKey.escape:
        _end(.cancel);
        return .handled;
      case LogicalKeyboardKey.arrowDown
          when keyboard.isAltPressed && widget.edit.kind != null:
        _enterPicker();
        return .handled;
      // The field has one line: Down has nothing else to do in it.
      case LogicalKeyboardKey.arrowDown
          when _picker.isShowing &&
              _editFocus.hasPrimaryFocus &&
              !keyboard.isControlPressed &&
              !keyboard.isShiftPressed &&
              !keyboard.isMetaPressed:
        _enterPicker();
        return .handled;
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        _end(.commit);
        // Ctrl+Enter (Command on macOS) also goes on to the app's commands (submit).
        return keyboard.isPrimaryPressed ? .ignored : .handled;
      case LogicalKeyboardKey.tab:
        _end(keyboard.isShiftPressed ? .previous : .next);
        return .handled;
      default:
        return .ignored;
    }
  }

  @override
  Widget build(BuildContext context) => Focus(
    onKeyEvent: _handleKey,
    // Placed in the layout phase, where the editor's position is known,
    // not with a CompositedTransformFollower: the picker's tooltips cannot
    // place themselves inside one.
    child: OverlayPortal.overlayChildLayoutBuilder(
      controller: _picker,
      overlayChildBuilder: (context, info) => _temporalPicker(
        MatrixUtils.transformRect(
          info.childPaintTransform,
          Offset.zero & info.childSize,
        ),
      ),
      child: _field(context),
    ),
  );

  /// A frame with the value where the cell shows it.
  Widget _field(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final kind = widget.edit.kind;
    final fontSize = widget.textStyle.fontSize ?? 13;
    return Material(
      color: colors.surface,
      shape: Border.all(color: colors.primary, width: CellEditor.frame),
      child: Padding(
        padding: const EdgeInsets.all(CellEditor.frame),
        child: Row(
          crossAxisAlignment: widget.textTop == null ? .center : .start,
          children: [
            Expanded(
              // Not the decoration's padding: the decorator takes the
              // visual density off its top.
              child: Padding(
                padding: EdgeInsets.only(
                  top: switch (widget.textTop) {
                    final top? => math.max(0, top - CellEditor.frame),
                    null => 0,
                  },
                ),
                child: TextField(
                  controller: widget.edit.text,
                  focusNode: _editFocus,
                  style: widget.textStyle,
                  cursorHeight: fontSize + 2,
                  // What an emptied field ends with: CellEdit.value.
                  decoration: InputDecoration(
                    isCollapsed: true,
                    hintText: widget.edit.wasNull
                        ? nullCellText
                        : context.l10n.hintEmptyString,
                    hintStyle: widget.textStyle.copyWith(
                      color: colors.outline,
                      fontStyle: widget.edit.wasNull ? .italic : null,
                    ),
                    contentPadding: EdgeInsets.only(left: widget.textInset),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ),
            if (kind != null)
              // Not an IconButton: its minimum size takes more room than
              // the icon.
              Tooltip(
                message: context.l10n.pickerToggleTooltip,
                child: InkWell(
                  mouseCursor: WidgetStateMouseCursor.clickable,
                  canRequestFocus: false,
                  onTap: () =>
                      _picker.isShowing ? _hidePicker() : _picker.show(),
                  child: SizedBox(
                    width: CellEditor.iconWidth(fontSize),
                    height: double.infinity,
                    child: Icon(
                      switch (kind) {
                        .date || .dateTime => Icons.calendar_today_outlined,
                        .time => Icons.schedule,
                      },
                      size: fontSize + 2,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The picker under [editor] (in the overlay's coordinates), or over it
  /// when the overlay has more room there.
  Widget _temporalPicker(Rect editor) {
    final kind = widget.edit.kind;
    if (kind == null) return const SizedBox.shrink();
    final controller = widget.edit.text;
    return CustomSingleChildLayout(
      delegate: _PickerLayout(editor),
      // A press on the picker is not outside the editor: it keeps the
      // keyboard and the edit stays open.
      child: Focus(
        focusNode: _pickerFocus,
        child: TextFieldTapRegion(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => TemporalPicker(
              kind: kind,
              controller: _pickerKeyboard,
              value: TemporalValue.parse(controller.text, kind),
              style: widget.style,
              onChanged: (value) {
                final text = value.format(kind);
                controller.value = TextEditingValue(
                  text: text,
                  selection: TextSelection.collapsed(offset: text.length),
                );
              },
              onClose: _hidePicker,
            ),
          ),
        ),
      ),
    );
  }
}

/// Puts the picker 2 pixels under the editor, or over it when there is
/// more room there, and moves it left to stay inside the overlay.
class _PickerLayout(
  /// The editor in the overlay's coordinates.
  final Rect editor,
) extends SingleChildLayoutDelegate {
  static const _gap = 2.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final below = size.height - editor.bottom - _gap;
    final above = editor.top - _gap;
    final top = below >= childSize.height || below >= above
        ? editor.bottom + _gap
        : editor.top - _gap - childSize.height;
    final left = math.min(editor.left, size.width - childSize.width);
    return Offset(math.max(0, left), math.max(0, top));
  }

  @override
  bool shouldRelayout(_PickerLayout oldDelegate) =>
      oldDelegate.editor != editor;
}
