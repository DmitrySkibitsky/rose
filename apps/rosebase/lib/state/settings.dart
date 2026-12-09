import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rose_shell/rose_shell.dart';

import 'profiles.dart';

export 'package:rose_shell/rose_shell.dart'
    show
        AppLanguage,
        ShellSettings,
        ShellSettingsNotifier,
        TabPlacement,
        keymapProvider,
        shellSettingsProvider;

/// Rosebase's settings besides the shell's [ShellSettings], saved in the
/// app database as they change.
class const DbSettings({
  /// Font families of the data grid and the SQL editor; null is the
  /// system's (the desktop's interface font for the grid, its monospace
  /// font for the editor).
  final String? gridFont,
  final String? editorFont,

  /// Grid text size; the SQL editor uses one point more.
  final double fontSize = defaultFontSize,
  final double rowHeight = defaultRowHeight,

  /// Rows a query fetches before it pauses, and per **Fetch more**; null
  /// fetches every row. A table tab can pick its own.
  final int? pageSize = defaultPageSize,
}) {
  static const defaultFontSize = 13.0;
  static const defaultRowHeight = 28.0;
  static const defaultPageSize = 1000;

  /// The page sizes the settings and a table's toolbar offer; null fetches
  /// every row.
  static const pageSizes = <int?>[100, 500, 1000, 10000, 100000, null];

  DbSettings copyWith({
    String? Function()? gridFont,
    String? Function()? editorFont,
    double? fontSize,
    double? rowHeight,
    int? Function()? pageSize,
  }) => DbSettings(
    gridFont: gridFont == null ? this.gridFont : gridFont(),
    editorFont: editorFont == null ? this.editorFont : editorFont(),
    fontSize: fontSize ?? this.fontSize,
    rowHeight: rowHeight ?? this.rowHeight,
    pageSize: pageSize == null ? this.pageSize : pageSize(),
  );
}

final dbSettingsProvider = NotifierProvider<DbSettingsNotifier, DbSettings>(
  DbSettingsNotifier.new,
);

class DbSettingsNotifier() extends Notifier<DbSettings> {
  /// How the setting stores a page size of every row.
  static const _everyRow = 'all';

  @override
  DbSettings build() {
    final db = ref.watch(appDatabaseProvider);
    return DbSettings(
      gridFont: ShellSettings.parseFamily(db.setting('grid_font')),
      editorFont: ShellSettings.parseFamily(db.setting('editor_font')),
      fontSize: ShellSettings.parseFontSize(
        db.setting('font_size'),
        DbSettings.defaultFontSize,
      ),
      rowHeight:
          double.tryParse(db.setting('row_height') ?? '') ??
          DbSettings.defaultRowHeight,
      pageSize: switch (db.setting('page_size')) {
        _everyRow => null,
        final rows => int.tryParse(rows ?? '') ?? DbSettings.defaultPageSize,
      },
    );
  }

  void update(DbSettings settings) {
    ref.read(appDatabaseProvider)
      ..setSetting('grid_font', settings.gridFont ?? '')
      ..setSetting('editor_font', settings.editorFont ?? '')
      ..setSetting('font_size', '${settings.fontSize}')
      ..setSetting('row_height', '${settings.rowHeight}')
      ..setSetting('page_size', '${settings.pageSize ?? _everyRow}');
    state = settings;
  }
}
