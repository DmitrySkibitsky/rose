import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/gist_backup.dart';
import '../../state/keymap.dart';
import '../../state/settings.dart';
import '../query/result_panel.dart';
import 'about.dart';
import 'font_choice.dart';
import 'gist_backup.dart';
import 'keymap_settings.dart';
import 'privacy_policy.dart';
import 'report_problem.dart';
import 'settings_file.dart';
import 'updates.dart';

/// The groups the settings page lists on its left.
enum SettingsCategory(final IconData icon) {
  appearance(Icons.palette_outlined),
  tabs(Icons.tab_outlined),
  dataViews(Icons.grid_on_outlined),
  editor(Icons.code),
  keymap(Icons.keyboard_outlined),
  backup(Icons.settings_backup_restore),
  privacy(Icons.privacy_tip_outlined),
  about(Icons.info_outline);

  String label(AppLocalizations l) => switch (this) {
    appearance => l.settingsCategoryAppearance,
    tabs => l.settingsCategoryTabs,
    dataViews => l.settingsCategoryDataViews,
    editor => l.settingsCategoryEditor,
    keymap => l.settingsCategoryKeymap,
    backup => l.settingsCategoryBackup,
    privacy => l.settingsCategoryPrivacy,
    about => l.settingsCategoryAbout,
  };
}

/// One setting as the settings page shows and finds it, in one language.
class const SettingEntry({
  required final SettingsCategory category,
  required final String title,
  required final String description,

  /// The values the control offers, as it shows them: a search for "dark"
  /// finds the theme.
  required final List<String> options,

  /// Words that find the setting without being shown: "zoom" finds the
  /// interface scale.
  required final List<String> keywords,

  /// Shows the setting's value and saves a changed one.
  required final Widget Function(WidgetRef ref) control,

  /// The command whose shortcuts the entry edits.
  final CommandSpec? command,
}) {
  /// Whether every word of [query] occurs in the category, title,
  /// description, options or keywords of this entry or of [alsoIn] (the
  /// same setting in another language), ignoring case. An empty query
  /// matches.
  bool matches(String query, AppLocalizations l, {SettingEntry? alsoIn}) {
    final words = searchWords(query);
    if (words.isEmpty) return true;
    final text = [
      ..._searchText(l),
      if (alsoIn != null) ...alsoIn._searchText(englishStrings),
    ].join('\n').toLowerCase();
    return words.every(text.contains);
  }

  List<String> _searchText(AppLocalizations l) => [
    category.label(l),
    title,
    description,
    ...options,
    ...keywords,
  ];
}

/// The lowercase words of a settings search.
List<String> searchWords(String query) => query
    .toLowerCase()
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .toList();

/// The comma-separated search words of a translation.
List<String> _words(String keywords) => [
  for (final w in keywords.split(','))
    if (w.trim().isNotEmpty) w.trim(),
];

const rowHeights = [22.0, 24.0, 26.0, 28.0, 32.0, 36.0];

String _percent(double scale) => '${(scale * 100).round()}%';

String _pageSize(AppLocalizations l, int? rows) =>
    rows == null ? l.pageSizeAll : groupDigits(rows);

/// The settings found by [query], in the language of [l]. A word matches in
/// that language or in English: the English names of settings and values
/// find them in any language. The commands' entries show and find their
/// shortcuts in [keymap].
List<SettingEntry> findSettings(
  String query,
  AppLocalizations l, [
  Keymap keymap = defaultKeymap,
]) {
  final shown = settingEntries(l, keymap);
  final english = settingEntries(englishStrings, keymap);
  return [
    for (final (i, e) in shown.indexed)
      if (e.matches(query, l, alsoIn: english[i])) e,
  ];
}

/// The commands bound to [combo] in [keymap], as entries of the settings
/// in the language of [l].
List<SettingEntry> findShortcut(
  Shortcut combo,
  AppLocalizations l,
  Keymap keymap,
) => [
  for (final e in settingEntries(l, keymap))
    if (e.command case final command? when keymap.of(command).contains(combo))
      e,
];

/// Every setting in the language of [l], in the order the page shows them,
/// with the shortcuts of [keymap].
List<SettingEntry> settingEntries(
  AppLocalizations l, [
  Keymap keymap = defaultKeymap,
]) {
  final cached = _entries[l.localeName];
  if (cached != null && cached.$1 == keymap) return cached.$2;
  final entries = _build(l, keymap);
  _entries[l.localeName] = (keymap, entries);
  return entries;
}

final _entries = <String, (Keymap, List<SettingEntry>)>{};

/// A control of a shell setting, from its value and how to save a change.
Widget Function(WidgetRef) _shell(
  Widget Function(ShellSettings settings, ValueChanged<ShellSettings> update)
  build,
) =>
    (ref) => build(
      ref.watch(shellSettingsProvider),
      ref.read(shellSettingsProvider.notifier).update,
    );

/// A control of a rosebase setting ([DbSettings]).
Widget Function(WidgetRef) _db(
  Widget Function(DbSettings settings, ValueChanged<DbSettings> update) build,
) =>
    (ref) => build(
      ref.watch(dbSettingsProvider),
      ref.read(dbSettingsProvider.notifier).update,
    );

List<SettingEntry> _build(AppLocalizations l, Keymap keymap) => [
  SettingEntry(
    category: .appearance,
    title: l.settingLanguageTitle,
    description: l.settingLanguageDescription,
    options: [
      for (final language in AppLanguage.values)
        language.nativeName ?? l.systemDefault,
    ],
    keywords: _words(l.settingLanguageKeywords),
    control: _shell(
      (settings, update) => SelectBox<AppLanguage>(
        value: settings.language,
        choices: [
          for (final language in AppLanguage.values)
            Choice(
              language,
              language.nativeName ?? l.systemDefault,
              // The language's name in English and in the interface's.
              alsoMatches: '${language.name} ${englishStrings.systemDefault}',
            ),
        ],
        onChanged: (v) => update(settings.copyWith(language: v)),
      ),
    ),
  ),
  SettingEntry(
    category: .appearance,
    title: l.settingThemeTitle,
    description: l.settingThemeDescription,
    options: [for (final mode in ThemeMode.values) _themeLabel(l, mode)],
    keywords: _words(l.settingThemeKeywords),
    control: _shell(
      (settings, update) => SegmentedButton<ThemeMode>(
        showSelectedIcon: false,
        segments: [
          for (final mode in ThemeMode.values)
            ButtonSegment(value: mode, label: Text(_themeLabel(l, mode))),
        ],
        selected: {settings.themeMode},
        onSelectionChanged: (s) =>
            update(settings.copyWith(themeMode: s.single)),
      ),
    ),
  ),
  for (final brightness in const [Brightness.light, Brightness.dark])
    SettingEntry(
      category: .appearance,
      title: switch (brightness) {
        Brightness.light => l.settingLightSchemeTitle,
        Brightness.dark => l.settingDarkSchemeTitle,
      },
      description: switch (brightness) {
        Brightness.light => l.settingLightSchemeDescription,
        Brightness.dark => l.settingDarkSchemeDescription,
      },
      options: [for (final t in ColorTheme.of(brightness)) t.label],
      keywords: _words(l.settingSchemeKeywords),
      control: _shell(
        (settings, update) => _ColorThemeChoice(
          brightness: brightness,
          value: switch (brightness) {
            Brightness.light => settings.lightColorTheme,
            Brightness.dark => settings.darkColorTheme,
          },
          onChanged: (t) => update(switch (brightness) {
            Brightness.light => settings.copyWith(lightColorTheme: t),
            Brightness.dark => settings.copyWith(darkColorTheme: t),
          }),
        ),
      ),
    ),
  SettingEntry(
    category: .appearance,
    title: l.settingHighContrastTitle,
    description: l.settingHighContrastDescription,
    options: const [],
    keywords: _words(l.settingHighContrastKeywords),
    control: _shell(
      (settings, update) => Switch(
        value: settings.highContrast,
        onChanged: (v) => update(settings.copyWith(highContrast: v)),
      ),
    ),
  ),
  SettingEntry(
    category: .appearance,
    title: l.settingInterfaceFontTitle,
    description: l.settingInterfaceFontDescription,
    options: [l.fontBuiltIn, l.fontDesktop],
    keywords: _words(l.settingFontKeywords),
    control: _shell(
      (settings, update) => _FontSetting(
        value: settings.interfaceFont,
        builtIn: AppFonts.inter,
        desktop: (fonts) => fonts.interface,
        onChanged: (f) => update(settings.copyWith(interfaceFont: () => f)),
      ),
    ),
  ),
  SettingEntry(
    category: .appearance,
    title: l.settingInterfaceFontSizeTitle,
    description: l.settingInterfaceFontSizeDescription(
      ShellSettings.minFontSize,
      ShellSettings.maxFontSize,
    ),
    options: const [],
    keywords: _words(l.settingFontSizeKeywords),
    control: _shell(
      (settings, update) => NumberBox(
        value: settings.uiFontSize.round(),
        min: ShellSettings.minFontSize,
        max: ShellSettings.maxFontSize,
        onChanged: (v) => update(settings.copyWith(uiFontSize: v.toDouble())),
      ),
    ),
  ),
  SettingEntry(
    category: .appearance,
    title: l.settingInterfaceScaleTitle,
    description: switch ((
      keymap.primary(CommonCommand.zoomIn),
      keymap.primary(CommonCommand.zoomOut),
      keymap.primary(CommonCommand.zoomReset),
    )) {
      (final zoomIn?, final zoomOut?, final reset?) =>
        l.settingInterfaceScaleDescriptionWithKeys(
          zoomIn.label,
          zoomOut.label,
          reset.label,
        ),
      _ => l.settingInterfaceScaleDescription,
    },
    options: [for (final s in UiScale.steps) _percent(s)],
    keywords: _words(l.settingInterfaceScaleKeywords),
    control: _shell(
      (settings, update) => SelectBox<double>(
        value: UiScale.steps.contains(settings.uiScale)
            ? settings.uiScale
            : null,
        choices: [for (final s in UiScale.steps) Choice(s, _percent(s))],
        onChanged: (v) => update(settings.copyWith(uiScale: v)),
      ),
    ),
  ),
  SettingEntry(
    category: .tabs,
    title: l.settingTabPlacementTitle,
    description: l.settingTabPlacementDescription,
    options: [for (final p in TabPlacement.values) _placementLabel(l, p)],
    keywords: _words(l.settingTabPlacementKeywords),
    control: _shell(
      (settings, update) => SegmentedButton<TabPlacement>(
        showSelectedIcon: false,
        segments: [
          for (final p in TabPlacement.values)
            ButtonSegment(value: p, label: Text(_placementLabel(l, p))),
        ],
        selected: {settings.tabPlacement},
        onSelectionChanged: (s) =>
            update(settings.copyWith(tabPlacement: s.single)),
      ),
    ),
  ),
  SettingEntry(
    category: .dataViews,
    title: l.settingGridFontTitle,
    description: l.settingGridFontDescription,
    options: [l.fontBuiltIn, l.fontDesktop],
    keywords: [
      ..._words(l.settingFontKeywords),
      ..._words(l.settingGridFontKeywords),
    ],
    control: _db(
      (settings, update) => _FontSetting(
        value: settings.gridFont,
        builtIn: AppFonts.jetBrainsMono,
        desktop: (fonts) => fonts.monospace,
        onChanged: (f) => update(settings.copyWith(gridFont: () => f)),
      ),
    ),
  ),
  SettingEntry(
    category: .dataViews,
    title: l.settingGridFontSizeTitle,
    description: l.settingGridFontSizeDescription(
      ShellSettings.minFontSize,
      ShellSettings.maxFontSize,
    ),
    options: const [],
    keywords: _words(l.settingFontSizeKeywords),
    control: _db(
      (settings, update) => NumberBox(
        value: settings.fontSize.round(),
        min: ShellSettings.minFontSize,
        max: ShellSettings.maxFontSize,
        onChanged: (v) => update(settings.copyWith(fontSize: v.toDouble())),
      ),
    ),
  ),
  SettingEntry(
    category: .dataViews,
    title: l.settingRowHeightTitle,
    description: l.settingRowHeightDescription,
    options: [for (final v in rowHeights) '${v.round()}'],
    keywords: _words(l.settingRowHeightKeywords),
    control: _db(
      (settings, update) => _NumberChoice(
        value: settings.rowHeight,
        values: rowHeights,
        onChanged: (v) => update(settings.copyWith(rowHeight: v)),
      ),
    ),
  ),
  SettingEntry(
    category: .dataViews,
    title: l.settingPageSizeTitle,
    description: l.settingPageSizeDescription,
    options: [for (final rows in DbSettings.pageSizes) _pageSize(l, rows)],
    keywords: _words(l.settingPageSizeKeywords),
    control: _db(
      (settings, update) => SelectBox<int?>(
        value: settings.pageSize,
        choices: [
          for (final rows in DbSettings.pageSizes)
            Choice(rows, _pageSize(l, rows)),
        ],
        onChanged: (rows) => update(settings.copyWith(pageSize: () => rows)),
      ),
    ),
  ),
  SettingEntry(
    category: .editor,
    title: l.settingEditorFontTitle,
    description: l.settingEditorFontDescription,
    options: [l.fontBuiltIn, l.fontDesktop],
    keywords: [
      ..._words(l.settingFontKeywords),
      ..._words(l.settingEditorFontKeywords),
    ],
    control: _db(
      (settings, update) => _FontSetting(
        value: settings.editorFont,
        builtIn: AppFonts.jetBrainsMono,
        desktop: (fonts) => fonts.monospace,
        onChanged: (f) => update(settings.copyWith(editorFont: () => f)),
      ),
    ),
  ),
  for (final command in keymap.commands)
    SettingEntry(
      category: .keymap,
      title: commandTitle(l, command),
      description: commandDescription(l, command),
      options: [for (final combo in keymap.of(command)) combo.label],
      keywords: _words(l.keymapKeywords),
      command: command,
      control: _shell(
        (settings, update) => CommandShortcuts(
          command: command,
          keymap: settings.keymap,
          onChanged: (k) => update(settings.copyWith(keymap: k)),
        ),
      ),
    ),
  _privacyPolicy(l, .privacy),
  SettingEntry(
    category: .backup,
    title: l.settingSettingsFileTitle,
    description: l.settingSettingsFileDescription,
    options: const [],
    keywords: _words(l.settingSettingsFileKeywords),
    control: (_) => const SettingsFileSetting(),
  ),
  if (gitHubClientId.isNotEmpty)
    SettingEntry(
      category: .backup,
      title: l.settingGistTitle,
      description: l.settingGistDescription,
      options: const [],
      keywords: _words(l.settingGistKeywords),
      control: (_) => const GistBackupSetting(),
    ),
  SettingEntry(
    category: .about,
    title: l.settingVersionTitle,
    description: l.settingVersionDescription,
    options: const [],
    keywords: _words(l.settingVersionKeywords),
    control: (_) => const VersionInfo(),
  ),
  SettingEntry(
    category: .about,
    title: l.settingUpdatesTitle,
    description: l.settingUpdatesDescription,
    options: const [],
    keywords: _words(l.settingUpdatesKeywords),
    control: _shell(
      (settings, update) => UpdateSetting(
        enabled: settings.checkForUpdates,
        onChanged: (v) => update(settings.copyWith(checkForUpdates: v)),
      ),
    ),
  ),
  SettingEntry(
    category: .about,
    title: l.settingChangelogTitle,
    description: l.settingChangelogDescription,
    options: const [],
    keywords: _words(l.settingChangelogKeywords),
    control: (_) => const OpenLinkButton(.changelog),
  ),
  SettingEntry(
    category: .about,
    title: l.settingReportProblemTitle,
    description: l.settingReportProblemDescription,
    options: const [],
    keywords: _words(l.settingReportProblemKeywords),
    control: (_) => const ReportProblemButton(),
  ),
  SettingEntry(
    category: .about,
    title: l.settingIssuesTitle,
    description: l.settingIssuesDescription,
    options: const [],
    keywords: _words(l.settingIssuesKeywords),
    control: (_) => const OpenLinkButton(.issues),
  ),
  SettingEntry(
    category: .about,
    title: l.settingLicencesTitle,
    description: l.settingLicencesDescription,
    options: const [],
    keywords: _words(l.settingLicencesKeywords),
    control: (_) => const LicencesButton(),
  ),
  _privacyPolicy(l, .about),
];

/// The policy has a category of its own, and About links to it too.
SettingEntry _privacyPolicy(AppLocalizations l, SettingsCategory category) =>
    SettingEntry(
      category: category,
      title: l.settingPrivacyPolicyTitle,
      description: l.settingPrivacyPolicyDescription,
      options: const [],
      keywords: _words(l.settingPrivacyPolicyKeywords),
      control: (_) => const ReadPrivacyPolicyButton(),
    );

/// A [FontChoice] that offers the desktop's family for its use.
class const _FontSetting({
  required final String? value,
  required final String builtIn,
  required final String? Function(SystemFonts fonts) desktop,
  required final ValueChanged<String?> onChanged,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => FontChoice(
    value: value,
    builtIn: builtIn,
    desktop: desktop(ref.watch(systemFontsProvider)),
    onChanged: onChanged,
  );
}

String _themeLabel(AppLocalizations l, ThemeMode mode) => switch (mode) {
  .system => l.themeModeSystem,
  .light => l.themeModeLight,
  .dark => l.themeModeDark,
};

String _placementLabel(AppLocalizations l, TabPlacement placement) =>
    switch (placement) {
      .top => l.tabPlacementTop,
      .right => l.tabPlacementRight,
    };

/// The colour schemes for [brightness], each with a sample of its colours.
class const _ColorThemeChoice({
  required final Brightness brightness,
  required final ColorTheme value,
  required final ValueChanged<ColorTheme> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SelectBox<ColorTheme>(
    value: value,
    choices: [
      for (final t in ColorTheme.of(brightness))
        Choice(t, t.label, leading: _PaletteSample(t.palette)),
    ],
    onChanged: onChanged,
  );
}

/// A scheme's background with dots of its accent and syntax colours.
class const _PaletteSample(final Palette palette) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
    decoration: BoxDecoration(
      color: palette.background,
      border: Border.all(color: palette.border),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Row(
      mainAxisSize: .min,
      spacing: 3,
      children: [
        for (final color in [
          palette.accent,
          palette.keyword,
          palette.string,
          palette.number,
        ])
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: .circle),
          ),
      ],
    ),
  );
}

class const _NumberChoice({
  required final double value,
  required final List<double> values,
  required final ValueChanged<double> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SelectBox<double>(
    value: values.contains(value) ? value : null,
    choices: [for (final v in values) Choice(v, '${v.round()}')],
    onChanged: onChanged,
  );
}
