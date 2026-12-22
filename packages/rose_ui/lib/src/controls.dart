/// @docImport 'panel.dart';
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'choice_menu.dart';
import 'ui_strings.dart';

/// A drop-down in a rounded frame, which turns the accent colour while it
/// has the keyboard or its list is open. The list is a [showChoiceMenu].
///
/// Its width never follows the chosen item, so that choosing one moves
/// nothing around it: it is as wide as its widest item, or, with more than
/// [measuredChoices] items, as wide as it may be.
class const SelectBox<T>({
  super.key,

  /// The chosen item's value; a value no choice has shows none chosen.
  required final T? value,
  required final List<Choice<T>> choices,

  /// Null disables the drop-down.
  required final ValueChanged<T>? onChanged,
  final String? searchHint,

  /// Shown when no choice matches the search, or there are none.
  final String? emptyMessage,

  /// The frame's widest, in logical pixels; the text is cut short beyond.
  final double maxWidth = 260,

  /// Logical pixels, such as [Panel.fieldHeight] in a band; null for the
  /// text's height with room around it.
  final double? height,

  /// Shown in the frame before the chosen item, not in the list: what the
  /// value is of, where the box alone does not say.
  final Widget? prefix,
}) extends StatefulWidget {
  /// The most items whose labels are all laid out to find the widest.
  static const measuredChoices = 50;

  @override
  State<SelectBox<T>> createState() => _SelectBoxState<T>();
}

class _SelectBoxState<T>() extends State<SelectBox<T>> {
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
    final choices = widget.choices;
    final index = choices.indexWhere((c) => c.value == widget.value);
    final enabled = widget.onChanged != null;
    Widget label(Choice<T> choice) => Row(
      mainAxisSize: .min,
      children: [
        if (choice.leading case final leading?) ...[
          leading,
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            choice.label,
            maxLines: 1,
            overflow: .ellipsis,
            style: theme.textTheme.bodyMedium
                ?.merge(choice.labelStyle)
                .copyWith(color: enabled ? null : theme.disabledColor),
          ),
        ),
      ],
    );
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
            mouseCursor: WidgetStateMouseCursor.clickable,
            focusNode: _focus,
            borderRadius: radius,
            onTap: enabled ? () => _show(context) : null,
            child: Padding(
              padding: EdgeInsets.fromLTRB(10, room, 6, room),
              child: Row(
                mainAxisSize: .min,
                children: [
                  if (widget.prefix case final prefix?) ...[
                    prefix,
                    const SizedBox(width: 6),
                  ],
                  if (choices.length > SelectBox.measuredChoices)
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: index < 0
                            ? const SizedBox.shrink()
                            : label(choices[index]),
                      ),
                    )
                  else
                    Flexible(
                      // Sized by its widest item, showing the chosen one.
                      child: IndexedStack(
                        alignment: AlignmentDirectional.centerStart,
                        index: index < 0 ? null : index,
                        children: [for (final c in choices) label(c)],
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
class const NumberBox({
  super.key,
  required final int value,
  required final int min,
  required final int max,
  required final ValueChanged<int> onChanged,
}) extends StatefulWidget {
  @override
  State<NumberBox> createState() => _NumberBoxState();
}

class _NumberBoxState() extends State<NumberBox> {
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
    if (event is KeyUpEvent) return .ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowUp:
        _step(1);
      case LogicalKeyboardKey.arrowDown:
        _step(-1);
      default:
        return .ignored;
    }
    return .handled;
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
        mainAxisSize: .min,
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
                textAlign: .center,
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
class const NavItem({
  super.key,
  required final IconData icon,
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,

  /// At the row's end, such as a count.
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Corners.item),
    );
    return Material(
      color: selected ? Shades.of(context).selection : Colors.transparent,
      shape: shape,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? colors.onSurface : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: selected
                        ? colors.onSurface
                        : colors.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w600 : null,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// A search field that fills the height it is given ([Panel.fieldHeight]
/// in a band or a body), its text in the middle.
class const SearchField({
  super.key,
  required final TextEditingController controller,
  required final FocusNode focusNode,
  required final String hint,

  /// The search finds nothing: its text turns red.
  final bool noMatches = false,
  final ValueChanged<String>? onChanged,

  /// At the field's end, such as a button that clears it.
  final Widget? suffix,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme.bodyMedium;
    // Expanding: a decorator under a taller constraint draws its frame only
    // as high as the text, at the top.
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      expands: true,
      maxLines: null,
      keyboardType: TextInputType.text,
      textInputAction: .done,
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
      ),
    );
  }
}

/// The title of a section of a pane or a list: small capitals in the muted
/// text colour.
class const SectionTitle(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final size = UiFont.of(context).text(10.5);
    return Text(
      text.toUpperCase(),
      maxLines: 1,
      overflow: .ellipsis,
      style: TextStyle(
        fontSize: size,
        fontWeight: .w600,
        letterSpacing: size * 0.06,
        color: Shades.of(context).muted,
      ),
    );
  }
}

/// A short tag in a frame beside a name, such as RO for a read-only data
/// source; [tooltip] says what it means.
class const TagLabel(
  final String text, {
  super.key,
  required final String tooltip,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final size = UiFont.of(context).text(9.5);
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          border: Border.all(color: shades.line),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          text,
          maxLines: 1,
          style: TextStyle(
            fontSize: size,
            height: 14 / 9.5,
            fontWeight: .w700,
            letterSpacing: size * 0.04,
            color: shades.secondary,
          ),
        ),
      ),
    );
  }
}
