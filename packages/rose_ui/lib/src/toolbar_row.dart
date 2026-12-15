import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'choice_menu.dart';
import 'ui_strings.dart';

/// An action of a [ToolbarRow]: its control in the row, and the item that
/// stands for it in the row's More menu while the row has no room for it.
final class const ToolbarAction({
  required final Widget child,

  /// The item's name in the menu, without the shortcut.
  required final String label,
  required final IconData icon,

  /// Muted text after the label, such as the shortcut or the current value.
  final String? detail,

  /// Null for an action that cannot be taken now, unless it has [choices].
  final VoidCallback? onPressed,

  /// The values of a control that is a menu itself: a submenu in the More
  /// menu, each item running its callback.
  final List<Choice<VoidCallback>> Function()? choices,

  /// A line separates it from the action before it, in the row and in the
  /// menu.
  final bool startsGroup = false,
});

/// A toolbar's actions in a row, as many as its width has room for: the
/// rest go into a More menu at its end, each an item with its icon and
/// name. A pane that covers the end of the toolbar so never hides an
/// action.
class const ToolbarRow({
  super.key,
  required final List<ToolbarAction> actions,
  final EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 4),
}) extends StatefulWidget {
  @override
  State<ToolbarRow> createState() => _ToolbarRowState();
}

class _ToolbarRowState() extends State<ToolbarRow> {
  /// How many actions the row shows, as its last layout found; the others
  /// are in the menu and must not take the keyboard where they are hidden.
  late var _shown = widget.actions.length;

  void _onShown(int shown) {
    if (mounted && shown != _shown) setState(() => _shown = shown);
  }

  Future<void> _openMenu(BuildContext context) async {
    final hidden = widget.actions.skip(_shown).toList();
    final picked = await showChoiceMenu<VoidCallback>(
      context,
      // What lies past the toolbar's end, such as a pane beside it, stays
      // in view.
      alignEnd: true,
      choices: [
        for (final (i, action) in hidden.indexed)
          if (action.choices case final choices?)
            Choice.submenu(
              action.label,
              leading: _icon(action.icon),
              startsGroup: i > 0 && action.startsGroup,
              children: choices(),
            )
          else
            Choice(
              action.onPressed ?? () {},
              action.label,
              leading: _icon(action.icon),
              detail: action.detail,
              enabled: action.onPressed != null,
              startsGroup: i > 0 && action.startsGroup,
            ),
      ],
    );
    picked?.value();
  }

  static Widget _icon(IconData icon) => Icon(icon, size: 18);

  @override
  Widget build(BuildContext context) {
    final actions = widget.actions;
    return Padding(
      padding: widget.padding,
      child: _OverflowRow(
        onShown: _onShown,
        children: [
          for (final (i, action) in actions.indexed)
            ExcludeFocus(
              excluding: i >= _shown,
              child: Row(
                mainAxisSize: .min,
                children: [
                  if (i > 0 && action.startsGroup) const ToolbarSeparator(),
                  action.child,
                ],
              ),
            ),
          ExcludeFocus(
            excluding: _shown >= actions.length,
            child: Builder(
              builder: (context) => IconButton(
                tooltip: context.uiStrings.moreActions,
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                onPressed: () => _openMenu(context),
                icon: const Icon(Icons.more_horiz),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The line between two groups of a toolbar's actions.
class const ToolbarSeparator({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 20, child: VerticalDivider(width: 12));
}

/// Children in a row, the last of them the More button: the others as
/// many as fit with it, or all of them without it.
class const _OverflowRow({
  required final ValueChanged<int> onShown,
  required super.children,
}) extends MultiChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOverflowRow(onShown);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderOverflowRow renderObject,
  ) => renderObject.onShown = onShown;
}

class _RowParentData() extends ContainerBoxParentData<RenderBox>;

class _RenderOverflowRow(var ValueChanged<int> onShown)
    extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _RowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _RowParentData> {
  /// Children shown, the More button not counted.
  var _shown = 0;
  var _moreShown = false;
  int? _reported;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RowParentData) {
      child.parentData = _RowParentData();
    }
  }

  List<RenderBox> get _children {
    final list = <RenderBox>[];
    var child = firstChild;
    while (child != null) {
      list.add(child);
      child = childAfter(child);
    }
    return list;
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      lastChild?.getMinIntrinsicWidth(height) ?? 0;

  @override
  double computeMaxIntrinsicWidth(double height) => _children
      .take(childCount - 1)
      .fold(0, (sum, c) => sum + c.getMaxIntrinsicWidth(height));

  @override
  double computeMinIntrinsicHeight(double width) => _children.fold(
    0,
    (h, c) => math.max(h, c.getMinIntrinsicHeight(double.infinity)),
  );

  @override
  double computeMaxIntrinsicHeight(double width) => _children.fold(
    0,
    (h, c) => math.max(h, c.getMaxIntrinsicHeight(double.infinity)),
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, dry: true);

  @override
  void performLayout() {
    size = _layout(constraints, dry: false);
    if (_reported != _shown) {
      _reported = _shown;
      final shown = _shown;
      SchedulerBinding.instance.addPostFrameCallback((_) => onShown(shown));
    }
  }

  Size _layout(BoxConstraints constraints, {required bool dry}) {
    final children = _children;
    if (children.isEmpty) return constraints.smallest;
    final loose = BoxConstraints(maxHeight: constraints.maxHeight);
    final sizes = [
      for (final c in children)
        dry
            ? c.getDryLayout(loose)
            : (c..layout(loose, parentUsesSize: true)).size,
    ];
    final actions = sizes.length - 1;
    final more = sizes.last.width;
    final width = constraints.maxWidth;
    var total = 0.0;
    for (var i = 0; i < actions; i++) {
      total += sizes[i].width;
    }
    var shown = actions;
    var used = total;
    if (total > width) {
      used = 0;
      shown = 0;
      while (shown < actions && used + sizes[shown].width + more <= width) {
        used += sizes[shown].width;
        shown++;
      }
      used += more;
    }
    final height = sizes.fold(0.0, (h, s) => math.max(h, s.height));
    if (!dry) {
      _shown = shown;
      _moreShown = shown < actions;
      var x = 0.0;
      for (var i = 0; i < children.length; i++) {
        final visible = i < shown || (i == actions && _moreShown);
        final data = children[i].parentData! as _RowParentData;
        data.offset = Offset(visible ? x : 0, (height - sizes[i].height) / 2);
        if (visible) x += sizes[i].width;
      }
    }
    return constraints.constrain(Size(used, height));
  }

  bool _isShown(RenderBox child) =>
      child == lastChild ? _moreShown : _children.indexOf(child) < _shown;

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in _children) {
      if (!_isShown(child)) continue;
      final data = child.parentData! as _RowParentData;
      context.paintChild(child, offset + data.offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in _children.reversed) {
      if (!_isShown(child)) continue;
      final data = child.parentData! as _RowParentData;
      final hit = result.addWithPaintOffset(
        offset: data.offset,
        position: position,
        hitTest: (result, transformed) =>
            child.hitTest(result, position: transformed),
      );
      if (hit) return true;
    }
    return false;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    for (final child in _children) {
      if (_isShown(child)) visitor(child);
    }
  }
}
