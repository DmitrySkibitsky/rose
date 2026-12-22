import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_spec.dart';
import 'app_version.dart';
import 'settings.dart';
import 'shell_database.dart';

/// A setting that a settings file carries
/// (`docs/architecture/003-state.md#settings-files`). The settings table
/// also keeps what must stay on this computer, such as the window's place
/// and the tree's open nodes, which name schemas and tables: only what is
/// listed travels.
abstract interface class PortableSetting() {
  /// Its key in the settings table, and in the file.
  String get storageKey;

  /// Whether it is stored as JSON, which the file carries as JSON rather
  /// than as a string.
  bool get isJson;
}

/// The shell's settings, as `ShellSettings` stores them.
enum ShellSetting(
  @override final String storageKey, {
  @override final bool isJson = false,
}) implements PortableSetting {
  language('language'),
  theme('theme'),
  lightColorTheme('light_color_theme'),
  darkColorTheme('dark_color_theme'),
  highContrast('high_contrast'),
  interfaceFont('interface_font'),
  uiFontSize('ui_font_size'),
  uiScale('ui_scale'),
  tabPlacement('tab_placement'),
  checkForUpdates('check_for_updates'),
  windowButtons('window_buttons'),
  keymap('keymap', isJson: true),
}

/// Settings that are read and stored together, such as one notifier's.
abstract interface class PortableSettings() {
  /// In the order an import lists what it changes.
  List<PortableSetting> get settings;

  /// The stored text of every one of [settings] for the settings that
  /// [stored] gives, by [PortableSetting.storageKey], read as the app reads
  /// them: two stores that the app reads as the same settings give the same
  /// map, whatever text, defaults or wrong values they held.
  Map<PortableSetting, String> normalize(
    String? Function(String key) stored,
    AppSpec spec,
  );
}

/// The shell's settings: [ShellSettings].
final class const ShellPortableSettings() implements PortableSettings {
  @override
  List<PortableSetting> get settings => ShellSetting.values;

  @override
  Map<PortableSetting, String> normalize(
    String? Function(String key) stored,
    AppSpec spec,
  ) => ShellSettings.read(stored, spec.commands).toStored();
}

/// The settings of the running app that a file carries: the shell's, then
/// the app's ([AppSpec.settings]), each as [stored] gives it, normalized
/// ([PortableSettings.normalize]).
Map<PortableSetting, String> _portable(
  String? Function(String key) stored,
  AppSpec spec,
) => {
  for (final group in [const ShellPortableSettings(), ?spec.settings])
    ...group.normalize(stored, spec),
};

/// A settings file was not read: why.
sealed class const SettingsFileRefused() implements Exception;

/// Not JSON, or not a settings file's.
final class const NotSettingsFile() extends SettingsFileRefused;

/// The settings of another app of the family.
final class const OtherAppsSettings(final String app)
    extends SettingsFileRefused;

/// Written by a newer version of the app, in a format this one does not
/// know: [appVersion] or newer reads it.
final class const NewerSettingsFile(final String appVersion)
    extends SettingsFileRefused;

/// An app's portable settings as a file carries them: [values] holds what
/// is set, by [PortableSetting.storageKey]; a setting that is not there has
/// its default.
final class const SettingsFile({
  required final String app,
  required final String appVersion,
  required final Map<String, Object?> values,
}) {
  /// The version of the file's layout. A change that an older app would
  /// read wrong raises it and adds a step to [_migrations].
  static const format = 1;

  /// Each lifts [values] from format `i + 1` to `i + 2`.
  static const List<Map<String, Object?> Function(Map<String, Object?>)>
  _migrations = [];

  String encode() =>
      '${const JsonEncoder.withIndent('  ').convert({'format': format, 'app': app, 'appVersion': appVersion, 'settings': values})}\n';

  /// Reads a file written by [app] in this format or an older one.
  ///
  /// Throws a [SettingsFileRefused].
  static SettingsFile decode(String text, {required String app}) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const NotSettingsFile();
    }
    if (json
        case {
          'format': final int fileFormat,
          'app': final String fileApp,
          'appVersion': final String appVersion,
          'settings': final Map<String, Object?> values,
        }
        when fileFormat >= 1) {
      if (fileApp != app) throw OtherAppsSettings(fileApp);
      if (fileFormat > format) throw NewerSettingsFile(appVersion);
      return SettingsFile(
        app: fileApp,
        appVersion: appVersion,
        values: _migrations
            .skip(fileFormat - 1)
            .fold(values, (values, migrate) => migrate(values)),
      );
    }
    throw const NotSettingsFile();
  }
}

/// [settings] as a [SettingsFile] holds them: JSON ones as JSON.
Map<String, Object?> _fileValues(Map<PortableSetting, String> settings) => {
  for (final MapEntry(key: setting, :value) in settings.entries)
    setting.storageKey: setting.isJson ? jsonDecode(value) : value,
};

/// Reads [file]'s value of a setting as the settings table would hold it.
String? Function(String key) _storedIn(SettingsFile file) =>
    (key) => switch (file.values[key]) {
      final String text => text,
      // A JSON setting's value, or a wrong one, which reads as its default.
      null => null,
      final json => jsonEncode(json),
    };

/// Grows with every change of the settings from a file, so that what read
/// them from the database reads them again.
final settingsImportsProvider = NotifierProvider<SettingsImports, int>(
  SettingsImports.new,
);

class SettingsImports() extends Notifier<int> {
  @override
  int build() => 0;

  void changed() => state++;
}

/// The settings file of the running app, and the import of one, which
/// keeps the settings it replaced to go back to. The state is whether
/// there are such settings.
final settingsTransferProvider =
    NotifierProvider<SettingsTransferNotifier, bool>(
      SettingsTransferNotifier.new,
    );

class SettingsTransferNotifier() extends Notifier<bool> {
  /// What the last import replaced, as a settings file.
  static const _beforeImportKey = 'settings_before_import';

  @override
  bool build() =>
      ref.watch(shellDatabaseProvider).setting(_beforeImportKey) != null;

  /// The app's settings as they are now.
  SettingsFile export() => SettingsFile(
    app: ref.read(appSpecProvider).name,
    appVersion: ref.read(appVersionProvider).version,
    values: _fileValues(_current()),
  );

  /// The settings that importing [file] would change, in the order the
  /// app lists them.
  List<PortableSetting> changesOf(SettingsFile file) {
    final current = _current();
    return [
      for (final MapEntry(key: setting, :value) in _read(file).entries)
        if (current[setting] != value) setting,
    ];
  }

  Map<PortableSetting, String> _current() => _portable(
    ref.read(shellDatabaseProvider).setting,
    ref.read(appSpecProvider),
  );

  Map<PortableSetting, String> _read(SettingsFile file) =>
      _portable(_storedIn(file), ref.read(appSpecProvider));

  /// Takes the settings of [file], keeping those it replaces for
  /// [restore].
  void import(SettingsFile file) {
    ref
        .read(shellDatabaseProvider)
        .setSetting(_beforeImportKey, export().encode());
    _write(file);
    state = true;
  }

  /// Goes back to the settings the last import replaced.
  void restore() {
    final db = ref.read(shellDatabaseProvider);
    final stored = db.setting(_beforeImportKey);
    if (stored == null) return;
    // Written by this app, so it is read as this app's.
    _write(SettingsFile.decode(stored, app: ref.read(appSpecProvider).name));
    db.removeSetting(_beforeImportKey);
    state = false;
  }

  void _write(SettingsFile file) {
    final db = ref.read(shellDatabaseProvider);
    for (final MapEntry(key: setting, :value) in _read(file).entries) {
      db.setSetting(setting.storageKey, value);
    }
    ref.read(settingsImportsProvider.notifier).changed();
  }
}
