import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:re_highlight/languages/pgsql.dart';
import 'package:re_highlight/languages/sql.dart';
import 'package:re_highlight/re_highlight.dart';
import 'package:rose_ui/app_theme.dart';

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
  DriverKind.sqlite || DriverKind.mariadb => ('sql', langSql),
  DriverKind.postgres => ('pgsql', langPgsql),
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
    return highlightSql(context, driver, text, style: style);
  }
}
