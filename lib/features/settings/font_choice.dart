import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/controls.dart';
import '../../app/system_fonts.dart';
import '../../l10n/l10n.dart';

/// A font family: the system's or an installed one, picked from a list that
/// drops down from the button and narrows as the user types. Up and Down
/// move through the list, Enter picks, Escape closes it.
class FontChoice extends ConsumerStatefulWidget {
  const FontChoice({
    super.key,
    required this.value,
    required this.system,
    required this.onChanged,
  });

  /// The chosen family; null is the system's.
  final String? value;

  /// The family the system's stands for; null where the desktop names
  /// none and Flutter's default applies.
  final String? system;

  final ValueChanged<String?> onChanged;

  @override
  ConsumerState<FontChoice> createState() => _FontChoiceState();
}

/// An item of the list: a family, or the system's (null).
typedef _Item = ({String? family, bool monospace});

class _FontChoiceState extends ConsumerState<FontChoice> {
  static const _width = 320.0;
  static const _height = 360.0;
  static const _gap = 4.0;

  final _menu = OverlayPortalController();
  final _link = LayerLink();
  final _query = TextEditingController();
  final _button = FocusNode(debugLabel: 'Font');
  final _search = FocusNode(debugLabel: 'Font search');
  final _scroll = ScrollController();

  /// Keeps a click on the button from counting as one outside the list.
  final _tapGroup = Object();

  /// The item Enter picks, an index into [_items].
  int _highlight = 0;

  @override
  void initState() {
    super.initState();
    _button.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    _button.dispose();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<_Item> _items(List<FontFamily> families) {
    final words = _query.text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    bool fits(String text) {
      final lower = text.toLowerCase();
      return words.every(lower.contains);
    }

    return [
      if (fits(
        '${context.l10n.systemDefault} ${englishStrings.systemDefault} '
        '${widget.system ?? ''}',
      ))
        (family: null, monospace: false),
      for (final f in families)
        if (fits(f.name)) (family: f.name, monospace: f.monospace),
    ];
  }

  List<_Item> get _shown =>
      _items(ref.read(fontFamiliesProvider).value ?? const []);

  void _open() {
    _query.clear();
    _highlight = math.max(
      0,
      _shown.indexWhere((item) => item.family == widget.value),
    );
    _menu.show();
    // Not autofocus: it skips a scope that has a focus already, the button's
    // after the list was open once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _search.requestFocus();
      _reveal();
    });
  }

  void _close() {
    _menu.hide();
    _button.requestFocus();
  }

  void _pick(String? family) {
    _close();
    if (family != widget.value) widget.onChanged(family);
  }

  void _move(int by) {
    final count = _shown.length;
    if (count == 0) return;
    setState(() => _highlight = (_highlight + by).clamp(0, count - 1));
    _reveal();
  }

  double get _itemHeight => UiFont.of(context).scale(28);

  /// Scrolls the highlighted item into view.
  void _reveal() {
    if (!_scroll.hasClients) return;
    final top = _highlight * _itemHeight;
    final position = _scroll.position;
    final view = position.viewportDimension;
    if (top < position.pixels) {
      _scroll.jumpTo(top);
    } else if (top + _itemHeight > position.pixels + view) {
      _scroll.jumpTo(
        math.min(top + _itemHeight - view, position.maxScrollExtent),
      );
    }
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _move(1);
      case LogicalKeyboardKey.arrowUp:
        _move(-1);
      case LogicalKeyboardKey.pageDown:
        _move(10);
      case LogicalKeyboardKey.pageUp:
        _move(-10);
      case LogicalKeyboardKey.escape:
        _close();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = BorderRadius.circular(Corners.control);
    final active = _button.hasFocus || _menu.isShowing;
    // Listed while the settings show, ready when the list opens.
    ref.watch(fontFamiliesProvider);
    return TapRegion(
      groupId: _tapGroup,
      child: CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: _menu,
          overlayChildBuilder: _buildMenu,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(
                  color: active ? colors.primary : colors.outlineVariant,
                ),
              ),
              child: InkWell(
                focusNode: _button,
                borderRadius: radius,
                onTap: () => _menu.isShowing ? _menu.hide() : _open(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        // The name in its own font shows what it looks like.
                        child: Text(
                          widget.value ?? context.l10n.systemDefault,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontFamily: widget.value ?? widget.system,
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
        ),
      ),
    );
  }

  Widget _buildMenu(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // Below the button, or above it where there is more room.
    final button = this.context.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(this.context).context.findRenderObject()! as RenderBox;
    final top = button.localToGlobal(Offset.zero, ancestor: overlay).dy;
    final roomBelow = overlay.size.height - top - button.size.height - 2 * _gap;
    final roomAbove = top - 2 * _gap;
    final below = roomBelow >= _height || roomBelow >= roomAbove;
    final height = math.min(_height, below ? roomBelow : roomAbove);
    return Positioned(
      left: 0,
      top: 0,
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        targetAnchor: below ? Alignment.bottomRight : Alignment.topRight,
        followerAnchor: below ? Alignment.topRight : Alignment.bottomRight,
        offset: Offset(0, below ? _gap : -_gap),
        child: TapRegion(
          groupId: _tapGroup,
          onTapOutside: (_) => _menu.hide(),
          // As high as its items, up to the room there is.
          child: ConstrainedBox(
            constraints: BoxConstraints.tightFor(width: _width)
                .copyWith(maxHeight: height),
            child: Material(
              color: colors.surfaceContainerLow,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Corners.control),
                side: BorderSide(color: colors.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: Focus(
                      onKeyEvent: _key,
                      child: TextField(
                        controller: _query,
                        focusNode: _search,
                        style: theme.textTheme.bodyMedium,
                        onChanged: (_) => setState(() => _highlight = 0),
                        onSubmitted: (_) {
                          final items = _shown;
                          if (_highlight < items.length) {
                            _pick(items[_highlight].family);
                          }
                        },
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: context.l10n.fontSearchHint,
                          prefixIcon: const Icon(Icons.search, size: 18),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 32,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Flexible(child: _list(context)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // A Consumer: the overlay builds the list, not this state's build.
  Widget _list(BuildContext context) => Consumer(
    builder: (context, ref, _) =>
        _listOf(context, ref.watch(fontFamiliesProvider)),
  );

  Widget _listOf(BuildContext context, AsyncValue<List<FontFamily>> families) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (families.hasError && !families.hasValue) {
      return _message(context, context.l10n.fontListFailed);
    }
    final items = _items(families.value ?? const []);
    if (families.isLoading && !families.hasValue) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          heightFactor: 1,
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (items.isEmpty) return _message(context, context.l10n.fontNoMatch);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return ListView.builder(
      controller: _scroll,
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
      itemExtent: _itemHeight,
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        final chosen = item.family == widget.value;
        return Material(
          color: i == _highlight ? colors.chosenItem : Colors.transparent,
          borderRadius: BorderRadius.circular(Corners.item),
          child: InkWell(
            borderRadius: BorderRadius.circular(Corners.item),
            onTap: () => _pick(item.family),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 22,
                    child: chosen
                        ? Icon(Icons.check, size: 16, color: colors.primary)
                        : null,
                  ),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: item.family ?? context.l10n.systemDefault,
                          ),
                          if (item.family == null && widget.system != null)
                            TextSpan(text: '  ${widget.system}', style: muted),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: chosen ? FontWeight.w600 : null,
                      ),
                    ),
                  ),
                  if (item.monospace)
                    Text(context.l10n.monospaceTag, style: muted),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _message(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.all(16),
    child: Text(
      textAlign: TextAlign.center,
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}
