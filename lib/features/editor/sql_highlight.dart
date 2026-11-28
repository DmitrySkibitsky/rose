import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:re_highlight/languages/pgsql.dart';
import 'package:re_highlight/languages/sql.dart';
import 'package:re_highlight/styles/atom-one-dark.dart';
import 'package:re_highlight/styles/idea.dart';

import '../../drivers/connection_profile.dart';

/// Syntax highlighting for the SQL editor: the dialect's grammar, and a
/// light or dark palette following the app theme.
CodeHighlightTheme sqlHighlightTheme(DriverKind driver, Brightness brightness) {
  final language = switch (driver) {
    DriverKind.sqlite || DriverKind.mariadb => 'sql',
    DriverKind.postgres => 'pgsql',
  };
  return CodeHighlightTheme(
    languages: {
      language: CodeHighlightThemeMode(
        mode: driver == DriverKind.postgres ? langPgsql : langSql,
      ),
    },
    theme: brightness == Brightness.dark ? atomOneDarkTheme : ideaTheme,
  );
}
