import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:re_highlight/languages/pgsql.dart';
import 'package:re_highlight/languages/sql.dart';
import 'package:re_highlight/re_highlight.dart';
import 'package:re_highlight/styles/atom-one-dark.dart';
import 'package:re_highlight/styles/idea.dart';

import '../../drivers/connection_profile.dart';

/// Syntax highlighting for the SQL editor: the dialect's grammar, and a
/// light or dark palette following the app theme.
CodeHighlightTheme sqlHighlightTheme(DriverKind driver, Brightness brightness) {
  final (name, mode) = _language(driver);
  return CodeHighlightTheme(
    languages: {name: CodeHighlightThemeMode(mode: mode)},
    theme: _palette(brightness),
  );
}

(String, Mode) _language(DriverKind driver) => switch (driver) {
  DriverKind.sqlite || DriverKind.mariadb => ('sql', langSql),
  DriverKind.postgres => ('pgsql', langPgsql),
};

Map<String, TextStyle> _palette(Brightness brightness) =>
    brightness == Brightness.dark ? atomOneDarkTheme : ideaTheme;

final _highlighter = Highlight()
  ..registerLanguages({
    for (final driver in DriverKind.values)
      _language(driver).$1: _language(driver).$2,
  });

/// A text field's controller that colors SQL as the editor does.
class SqlHighlightController extends TextEditingController {
  SqlHighlightController(this.driver);

  final DriverKind driver;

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
    final renderer = TextSpanRenderer(
      style,
      _palette(Theme.of(context).brightness),
    );
    _highlighter
        .highlight(code: text, language: _language(driver).$1)
        .render(renderer);
    return renderer.span ?? TextSpan(text: text, style: style);
  }
}
