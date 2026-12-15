import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/form_design.dart';
import '../../l10n/l10n.dart';
import '../../state/schema_providers.dart';
import '../../state/workspace.dart';

/// A VBA module's source, read-only, at the procedure the tab names. VBA is
/// shown, never run (docs/architecture/008-access.md#vba).
class const VbaModuleView({super.key, required final ModuleTab tab})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final module = ref.watch(
      vbaModuleProvider((profileId: tab.profile.id, module: tab.module)),
    );
    return switch (module) {
      AsyncData(value: final module?) => Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(Panel.inset),
            child: Alert(kind: .info, message: context.l10n.vbaShownNotRun),
          ),
          Expanded(
            child: VbaSource(
              // A new procedure asked for scrolls to it.
              key: ValueKey(tab.procedure),
              source: module.source,
              procedure: tab.procedure,
            ),
          ),
        ],
      ),
      AsyncData() => Padding(
        padding: const EdgeInsets.all(Panel.inset),
        child: Align(
          alignment: Alignment.topLeft,
          child: Alert(
            kind: .warning,
            message: context.l10n.vbaModuleMissing(tab.module),
          ),
        ),
      ),
      AsyncError(:final error) => Padding(
        padding: const EdgeInsets.all(Panel.inset),
        child: Align(
          alignment: Alignment.topLeft,
          child: Alert(kind: .error, message: '$error'),
        ),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

/// VBA [source] with line numbers, its comments and strings set apart,
/// scrolled to [procedure] when it has one.
class const VbaSource({
  super.key,
  required final String source,
  final String? procedure,
}) extends StatefulWidget {
  @override
  State<VbaSource> createState() => _VbaSourceState();
}

class _VbaSourceState() extends State<VbaSource> {
  late final _lines = widget.source.split('\n');
  late final _scroll = GlidingScrollController(
    initialScrollOffset: _startLine() * _lineHeight,
  );

  static const _lineHeight = 18.0;

  /// The line of the procedure, or of the comments just above it.
  int _startLine() => switch (widget.procedure) {
    final name? => vbaProcedureLines(_lines, name)?.from ?? 0,
    null => 0,
  };

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium!.copyWith(
      fontFamily: 'monospace',
      height: 1,
    );
    final number = style.copyWith(color: theme.colorScheme.outline);
    final digits = '${_lines.length}'.length;
    return SelectionArea(
      child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.symmetric(vertical: Panel.inset),
        itemExtent: _lineHeight,
        itemCount: _lines.length,
        itemBuilder: (context, i) => Row(
          children: [
            SizedBox(
              width: digits * 9 + 24,
              child: SelectionContainer.disabled(
                child: Text(
                  '${i + 1}',
                  textAlign: TextAlign.right,
                  style: number,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                vbaLine(_lines[i], style, theme.colorScheme),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One line of VBA, its strings and comment coloured.
TextSpan vbaLine(String line, TextStyle style, ColorScheme colors) {
  final spans = <TextSpan>[];
  var plain = StringBuffer();
  void flush() {
    if (plain.isNotEmpty) spans.add(TextSpan(text: '$plain'));
    plain = StringBuffer();
  }

  var i = 0;
  while (i < line.length) {
    final c = line[i];
    if (c == '"') {
      final end = line.indexOf('"', i + 1);
      final to = end < 0 ? line.length : end + 1;
      flush();
      spans.add(
        TextSpan(
          text: line.substring(i, to),
          style: TextStyle(color: colors.tertiary),
        ),
      );
      i = to;
    } else if (c == "'" ||
        (line.startsWith(RegExp('rem\\b', caseSensitive: false), i) &&
            line.substring(0, i).trim().isEmpty)) {
      flush();
      spans.add(
        TextSpan(
          text: line.substring(i),
          style: TextStyle(color: colors.outline, fontStyle: FontStyle.italic),
        ),
      );
      i = line.length;
    } else {
      plain.write(c);
      i++;
    }
  }
  flush();
  return TextSpan(style: style, children: spans);
}
