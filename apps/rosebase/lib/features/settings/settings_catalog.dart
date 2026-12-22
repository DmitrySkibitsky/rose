import 'package:flutter/foundation.dart';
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
  explorer(Icons.account_tree_outlined),
  dataViews(Icons.grid_on_outlined),
  editor(Icons.code),
  keymap(Icons.keyboard_outlined),
  backup(Icons.settings_backup_restore),
  privacy(Icons.privacy_tip_outlined),
  about(Icons.info_outline);

  String label(AppLocalizations l) => switch (this) {
    appearance => l.settingsCategoryAppearance,
    tabs => l.settingsCategoryTabs,
    explorer => l.settingsCategoryExplorer,
    dataViews => l.settingsCategoryDataViews,
    editor => l.settingsCategoryEditor,
    keymap => l.settingsCategoryKeymap,
    backup => l.settingsCategoryBackup,
    privacy => l.settingsCategoryPrivacy,
    about => l.settingsCategoryAbout,
  };

  /// Under the category's title on its page.
  String description(AppLocalizations l) => switch (this) {
    appearance => l.settingsAppearanceDescription,
    tabs => l.settingsTabsDescription,
    explorer => l.settingsExplorerDescription,
    dataViews => l.settingsDataViewsDescription,
    editor => l.settingsEditorDescription,
    keymap => l.settingsKeymapDescription,
    backup => l.settingsBackupDescription,
    privacy => l.settingsPrivacyDescription,
    about => l.settingsAboutDescription,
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

  /// Whether the setting differs from its default; null for an entry that
  /// has none (a button, a link).
  final bool Function(WidgetRef ref)? changed,

  /// Gives the setting its default back.
  final void Function(WidgetRef ref)? reset,

  /// The control takes the row's width under the text, such as the colour
  /// schemes' cards.
  final bool wide = false,

  /// Why the setting does not apply now, which leaves its control shown
  /// but off with the reason under it; null while it applies.
  final String? Function(WidgetRef ref)? disabledBecause,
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

/// Whether a shell setting, as [value] reads it, differs from its default.
bool Function(WidgetRef) _shellChanged(Object? Function(ShellSettings) value) =>
    (ref) {
      final settings = ref.watch(shellSettingsProvider);
      return value(settings) != value(ShellSettings(keymap: settings.keymap));
    };

/// Gives a shell setting its default back: [restore] copies it from the
/// defaults into the settings.
void Function(WidgetRef) _shellReset(
  ShellSettings Function(ShellSettings settings, ShellSettings defaults)
  restore,
) => (ref) {
  final settings = ref.read(shellSettingsProvider);
  ref
      .read(shellSettingsProvider.notifier)
      .update(restore(settings, ShellSettings(keymap: settings.keymap)));
};

bool Function(WidgetRef) _dbChanged(Object? Function(DbSettings) value) =>
    (ref) => value(ref.watch(dbSettingsProvider)) != value(const DbSettings());

void Function(WidgetRef) _dbReset(
  DbSettings Function(DbSettings settings, DbSettings defaults) restore,
) =>
    (ref) => ref
        .read(dbSettingsProvider.notifier)
        .update(restore(ref.read(dbSettingsProvider), const DbSettings()));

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
    changed: _shellChanged((s) => s.language),
    reset: _shellReset((s, d) => s.copyWith(language: d.language)),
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
    changed: _shellChanged((s) => s.themeMode),
    reset: _shellReset((s, d) => s.copyWith(themeMode: d.themeMode)),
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
      wide: true,
      changed: _shellChanged(
        (s) => switch (brightness) {
          Brightness.light => s.lightColorTheme,
          Brightness.dark => s.darkColorTheme,
        },
      ),
      reset: _shellReset(
        (s, d) => switch (brightness) {
          Brightness.light => s.copyWith(lightColorTheme: d.lightColorTheme),
          Brightness.dark => s.copyWith(darkColorTheme: d.darkColorTheme),
        },
      ),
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
    changed: _shellChanged((s) => s.highContrast),
    reset: _shellReset((s, d) => s.copyWith(highContrast: d.highContrast)),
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
    changed: _shellChanged((s) => s.interfaceFont),
    reset: _shellReset(
      (s, d) => s.copyWith(interfaceFont: () => d.interfaceFont),
    ),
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
    changed: _shellChanged((s) => s.uiFontSize),
    reset: _shellReset((s, d) => s.copyWith(uiFontSize: d.uiFontSize)),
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
    changed: _shellChanged((s) => s.uiScale),
    reset: _shellReset((s, d) => s.copyWith(uiScale: d.uiScale)),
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
    category: .appearance,
    title: l.settingWindowButtonsTitle,
    description: l.settingWindowButtonsDescription,
    options: [for (final b in WindowButton.values) _windowButtonLabel(l, b)],
    keywords: _words(l.settingWindowButtonsKeywords),
    // A set compares by identity: compare what is stored.
    changed: _shellChanged((s) => s.toStored()[ShellSetting.windowButtons]),
    reset: _shellReset((s, d) => s.copyWith(windowButtons: d.windowButtons)),
    disabledBecause: (ref) =>
        ref.watch(ownTitleBarProvider) && defaultTargetPlatform != .macOS
        ? null
        : l.settingWindowButtonsDesktopBar,
    control: _shell(
      (settings, update) => SegmentedButton<WindowButton>(
        // A tick would widen the button it marks.
        showSelectedIcon: false,
        multiSelectionEnabled: true,
        emptySelectionAllowed: true,
        segments: [
          for (final b in WindowButton.values)
            ButtonSegment(value: b, label: Text(_windowButtonLabel(l, b))),
        ],
        selected: settings.windowButtons,
        onSelectionChanged: (s) => update(settings.copyWith(windowButtons: s)),
      ),
    ),
  ),
  SettingEntry(
    category: .tabs,
    title: l.settingTabPlacementTitle,
    description: l.settingTabPlacementDescription,
    options: [for (final p in TabPlacement.values) _placementLabel(l, p)],
    keywords: _words(l.settingTabPlacementKeywords),
    changed: _shellChanged((s) => s.tabPlacement),
    reset: _shellReset((s, d) => s.copyWith(tabPlacement: d.tabPlacement)),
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
    category: .tabs,
    title: l.settingGroupTabsTitle,
    description: l.settingGroupTabsDescription,
    options: const [],
    keywords: _words(l.settingGroupTabsKeywords),
    changed: _dbChanged((s) => s.groupTabs),
    reset: _dbReset((s, d) => s.copyWith(groupTabs: d.groupTabs)),
    disabledBecause: (ref) =>
        ref.watch(shellSettingsProvider.select((s) => s.tabPlacement)) == .right
        ? null
        : l.settingGroupTabsOnlyInColumn,
    control: _db(
      (settings, update) => Switch(
        value: settings.groupTabs,
        onChanged: (v) => update(settings.copyWith(groupTabs: v)),
      ),
    ),
  ),
  SettingEntry(
    category: .explorer,
    title: l.settingGroupTablesTitle,
    description: l.settingGroupTablesDescription,
    options: const [],
    keywords: _words(l.settingGroupTablesKeywords),
    changed: _dbChanged((s) => s.groupTables),
    reset: _dbReset((s, d) => s.copyWith(groupTables: d.groupTables)),
    control: _db(
      (settings, update) => Switch(
        value: settings.groupTables,
        onChanged: (v) => update(settings.copyWith(groupTables: v)),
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
    changed: _dbChanged((s) => s.gridFont),
    reset: _dbReset((s, d) => s.copyWith(gridFont: () => d.gridFont)),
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
    changed: _dbChanged((s) => s.fontSize),
    reset: _dbReset((s, d) => s.copyWith(fontSize: d.fontSize)),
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
    changed: _dbChanged((s) => s.rowHeight),
    reset: _dbReset((s, d) => s.copyWith(rowHeight: d.rowHeight)),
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
    changed: _dbChanged((s) => s.pageSize),
    reset: _dbReset((s, d) => s.copyWith(pageSize: () => d.pageSize)),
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
    category: .dataViews,
    title: l.settingConfirmSubmitTitle,
    description: l.settingConfirmSubmitDescription,
    options: const [],
    keywords: _words(l.settingConfirmSubmitKeywords),
    changed: _dbChanged((s) => s.confirmSubmit),
    reset: _dbReset((s, d) => s.copyWith(confirmSubmit: d.confirmSubmit)),
    control: _db(
      (settings, update) => Switch(
        value: settings.confirmSubmit,
        onChanged: (v) => update(settings.copyWith(confirmSubmit: v)),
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
    changed: _dbChanged((s) => s.editorFont),
    reset: _dbReset((s, d) => s.copyWith(editorFont: () => d.editorFont)),
    control: _db(
      (settings, update) => _FontSetting(
        value: settings.editorFont,
        builtIn: AppFonts.jetBrainsMono,
        desktop: (fonts) => fonts.monospace,
        onChanged: (f) => update(settings.copyWith(editorFont: () => f)),
      ),
    ),
  ),
  SettingEntry(
    category: .editor,
    title: l.settingSoftWrapTitle,
    description: l.settingSoftWrapDescription,
    options: const [],
    keywords: _words(l.settingSoftWrapKeywords),
    changed: _dbChanged((s) => s.softWrap),
    reset: _dbReset((s, d) => s.copyWith(softWrap: d.softWrap)),
    control: _db(
      (settings, update) => Switch(
        value: settings.softWrap,
        onChanged: (v) => update(settings.copyWith(softWrap: v)),
      ),
    ),
  ),
  SettingEntry(
    category: .editor,
    title: l.settingInlineHintsTitle,
    description: l.settingInlineHintsDescription,
    options: const [],
    keywords: _words(l.settingInlineHintsKeywords),
    changed: _dbChanged((s) => s.inlineHints),
    reset: _dbReset((s, d) => s.copyWith(inlineHints: d.inlineHints)),
    control: _db(
      (settings, update) => Switch(
        value: settings.inlineHints,
        onChanged: (v) => update(settings.copyWith(inlineHints: v)),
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
      changed: (ref) => ref.watch(
        shellSettingsProvider.select((s) => s.keymap.isChanged(command)),
      ),
      reset: (ref) {
        final settings = ref.read(shellSettingsProvider);
        ref
            .read(shellSettingsProvider.notifier)
            .update(settings.copyWith(keymap: settings.keymap.reset(command)));
      },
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
    changed: _shellChanged((s) => s.checkForUpdates),
    reset: _shellReset(
      (s, d) => s.copyWith(checkForUpdates: d.checkForUpdates),
    ),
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

/// The button's name as its tooltip gives it, in the language of [l].
String _windowButtonLabel(AppLocalizations l, WindowButton button) {
  final ui = lookupUiLocalizations(Locale(l.localeName));
  return switch (button) {
    .minimize => ui.minimizeWindow,
    .maximize => ui.maximizeWindow,
    .close => ui.closeWindow,
  };
}

String _placementLabel(AppLocalizations l, TabPlacement placement) =>
    switch (placement) {
      .top => l.tabPlacementTop,
      .right => l.tabPlacementRight,
    };

/// The colour schemes for [brightness], each a card with a sample of its
/// colours; the chosen one ringed in the accent colour.
class const _ColorThemeChoice({
  required final Brightness brightness,
  required final ColorTheme value,
  required final ValueChanged<ColorTheme> onChanged,
}) extends StatelessWidget {
  static const _columns = 3;
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - (_columns - 1) * _gap) / _columns;
      return Wrap(
        spacing: _gap,
        runSpacing: _gap,
        children: [
          for (final t in ColorTheme.of(brightness))
            SizedBox(
              width: width,
              child: _SchemeCard(
                theme: t,
                chosen: t == value,
                onTap: () => onChanged(t),
              ),
            ),
        ],
      );
    },
  );
}

/// A scheme as a small window: its side panel, lines of its text and
/// accent colours, and its name under it.
class const _SchemeCard({
  required final ColorTheme theme,
  required final bool chosen,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final p = theme.palette;
    Widget bar(Color color, double share) => FractionallySizedBox(
      widthFactor: share,
      alignment: Alignment.centerLeft,
      child: Container(
        height: 6,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: chosen,
      label: theme.label,
      excludeSemantics: true,
      child: Material(
        color: shades.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
          side: chosen
              ? BorderSide(color: shades.accent, width: 2)
              : BorderSide(color: shades.line),
        ),
        clipBehavior: .antiAlias,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                Container(
                  height: 64,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: p.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    crossAxisAlignment: .stretch,
                    spacing: 6,
                    children: [
                      Expanded(
                        flex: 26,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: p.panel,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 74,
                        child: Column(
                          spacing: 5,
                          children: [
                            bar(p.foreground, 0.7),
                            bar(p.accent, 0.45),
                            bar(p.function, 0.6),
                            bar(p.keyword, 0.35),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        theme.label,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(fontWeight: .w500, color: shades.text),
                      ),
                    ),
                    if (chosen)
                      Icon(Icons.check, size: 15, color: shades.accent),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
