import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:re_highlight/languages/pgsql.dart';
import 'package:re_highlight/languages/sql.dart';
import 'package:re_highlight/re_highlight.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/connection_profile.dart';

/// Syntax highlighting for the SQL editor: the dialect's grammar, and the
/// colours of [context]'s theme.
CodeHighlightTheme sqlHighlightTheme(DriverKind driver, BuildContext context) {
  final (name, mode) = _language(driver);
  return CodeHighlightTheme(
    languages: {name: CodeHighlightThemeMode(mode: mode)},
    theme: CodeColors.stylesOf(context),
  );
}

(String, Mode) _language(DriverKind driver) => switch (driver) {
  .sqlite || .mariadb || .access => ('sql', langSql),
  .postgres => ('pgsql', langPgsql),
};

final _highlighter = Highlight()
  ..registerLanguages({
    for (final driver in DriverKind.values)
      _language(driver).$1: _language(driver).$2,
  });

/// [sql] colored as the editor colors it, over [style].
TextSpan highlightSql(
  BuildContext context,
  DriverKind driver,
  String sql, {
  TextStyle? style,
}) {
  final renderer = TextSpanRenderer(style, CodeColors.stylesOf(context));
  _highlighter
      .highlight(code: sql, language: _language(driver).$1)
      .render(renderer);
  return renderer.span ?? TextSpan(text: sql, style: style);
}

/// A text field's controller that colors SQL as the editor does.
class SqlHighlightController(final DriverKind driver)
    extends TextEditingController {
  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    // Text being composed by an input method keeps the plain underlined
    // look of a text field.
    if (text.isEmpty || (withComposing && value.isComposingRangeValid)) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    return highlightSql(context, driver, text, style: style);
  }
}

/// Colors the editor's lines one at a time where the editor leaves them
/// plain: its engine colors the whole text in an isolate and gives up on a
/// script over [CodeHighlightThemeMode.maxSize] (4 MB), and shows no
/// colors until its first pass ends. A line colored alone does not know a
/// comment or a string opened on a line above it.
///
/// Only the lines laid out are colored, each once while its text and the
/// theme stay, and within [frameBudget] a frame: a long line costs a few
/// milliseconds, and a drag of the scrollbar brings a screen of new ones
/// at every frame. The lines over the budget show plain and are colored
/// between frames, after which [repaint] has the editor lay them out again.
class SqlLineHighlighter(
  final DriverKind driver, {
  required final VoidCallback repaint,
}) {
  /// The longest line colored, in characters: longer ones stay plain
  /// rather than stall a frame.
  static const maxLineLength = 20000;

  /// The time a frame spends coloring lines, and a pass between frames.
  static const frameBudget = Duration(milliseconds: 4);
  static const _cacheSize = 4000;

  final _cache = <String, TextSpan>{};

  /// Lines laid out plain, to color between frames; the last asked for
  /// last.
  final _waiting = <String>{};
  Map<String, TextStyle>? _theme;
  TextStyle? _style;
  final _spent = Stopwatch();
  bool _counting = false;
  Timer? _timer;
  bool _disposed = false;

  /// The engine colored the line: a span it gave up on has its pieces
  /// unstyled, or none.
  static bool _colored(TextSpan span) =>
      span.children?.any((c) => c is TextSpan && c.style != null) ?? false;

  /// A [CodeLineSpanBuilder].
  TextSpan build({
    required BuildContext context,
    required int index,
    required CodeLine codeLine,
    required TextSpan textSpan,
    required TextStyle style,
  }) {
    final text = codeLine.text;
    if (_colored(textSpan) || text.isEmpty || text.length > maxLineLength) {
      return textSpan;
    }
    final theme = CodeColors.stylesOf(context);
    if (!mapEquals(theme, _theme) || style != _style) {
      _cache.clear();
      _waiting.clear();
      _theme = theme;
      _style = style;
    }
    if (_cache.remove(text) case final span?) {
      // The most recently used last; the oldest goes first.
      return _cache[text] = span;
    }
    if (!_counting) {
      // The budget is a frame's: it starts again after the frame.
      _counting = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _counting = false;
        _spent.reset();
      });
    }
    if (_spent.elapsed >= frameBudget) {
      _waiting
        ..remove(text)
        ..add(text);
      _schedule();
      return textSpan;
    }
    _spent.start();
    final span = _color(text);
    _spent.stop();
    return span;
  }

  /// Colors [text] and keeps it.
  TextSpan _color(String text) {
    final renderer = TextSpanRenderer(_style, _theme ?? const {});
    _highlighter
        .highlight(code: text, language: _language(driver).$1)
        .render(renderer);
    final span = renderer.span ?? TextSpan(text: text, style: _style);
    _cache[text] = span;
    if (_cache.length > _cacheSize) _cache.remove(_cache.keys.first);
    return span;
  }

  void _schedule() {
    if (_timer != null || _disposed) return;
    // After the frame that left them plain, and between the next ones.
    _timer = Timer(Duration.zero, _colorWaiting);
  }

  void _colorWaiting() {
    _timer = null;
    final watch = Stopwatch()..start();
    // The lines asked for last are the ones in view now.
    while (_waiting.isNotEmpty && watch.elapsed < frameBudget) {
      final text = _waiting.last;
      _waiting.remove(text);
      if (!_cache.containsKey(text)) _color(text);
    }
    if (_waiting.isNotEmpty) {
      _schedule();
    } else {
      repaint();
    }
  }

  /// Stops coloring between frames: the editor is gone.
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _waiting.clear();
  }
}
