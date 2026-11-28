import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ui_scale.dart';
import '../../state/settings.dart';
import '../query/result_panel.dart';

Future<void> showSettingsDialog(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const SettingsDialog());

/// The app's settings; every change applies and is saved at once.
class SettingsDialog extends ConsumerWidget {
  const SettingsDialog({super.key});

  static const fontSizes = [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 18.0];
  static const rowHeights = [22.0, 24.0, 26.0, 28.0, 32.0, 36.0];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    void update(AppSettings next) =>
        ref.read(settingsProvider.notifier).update(next);

    return AlertDialog(
      title: const Text('Settings'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(child: Text('Interface scale')),
                DropdownButton<double>(
                  value: UiScale.steps.contains(settings.uiScale)
                      ? settings.uiScale
                      : null,
                  items: [
                    for (final s in UiScale.steps)
                      DropdownMenuItem(
                        value: s,
                        child: Text('${(s * 100).round()}%'),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) update(settings.copyWith(uiScale: v));
                  },
                ),
              ],
            ),
            Text(
              'Ctrl+= and Ctrl+- zoom, Ctrl+0 resets',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            const Text('Theme'),
            const SizedBox(height: 8),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (s) =>
                  update(settings.copyWith(themeMode: s.single)),
            ),
            const SizedBox(height: 20),
            const Text('Tabs'),
            const SizedBox(height: 8),
            SegmentedButton<TabPlacement>(
              segments: const [
                ButtonSegment(value: TabPlacement.top, label: Text('Top')),
                ButtonSegment(value: TabPlacement.right, label: Text('Right')),
              ],
              selected: {settings.tabPlacement},
              onSelectionChanged: (s) =>
                  update(settings.copyWith(tabPlacement: s.single)),
            ),
            const SizedBox(height: 20),
            _Choice(
              label: 'Font size',
              value: settings.fontSize,
              values: fontSizes,
              onChanged: (v) => update(settings.copyWith(fontSize: v)),
            ),
            const SizedBox(height: 12),
            _Choice(
              label: 'Row height',
              value: settings.rowHeight,
              values: rowHeights,
              onChanged: (v) => update(settings.copyWith(rowHeight: v)),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(child: Text('Page size')),
                // The items' values are indexes into the sizes: null, the
                // size of every row, would mean no item is picked.
                DropdownButton<int>(
                  value: switch (AppSettings.pageSizes.indexOf(
                    settings.pageSize,
                  )) {
                    < 0 => null,
                    final index => index,
                  },
                  items: [
                    for (final (i, rows) in AppSettings.pageSizes.indexed)
                      DropdownMenuItem(
                        value: i,
                        child: Text(rows == null ? 'All' : groupDigits(rows)),
                      ),
                  ],
                  onChanged: (i) {
                    if (i == null) return;
                    update(
                      settings.copyWith(
                        pageSize: () => AppSettings.pageSizes[i],
                      ),
                    );
                  },
                ),
              ],
            ),
            Text(
              'Rows a query fetches before it pauses; a table tab can pick '
              'its own',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
  });

  final String label;
  final double value;
  final List<double> values;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        DropdownButton<double>(
          value: values.contains(value) ? value : null,
          items: [
            for (final v in values)
              DropdownMenuItem(value: v, child: Text('${v.round()}')),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );
  }
}
