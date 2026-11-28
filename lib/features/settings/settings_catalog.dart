import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/controls.dart';
import '../../app/system_fonts.dart';
import '../../app/ui_scale.dart';
import '../../state/color_themes.dart';
import '../../state/settings.dart';
import '../query/result_panel.dart';
import 'font_choice.dart';

/// The groups the settings page lists on its left.
enum SettingsCategory {
  appearance('Appearance', Icons.palette_outlined),
  tabs('Tabs', Icons.tab_outlined),
  dataViews('Data views', Icons.grid_on_outlined),
  editor('SQL editor', Icons.code);

  const SettingsCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// One setting as the settings page shows and finds it.
class SettingEntry {
  const SettingEntry({
    required this.category,
    required this.title,
    required this.description,
    required this.options,
    required this.keywords,
    required this.control,
  });

  final SettingsCategory category;
  final String title;
  final String description;

  /// The values the control offers, as it shows them: a search for "dark"
  /// finds the theme.
  final List<String> options;

  /// Words that find the setting without being shown: "zoom" finds the
  /// interface scale.
  final List<String> keywords;

  /// Shows [settings]' value and passes a changed copy to [update].
  final Widget Function(AppSettings settings, ValueChanged<AppSettings> update)
  control;

  /// Whether every word of [query] occurs in the category, title,
  /// description, options or keywords, ignoring case. An empty query
  /// matches.
  bool matches(String query) {
    final words = searchWords(query);
    if (words.isEmpty) return true;
    final text = [
      category.label,
      title,
      description,
      ...options,
      ...keywords,
    ].join('\n').toLowerCase();
    return words.every(text.contains);
  }
}

/// The lowercase words of a settings search.
List<String> searchWords(String query) => query
    .toLowerCase()
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .toList();

const rowHeights = [22.0, 24.0, 26.0, 28.0, 32.0, 36.0];

String _percent(double scale) => '${(scale * 100).round()}%';

String _pageSize(int? rows) => rows == null ? 'All' : groupDigits(rows);

/// Every setting, in the order the page shows them.
final settingEntries = <SettingEntry>[
  SettingEntry(
    category: SettingsCategory.appearance,
    title: 'Theme',
    description: 'Light or dark colours, or whichever the system uses.',
    options: [for (final mode in ThemeMode.values) _themeLabel(mode)],
    keywords: const ['color', 'colour', 'dark mode', 'night', 'scheme'],
    control: (settings, update) => SegmentedButton<ThemeMode>(
      showSelectedIcon: false,
      segments: [
        for (final mode in ThemeMode.values)
          ButtonSegment(value: mode, label: Text(_themeLabel(mode))),
      ],
      selected: {settings.themeMode},
      onSelectionChanged: (s) => update(settings.copyWith(themeMode: s.single)),
    ),
  ),
  for (final brightness in const [Brightness.light, Brightness.dark])
    SettingEntry(
      category: SettingsCategory.appearance,
      title: '${_brightnessLabel(brightness)} colour scheme',
      description:
          'Colours of the interface, the data grid and the SQL editor in the '
          '${_brightnessLabel(brightness).toLowerCase()} theme.',
      options: [for (final t in ColorTheme.of(brightness)) t.label],
      keywords: const ['color', 'colour', 'palette', 'syntax', 'highlighting'],
      control: (settings, update) => _ColorThemeChoice(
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
  SettingEntry(
    category: SettingsCategory.appearance,
    title: 'High contrast',
    description:
        'Raises the contrast of text, lines and syntax colours in either '
        'colour scheme.',
    options: const [],
    keywords: const [
      'contrast',
      'accessibility',
      'a11y',
      'readability',
      'color',
      'colour',
    ],
    control: (settings, update) => Switch(
      value: settings.highContrast,
      onChanged: (v) => update(settings.copyWith(highContrast: v)),
    ),
  ),
  SettingEntry(
    category: SettingsCategory.appearance,
    title: 'Interface font',
    description:
        'Panels, tabs, menus and dialogs. System default is the desktop\'s '
        'interface font.',
    options: const ['System default'],
    keywords: _fontKeywords,
    control: (settings, update) => _FontSetting(
      value: settings.interfaceFont,
      system: (fonts) => fonts.interface,
      onChanged: (f) => update(settings.copyWith(interfaceFont: () => f)),
    ),
  ),
  SettingEntry(
    category: SettingsCategory.appearance,
    title: 'Interface font size',
    description:
        'Panels, tabs, menus and dialogs, from ${AppSettings.minFontSize} '
        'to ${AppSettings.maxFontSize}; tables and the SQL editor have their '
        'own.',
    options: const [],
    keywords: const ['text', 'typeface', 'points', 'bigger', 'smaller'],
    control: (settings, update) => NumberBox(
      value: settings.uiFontSize.round(),
      min: AppSettings.minFontSize,
      max: AppSettings.maxFontSize,
      onChanged: (v) => update(settings.copyWith(uiFontSize: v.toDouble())),
    ),
  ),
  SettingEntry(
    category: SettingsCategory.appearance,
    title: 'Interface scale',
    description:
        'The size of the whole interface. Ctrl+= and Ctrl+- zoom, Ctrl+0 '
        'resets.',
    options: [for (final s in UiScale.steps) _percent(s)],
    keywords: const ['zoom', 'magnify', 'dpi', 'bigger', 'smaller'],
    control: (settings, update) => SelectBox<double>(
      value: UiScale.steps.contains(settings.uiScale) ? settings.uiScale : null,
      items: [
        for (final s in UiScale.steps)
          DropdownMenuItem(value: s, child: Text(_percent(s))),
      ],
      onChanged: (v) => update(settings.copyWith(uiScale: v)),
    ),
  ),
  SettingEntry(
    category: SettingsCategory.tabs,
    title: 'Tab placement',
    description:
        'A row of tabs over the open tab, or a resizable column on the '
        'right.',
    options: [for (final p in TabPlacement.values) p.label],
    keywords: const ['position', 'layout', 'side', 'vertical', 'horizontal'],
    control: (settings, update) => SegmentedButton<TabPlacement>(
      showSelectedIcon: false,
      segments: [
        for (final p in TabPlacement.values)
          ButtonSegment(value: p, label: Text(p.label)),
      ],
      selected: {settings.tabPlacement},
      onSelectionChanged: (s) =>
          update(settings.copyWith(tabPlacement: s.single)),
    ),
  ),
  SettingEntry(
    category: SettingsCategory.dataViews,
    title: 'Font',
    description:
        'Text in the data grid. System default is the desktop\'s interface '
        'font.',
    options: const ['System default'],
    keywords: [..._fontKeywords, 'grid', 'table'],
    control: (settings, update) => _FontSetting(
      value: settings.gridFont,
      system: (fonts) => fonts.interface,
      onChanged: (f) => update(settings.copyWith(gridFont: () => f)),
    ),
  ),
  SettingEntry(
    category: SettingsCategory.dataViews,
    title: 'Font size',
    description:
        'Text in the data grid, from ${AppSettings.minFontSize} to '
        '${AppSettings.maxFontSize}; the SQL editor uses one point more.',
    options: const [],
    keywords: const ['text', 'typeface', 'points', 'bigger', 'smaller'],
    control: (settings, update) => NumberBox(
      value: settings.fontSize.round(),
      min: AppSettings.minFontSize,
      max: AppSettings.maxFontSize,
      onChanged: (v) => update(settings.copyWith(fontSize: v.toDouble())),
    ),
  ),
  SettingEntry(
    category: SettingsCategory.dataViews,
    title: 'Row height',
    description:
        'The height of a data grid row, in logical pixels; never less than '
        'the font size needs.',
    options: [for (final v in rowHeights) '${v.round()}'],
    keywords: const ['line', 'spacing', 'density', 'compact'],
    control: (settings, update) => _NumberChoice(
      value: settings.rowHeight,
      values: rowHeights,
      onChanged: (v) => update(settings.copyWith(rowHeight: v)),
    ),
  ),
  SettingEntry(
    category: SettingsCategory.dataViews,
    title: 'Page size',
    description:
        'Rows a query fetches before it pauses; a table tab can pick its '
        'own.',
    options: [for (final rows in AppSettings.pageSizes) _pageSize(rows)],
    keywords: const ['limit', 'fetch', 'pagination', 'paging', 'results'],
    control: (settings, update) => SelectBox<int>(
      // The items' values are indexes into the sizes: null, the size of
      // every row, would mean no item is picked.
      value: switch (AppSettings.pageSizes.indexOf(settings.pageSize)) {
        < 0 => null,
        final index => index,
      },
      items: [
        for (final (i, rows) in AppSettings.pageSizes.indexed)
          DropdownMenuItem(value: i, child: Text(_pageSize(rows))),
      ],
      onChanged: (i) =>
          update(settings.copyWith(pageSize: () => AppSettings.pageSizes[i])),
    ),
  ),
  SettingEntry(
    category: SettingsCategory.editor,
    title: 'Font',
    description:
        'The SQL editor and SQL elsewhere: filters, DDL, values. System '
        'default is the desktop\'s monospace font.',
    options: const ['System default'],
    keywords: [..._fontKeywords, 'console', 'code', 'monospace'],
    control: (settings, update) => _FontSetting(
      value: settings.editorFont,
      system: (fonts) => fonts.monospace ?? AppFonts.monospace,
      onChanged: (f) => update(settings.copyWith(editorFont: () => f)),
    ),
  ),
];

const _fontKeywords = ['typeface', 'family', 'text'];

/// A [FontChoice] that names the family the system's stands for.
class _FontSetting extends ConsumerWidget {
  const _FontSetting({
    required this.value,
    required this.system,
    required this.onChanged,
  });

  final String? value;
  final String? Function(SystemFonts fonts) system;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) => FontChoice(
    value: value,
    system: system(ref.watch(systemFontsProvider)),
    onChanged: onChanged,
  );
}

String _themeLabel(ThemeMode mode) => switch (mode) {
  ThemeMode.system => 'System',
  ThemeMode.light => 'Light',
  ThemeMode.dark => 'Dark',
};

String _brightnessLabel(Brightness brightness) => switch (brightness) {
  Brightness.light => 'Light',
  Brightness.dark => 'Dark',
};

/// The colour schemes for [brightness], each with a sample of its colours.
class _ColorThemeChoice extends StatelessWidget {
  const _ColorThemeChoice({
    required this.brightness,
    required this.value,
    required this.onChanged,
  });

  final Brightness brightness;
  final ColorTheme value;
  final ValueChanged<ColorTheme> onChanged;

  @override
  Widget build(BuildContext context) => SelectBox<ColorTheme>(
    value: value,
    items: [
      for (final t in ColorTheme.of(brightness))
        DropdownMenuItem(
          value: t,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PaletteSample(t.palette),
              const SizedBox(width: 8),
              Text(t.label),
            ],
          ),
        ),
    ],
    onChanged: onChanged,
  );
}

/// A scheme's background with dots of its accent and syntax colours.
class _PaletteSample extends StatelessWidget {
  const _PaletteSample(this.palette);

  final Palette palette;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
    decoration: BoxDecoration(
      color: palette.background,
      border: Border.all(color: palette.border),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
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
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
      ],
    ),
  );
}

class _NumberChoice extends StatelessWidget {
  const _NumberChoice({
    required this.value,
    required this.values,
    required this.onChanged,
  });

  final double value;
  final List<double> values;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => SelectBox<double>(
    value: values.contains(value) ? value : null,
    items: [
      for (final v in values)
        DropdownMenuItem(value: v, child: Text('${v.round()}')),
    ],
    onChanged: onChanged,
  );
}
