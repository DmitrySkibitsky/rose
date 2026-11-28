import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'completion_list.dart';
import 'sql_completion.dart';

/// A one-line text field that lists completions under it while a word is
/// typed: Up and Down choose one, Enter or Tab inserts it, Escape closes
/// the list. With the list closed, these keys do what they do in a text
/// field.
class CompletionField extends StatefulWidget {
  const CompletionField({
    super.key,
    required this.controller,
    required this.suggest,
    required this.insertText,
    this.onSubmitted,
    this.style,
    this.decoration,
  });

  final TextEditingController controller;

  /// Completions for the text up to [caret], and the offset where the text
  /// they replace starts (it ends at the caret).
  final ({List<Suggestion> suggestions, int start}) Function(
    String text,
    int caret,
  )
  suggest;

  /// What a chosen suggestion puts into the text.
  final String Function(Suggestion suggestion) insertText;

  final ValueChanged<String>? onSubmitted;
  final TextStyle? style;
  final InputDecoration? decoration;

  @override
  State<CompletionField> createState() => _CompletionFieldState();
}

class _CompletionFieldState extends State<CompletionField> {
  final _focus = FocusNode();
  final _link = LayerLink();
  final _popup = OverlayPortalController();

  List<Suggestion> _suggestions = const [];
  int _start = 0;

  /// The typed part of the word, from [_start] to the caret.
  String _input = '';
  int _selected = 0;

  /// The text the suggestions were made for: moving the caret without
  /// typing closes the list instead of opening it.
  String _text = '';

  @override
  void initState() {
    super.initState();
    _text = widget.controller.text;
    widget.controller.addListener(_onChanged);
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(CompletionField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
      _text = widget.controller.text;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _focus.dispose();
    super.dispose();
  }

  bool get _open => _popup.isShowing;

  void _onFocus() {
    if (!_focus.hasFocus) _close();
  }

  void _onChanged() {
    final value = widget.controller.value;
    final typed = value.text != _text;
    _text = value.text;
    final caret = value.selection.baseOffset;
    if (!typed ||
        !_focus.hasFocus ||
        !value.selection.isCollapsed ||
        caret < 0) {
      _close();
      return;
    }
    final found = widget.suggest(value.text, caret);
    if (found.suggestions.isEmpty) {
      _close();
      return;
    }
    setState(() {
      _suggestions = found.suggestions;
      _start = found.start;
      _input = value.text.substring(found.start, caret);
      _selected = 0;
    });
    _popup.show();
  }

  void _close() {
    if (_open) _popup.hide();
  }

  void _move(int by) => setState(
    () => _selected = (_selected + by).clamp(0, _suggestions.length - 1),
  );

  void _accept(int index) {
    final value = widget.controller.value;
    final caret = value.selection.baseOffset.clamp(_start, value.text.length);
    final insert = widget.insertText(_suggestions[index]);
    final text = value.text.replaceRange(_start, caret, insert);
    _text = text;
    _close();
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: _start + insert.length),
    );
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _popup,
    overlayChildBuilder: _buildPopup,
    child: CompositedTransformTarget(
      link: _link,
      child: Shortcuts(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowUp): _MoveIntent(-1),
          SingleActivator(LogicalKeyboardKey.arrowDown): _MoveIntent(1),
          SingleActivator(LogicalKeyboardKey.pageUp): _MoveIntent(-8),
          SingleActivator(LogicalKeyboardKey.pageDown): _MoveIntent(8),
          SingleActivator(LogicalKeyboardKey.enter): _AcceptIntent(),
          SingleActivator(LogicalKeyboardKey.numpadEnter): _AcceptIntent(),
          SingleActivator(LogicalKeyboardKey.tab): _AcceptIntent(),
          SingleActivator(LogicalKeyboardKey.escape): _CloseIntent(),
        },
        child: Actions(
          actions: {
            _MoveIntent: _WhileOpen<_MoveIntent>(
              this,
              (intent) => _move(intent.by),
            ),
            _AcceptIntent: _WhileOpen<_AcceptIntent>(
              this,
              (_) => _accept(_selected),
            ),
            _CloseIntent: _WhileOpen<_CloseIntent>(this, (_) => _close()),
          },
          child: TextField(
            controller: widget.controller,
            focusNode: _focus,
            onSubmitted: widget.onSubmitted,
            style: widget.style,
            decoration: widget.decoration,
          ),
        ),
      ),
    ),
  );

  Widget _buildPopup(BuildContext context) => Align(
    alignment: Alignment.topLeft,
    child: CompositedTransformFollower(
      link: _link,
      showWhenUnlinked: false,
      targetAnchor: Alignment.bottomLeft,
      child: TextFieldTapRegion(
        child: ExcludeFocus(
          child: SizedBox.fromSize(
            size: CompletionList.sizeFor(context, _suggestions),
            child: CompletionList(
              suggestions: _suggestions,
              input: _input,
              selected: _selected,
              onTap: _accept,
            ),
          ),
        ),
      ),
    ),
  );
}

class _MoveIntent extends Intent {
  const _MoveIntent(this.by);

  final int by;
}

class _AcceptIntent extends Intent {
  const _AcceptIntent();
}

class _CloseIntent extends Intent {
  const _CloseIntent();
}

/// Handles its key only while the list is open, so that otherwise the key
/// goes on to the text field and the shortcuts above it.
class _WhileOpen<T extends Intent> extends Action<T> {
  _WhileOpen(this._field, this._onInvoke);

  final _CompletionFieldState _field;
  final void Function(T intent) _onInvoke;

  @override
  bool isEnabled(T intent) => _field._open;

  @override
  Object? invoke(T intent) {
    _onInvoke(intent);
    return null;
  }
}
