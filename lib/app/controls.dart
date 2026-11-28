import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// A drop-down in a rounded frame, which turns the accent colour while it
/// has the keyboard.
class SelectBox<T> extends StatefulWidget {
  const SelectBox({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  /// The chosen item's value; null shows none chosen.
  final T? value;
  final List<DropdownMenuItem<T>> items;

  /// Null disables the drop-down.
  final ValueChanged<T>? onChanged;

  @override
  State<SelectBox<T>> createState() => _SelectBoxState<T>();
}

class _SelectBoxState<T> extends State<SelectBox<T>> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final onChanged = widget.onChanged;
    final radius = BorderRadius.circular(Corners.control);
    // Notified when the drop-down inside takes or loses the keyboard.
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focused) => setState(() => _focused = focused),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: radius,
          border: Border.all(
            color: _focused ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: widget.value,
            items: widget.items,
            onChanged: onChanged == null
                ? null
                : (v) {
                    if (v != null) onChanged(v);
                  },
            isDense: true,
            padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
            borderRadius: radius,
            focusColor: Colors.transparent,
            dropdownColor: colors.surfaceContainerLow,
            style: theme.textTheme.bodyMedium,
            icon: Icon(
              Icons.expand_more,
              size: 18,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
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
