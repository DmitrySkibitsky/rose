/// @docImport 'panel.dart';
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'choice_menu.dart';
import 'ui_strings.dart';

/// A drop-down in a rounded frame, which turns the accent colour while it
/// has the keyboard or its list is open. The list is a [showChoiceMenu].
class SelectBox<T> extends StatefulWidget {
  const SelectBox({
    super.key,
    required this.value,
    required this.choices,
    required this.onChanged,
    this.searchHint,
    this.emptyMessage,
    this.maxWidth = 260,
    this.height,
  });

  /// The chosen item's value; a value no choice has shows none chosen.
  final T? value;
  final List<Choice<T>> choices;

  /// Null disables the drop-down.
  final ValueChanged<T>? onChanged;
  final String? searchHint;

  /// Shown when no choice matches the search, or there are none.
  final String? emptyMessage;

  /// The frame's widest, in logical pixels; the text is cut short beyond.
  final double maxWidth;

  /// Logical pixels, such as [Panel.fieldHeight] in a band; null for the
  /// text's height with room around it.
  final double? height;

  @override
  State<SelectBox<T>> createState() => _SelectBoxState<T>();
}

class _SelectBoxState<T> extends State<SelectBox<T>> {
  final _focus = FocusNode(debugLabel: 'SelectBox');
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _show(BuildContext context) async {
    setState(() => _open = true);
    final choice = await showChoiceMenu(
      context,
      choices: widget.choices,
      selected: widget.value,
      searchHint: widget.searchHint,
      emptyMessage: widget.emptyMessage,
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (choice != null && choice.value != widget.value) {
      widget.onChanged?.call(choice.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = BorderRadius.circular(Corners.control);
    final chosen = widget.choices
        .where((c) => c.value == widget.value)
        .firstOrNull;
    final enabled = widget.onChanged != null;
    final room = widget.height == null ? 6.0 : 0.0;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: widget.maxWidth,
        minHeight: widget.height ?? 0,
        maxHeight: widget.height ?? double.infinity,
      ),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: _focus.hasFocus || _open
                ? colors.primary
                : colors.outlineVariant,
          ),
        ),
        // A Builder: the list opens under the frame.
        child: Builder(
          builder: (context) => InkWell(
            focusNode: _focus,
            borderRadius: radius,
            onTap: enabled ? () => _show(context) : null,
            child: Padding(
              padding: EdgeInsets.fromLTRB(10, room, 6, room),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (chosen?.leading case final leading?) ...[
                    leading,
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      chosen?.label ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium
                          ?.merge(chosen?.labelStyle)
                          .copyWith(
                            color: enabled ? null : theme.disabledColor,
                          ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.expand_more,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A whole number from [min] to [max] in a rounded frame: typed, stepped
/// with the buttons or the Up and Down keys. A typed number applies on
/// Enter or when the field loses the keyboard, moved into the range.
class NumberBox extends StatefulWidget {
  const NumberBox({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  State<NumberBox> createState() => _NumberBoxState();
}

class _NumberBoxState extends State<NumberBox> {
  late final _text = TextEditingController(text: '${widget.value}');
  final _focus = FocusNode(debugLabel: 'Number');

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!mounted) return;
      if (!_focus.hasFocus) _apply();
      setState(() {});
    });
  }

  @override
  void didUpdateWidget(NumberBox old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value) {
      _sent = null;
      if (!_focus.hasFocus) _text.text = '${widget.value}';
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// The last value passed on: Enter and the loss of the keyboard that
  /// follows apply the same number once.
  int? _sent;

  void _set(int value) {
    final next = value.clamp(widget.min, widget.max);
    setState(() => _text.text = '$next');
    if (next != widget.value && next != _sent) {
      _sent = next;
      widget.onChanged(next);
    }
  }

  /// Applies the typed number; an empty field goes back to the value.
  void _apply() => _set(int.tryParse(_text.text) ?? widget.value);

  void _step(int by) => _set((int.tryParse(_text.text) ?? widget.value) + by);

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowUp:
        _step(1);
      case LogicalKeyboardKey.arrowDown:
        _step(-1);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final value = int.tryParse(_text.text) ?? widget.value;
    Widget button(String tooltip, IconData icon, int by, bool enabled) =>
        IconButton(
          tooltip: tooltip,
          iconSize: 16,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 28, height: 28),
          onPressed: enabled ? () => _step(by) : null,
          icon: Icon(icon),
        );
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Corners.control),
        border: Border.all(
          color: _focus.hasFocus ? colors.primary : colors.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            context.uiStrings.numberSmaller,
            Icons.remove,
            -1,
            value > widget.min,
          ),
          SizedBox(
            width: 36,
            child: Focus(
              onKeyEvent: _key,
              child: TextField(
                controller: _text,
                focusNode: _focus,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter('${widget.max}'.length),
                ],
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _apply(),
                // An emptied field goes back to the value (_apply).
                decoration: InputDecoration(
                  isCollapsed: true,
                  hintText: '${widget.value}',
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          button(
            context.uiStrings.numberLarger,
            Icons.add,
            1,
            value < widget.max,
          ),
        ],
      ),
    );
  }
}

/// Colours of a list's chosen item: the active tab, the selected tree
/// node, the settings category shown.
extension ChosenItemColors on ColorScheme {
  Color get chosenItem => secondaryContainer;

  /// Around the chosen item while its list has the keyboard.
  Color get chosenItemBorder => primary.withValues(alpha: 0.55);
}

/// An item of a navigation list, such as the settings categories: a
/// rounded row that is filled while [selected].
class NavItem extends StatelessWidget {
  const NavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Corners.item),
      side: selected
          ? BorderSide(color: colors.chosenItemBorder)
          : BorderSide.none,
    );
    return Material(
      color: selected ? colors.chosenItem : Colors.transparent,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? colors.primary : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: selected
                        ? colors.onSurface
                        : colors.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w600 : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A search field that fills the height it is given ([Panel.fieldHeight]
/// in a band or a body), its text in the middle.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    this.noMatches = false,
    this.onChanged,
    this.suffix,
    this.squareBottom = false,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;

  /// Square bottom corners, for rows that stick under the field and join
  /// it.
  final bool squareBottom;

  /// The search finds nothing: its text turns red.
  final bool noMatches;

  final ValueChanged<String>? onChanged;

  /// At the field's end, such as a button that clears it.
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme.bodyMedium;
    OutlineInputBorder? frame(Color color, [double width = 1]) => squareBottom
        ? OutlineInputBorder(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(Corners.control),
            ),
            borderSide: BorderSide(color: color, width: width),
          )
        : null;
    // Expanding: a decorator under a taller constraint draws its frame only
    // as high as the text, at the top.
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      expands: true,
      maxLines: null,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.done,
      inputFormatters: [FilteringTextInputFormatter.deny('\n')],
      textAlignVertical: TextAlignVertical.center,
      style: text?.copyWith(color: noMatches ? colors.error : null),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: colors.surface,
        hintText: hint,
        // The field's text may wrap, the hint is cut.
        hintMaxLines: 1,
        hintStyle: text?.copyWith(color: colors.onSurfaceVariant),
        // The theme's compact density moves centred text down.
        visualDensity: VisualDensity.standard,
        contentPadding: EdgeInsets.zero,
        prefixIcon: const Icon(Icons.search, size: 16),
        prefixIconConstraints: const BoxConstraints(minWidth: 30),
        suffixIcon: suffix,
        suffixIconConstraints: const BoxConstraints(minWidth: 30),
        // The theme's frames, with the corners changed.
        enabledBorder: frame(colors.outlineVariant),
        focusedBorder: frame(colors.primary, 1.5),
      ),
    );
  }
}
