import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../app/commands.dart';
import '../../drivers/sql_dialect.dart';
import '../../l10n/l10n.dart';
import '../../state/keymap.dart';
import '../../state/query_tab.dart';
import '../../state/settings.dart';
import '../../state/workspace.dart';
import 'console_result.dart';
import 'query_history.dart';
import 'result_panel.dart' show groupDigits;
import 'shown_sql.dart';

/// What shows under a console's editor.
enum ConsoleBottom() {
  /// The result of one of the statements the last run ran.
  results,
  messages,
  history,
}

/// A console's output: a tab for each result the last run left, its
/// messages and the history, over what the chosen one shows.
class const ConsoleOutput({
  super.key,
  required final ConsoleTab tab,
  required final ConsoleBottom view,
  required final ValueChanged<ConsoleBottom> onView,

  /// The editor's text.
  required final String Function() sql,

  /// The line (from 0) of an offset in the editor's text.
  required final int Function(int offset) lineOf,
  required final FocusNode historySearch,
  required final ValueChanged<String> onInsert,
  required final ValueChanged<String> onRunAgain,

  /// Shows the code at an offset of the editor's text.
  required final ValueChanged<int> onGoTo,
  required final bool maximized,
  required final VoidCallback onMaximize,
  required final VoidCallback onFold,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: .stretch,
    children: [
      _OutputHeader(
        tab: tab,
        view: view,
        onView: onView,
        maximized: maximized,
        onMaximize: onMaximize,
        onFold: onFold,
      ),
      const Divider(height: 1),
      Expanded(
        child: IndexedStack(
          index: view.index,
          children: [
            for (final shown in ConsoleBottom.values)
              switch (shown) {
                .results => _ResultView(
                  tab: tab,
                  sql: sql,
                  lineOf: lineOf,
                  onGoTo: onGoTo,
                ),
                .messages => _Messages(
                  tab: tab,
                  lineOf: lineOf,
                  onGoTo: onGoTo,
                ),
                .history => QueryHistory(
                  profile: tab.profile,
                  tabId: tab.id,
                  searchFocus: historySearch,
                  onInsert: onInsert,
                  onRun: onRunAgain,
                ),
              },
          ],
        ),
      ),
    ],
  );
}

/// The output folded to a line: what it holds, and how to show it again.
class const ConsoleOutputBar({
  super.key,
  required final ConsoleTab tab,
  required final VoidCallback onUnfold,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final messages = ref.watch(
      queryTabProvider(tab.id).select((s) => s.messages),
    );
    final keys = ref
        .watch(keymapProvider)
        .primary(DbCommand.toggleOutput)
        ?.label;
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: colors.onSurfaceVariant);
    return Material(
      color: colors.surface,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        onTap: onUnfold,
        child: Container(
          height: UiFont.of(context).scale(32),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            spacing: 8,
            children: [
              Icon(Icons.expand_less, size: 18, color: colors.onSurfaceVariant),
              Text(l.consoleOutputTitle, style: style),
              Expanded(
                child: Text(
                  summaryOf(l, messages) ?? '',
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: style,
                ),
              ),
              if (keys != null) KeyHint(keys),
            ],
          ),
        ),
      ),
    );
  }
}

/// "3 statements · 42 ms · 1 error", or null before any ran.
String? summaryOf(AppLocalizations l, List<StatementMessage> messages) {
  if (messages.isEmpty) return null;
  final ms = messages.fold<int>(
    0,
    (sum, m) => sum + (m.elapsed?.inMilliseconds ?? 0),
  );
  final errors = messages.where((m) => m.outcome == .failed).length;
  return [
    l.consoleSummary(messages.length, ms),
    if (errors > 0) l.consoleSummaryErrors(errors),
  ].join(' · ');
}

/// The tab of a result: what the statement was and what it left.
String resultMeta(AppLocalizations l, StatementResult result) {
  if (result.error != null) return l.consoleErrorMeta;
  if (result.table case final table?) {
    final rows = table.rowCount;
    return result.cut
        ? l.consoleRowsCutMeta(rows, groupDigits(rows))
        : l.consoleRowsMeta(rows, groupDigits(rows));
  }
  final changed = result.finished?.affectedRows ?? 0;
  return l.consoleRowsMeta(changed, groupDigits(changed));
}

class const _OutputHeader({
  required final ConsoleTab tab,
  required final ConsoleBottom view,
  required final ValueChanged<ConsoleBottom> onView,
  required final bool maximized,
  required final VoidCallback onMaximize,
  required final VoidCallback onFold,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final status = StatusColors.from(context);
    final state = ref.watch(
      queryTabProvider(tab.id).select(
        (s) => (
          results: s.results,
          shown: s.shownResult,
          messages: s.messages,
          running: s.isRunning,
        ),
      ),
    );
    final keymap = ref.watch(keymapProvider);
    final summary = state.running ? null : summaryOf(l, state.messages);
    final query = ref.read(queryTabProvider(tab.id).notifier);
    ToolbarAction tabAction({
      required String label,
      required IconData icon,
      required bool selected,
      required VoidCallback onPressed,
      Widget? leading,
      String? meta,
      bool startsGroup = false,
    }) => ToolbarAction(
      label: label,
      icon: icon,
      detail: meta,
      startsGroup: startsGroup,
      onPressed: onPressed,
      child: _OutputTab(
        label: label,
        meta: meta,
        leading: leading,
        selected: selected,
        onTap: onPressed,
      ),
    );
    final actions = [
      for (final result in state.results)
        tabAction(
          label: switch (statementKind(result.statement.sql)) {
            '' => l.consoleOutputTitle,
            final kind => kind,
          },
          icon: result.error != null ? Icons.error_outline : Icons.table_rows,
          meta: resultMeta(l, result),
          selected: view == .results && state.shown == result.id,
          leading: StatusDot(
            result.error != null ? status.error : status.success,
          ),
          onPressed: () async {
            await query.showResult(result.id);
            onView(.results);
          },
        ),
      tabAction(
        label: l.consoleMessagesTab,
        icon: Icons.notes,
        meta: state.messages.isEmpty ? null : '${state.messages.length}',
        selected: view == .messages,
        startsGroup: state.results.isNotEmpty,
        onPressed: () => onView(.messages),
      ),
      tabAction(
        label: l.consoleHistoryTab,
        icon: Icons.history,
        selected: view == .history,
        onPressed: () => onView(.history),
      ),
    ];
    return PanelHeader(
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          Expanded(child: ToolbarRow(actions: actions)),
          if (summary != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                summary,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: state.messages.any((m) => m.outcome == .failed)
                      ? status.error
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          IconButton(
            iconSize: 18,
            visualDensity: VisualDensity.compact,
            tooltip: maximized
                ? l.consoleRestoreOutput
                : l.consoleMaximizeOutput,
            onPressed: onMaximize,
            icon: Icon(maximized ? Icons.close_fullscreen : Icons.open_in_full),
          ),
          IconButton(
            iconSize: 18,
            visualDensity: VisualDensity.compact,
            tooltip: l.withShortcut(
              l.consoleHideResults,
              keymap.primary(DbCommand.toggleOutput),
            ),
            onPressed: onFold,
            icon: const Icon(Icons.expand_more),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// A tab of the output: its name, what it holds, chosen or not.
class const _OutputTab({
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
  final String? meta,
  final Widget? leading,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.bodySmall;
    final leading = this.leading;
    final meta = this.meta;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.surfaceContainerHigh : Colors.transparent,
        borderRadius: BorderRadius.circular(Corners.control),
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: BorderRadius.circular(Corners.control),
          onTap: onTap,
          child: Container(
            height: UiFont.of(context).scale(28),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: .min,
              spacing: 7,
              children: [
                ?leading,
                Text(
                  label,
                  style: style?.copyWith(
                    color: selected
                        ? colors.onSurface
                        : colors.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w600 : null,
                  ),
                ),
                if (meta != null)
                  Text(meta, style: style?.copyWith(color: colors.outline)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The chosen result: its rows, the rows it changed, or its failure; while
/// a run has nothing to show yet, that it runs; before any, how to run.
class const _ResultView({
  required final ConsoleTab tab,
  required final String Function() sql,
  required final int Function(int offset) lineOf,
  required final ValueChanged<int> onGoTo,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(
      queryTabProvider(tab.id).select(
        (s) => (
          running: s.isRunning,
          rows: s.table != null,
          results: s.results,
          shown: s.shownResult,
          messages: s.messages.isNotEmpty,
          opening: s.opening || s.openError != null,
        ),
      ),
    );
    final shown = state.results.where((r) => r.id == state.shown).firstOrNull;
    if (state.running && !state.rows) {
      return _Running(tab: tab);
    }
    if (state.rows || state.opening) {
      return ConsoleResult(tab: tab, sql: sql);
    }
    if (shown != null && shown.error != null) {
      return _Failure(tab: tab, result: shown, lineOf: lineOf, onGoTo: onGoTo);
    }
    if (shown != null) return _Changed(result: shown);
    if (state.messages) {
      return _Messages(tab: tab, lineOf: lineOf, onGoTo: onGoTo);
    }
    return const _Hints();
  }
}

/// What runs, and how to stop it.
class const _Running({required final ConsoleTab tab}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Center(
      child: Column(
        mainAxisSize: .min,
        spacing: 12,
        children: [
          SizedBox(
            width: 240,
            child: LinearProgressIndicator(
              color: StatusColors.from(context).success,
            ),
          ),
          Text(l.running),
          TextButton.icon(
            onPressed: ref.read(queryTabProvider(tab.id).notifier).cancel,
            icon: const Icon(Icons.stop, size: 18),
            label: Text(l.stopTooltip),
          ),
        ],
      ),
    );
  }
}

/// How to run, with the keys the keymap has now.
class const _Hints() extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final keymap = ref.watch(keymapProvider);
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    final hints = [
      for (final (command, text) in [
        (DbCommand.runQuery, l.consoleHintRun),
        (DbCommand.runScript, l.consoleHintRunAll),
        (DbCommand.explainPlan, l.consoleHintExplain),
      ])
        if (keymap.primary(command)?.label case final keys?) (keys, text),
    ];
    // Keys to the right of a column, what they do to the left of the next.
    TableRow row(Widget keys, String text) => TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Align(alignment: AlignmentDirectional.centerEnd, child: keys),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 14),
          child: Text(text, style: style),
        ),
      ],
    );
    return Center(
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          for (final (keys, text) in hints) row(KeyHint(keys), text),
          row(
            Icon(
              Icons.play_arrow,
              size: 16,
              color: StatusColors.from(context).success,
            ),
            l.consoleHintGutterRuns,
          ),
        ],
      ),
    );
  }
}

/// What a statement that changes rows did.
class const _Changed({required final StatementResult result})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final changed = result.finished?.affectedRows ?? 0;
    final elapsed = result.statement.elapsed;
    return _Scrolled(
      children: [
        Alert(
          kind: .success,
          title: [
            l.consoleRowsChanged(changed, groupDigits(changed)),
            if (elapsed != null) l.milliseconds(elapsed.inMilliseconds),
          ].join(' · '),
          message: shownSql(result.statement.sql),
          code: true,
        ),
      ],
    );
  }
}

/// Why a statement failed, where it is, and a way to go there.
class const _Failure({
  required final ConsoleTab tab,
  required final StatementResult result,
  required final int Function(int offset) lineOf,
  required final ValueChanged<int> onGoTo,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final error = result.error!;
    final messages = ref.watch(
      queryTabProvider(tab.id).select((s) => s.messages),
    );
    final index = messages.indexWhere((m) => m.start == result.statement.start);
    final at = error.offset ?? error.statementStart ?? result.statement.start;
    final line = at == null ? null : lineOf(at) + 1;
    return _Scrolled(
      children: [
        Alert(
          kind: .error,
          title: switch (error.code) {
            final code? => l.consoleErrorCodeTitle('$code'),
            null => l.consoleErrorTitle,
          },
          message: error.message,
          code: true,
        ),
        if (line != null)
          Text(
            [
              l.consoleErrorWhere(index < 0 ? 1 : index + 1, line),
              if (index > 0) l.consoleErrorBefore,
            ].join(' '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        Wrap(
          spacing: 8,
          children: [
            if ((at, line) case (final at?, final line?))
              OutlinedButton(
                onPressed: () => onGoTo(at),
                child: Text(l.consoleGoToLine(line)),
              ),
            OutlinedButton(
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: error.message)),
              child: Text(l.consoleCopyError),
            ),
          ],
        ),
      ],
    );
  }
}

/// [children] one under the other, scrolled when they do not fit.
class const _Scrolled({required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlidingScroll(
    builder: (context, scroll) => SingleChildScrollView(
      controller: scroll,
      padding: const EdgeInsets.all(Panel.inset + 6),
      child: Column(
        crossAxisAlignment: .start,
        spacing: 10,
        children: children,
      ),
    ),
  );
}

/// The statements the last run ran, one a line: when, how it went, how
/// long it took and where it is; a click goes there.
class const _Messages({
  required final ConsoleTab tab,
  required final int Function(int offset) lineOf,
  required final ValueChanged<int> onGoTo,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final messages = ref.watch(
      queryTabProvider(tab.id).select((s) => s.messages),
    );
    if (messages.isEmpty) {
      return Center(child: Text(l.consoleNoMessages));
    }
    return GlidingScroll(
      builder: (context, scroll) => ListView.builder(
        controller: scroll,
        itemCount: messages.length,
        // Every row is one line: the scroll bar dragged far lays out the rows
        // it lands on, not every row before them.
        prototypeItem: _MessageRow(
          message: messages.first,
          lineOf: lineOf,
          onGoTo: onGoTo,
        ),
        itemBuilder: (context, i) =>
            _MessageRow(message: messages[i], lineOf: lineOf, onGoTo: onGoTo),
      ),
    );
  }
}

class const _MessageRow({
  required final StatementMessage message,
  required final int Function(int offset) lineOf,
  required final ValueChanged<int> onGoTo,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final status = StatusColors.from(context);
    final colors = Theme.of(context).colorScheme;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: colors.onSurfaceVariant);
    final at = message.at;
    String two(int n) => n.toString().padLeft(2, '0');
    final first = shownSql(
      message.sql,
      limit: shownSqlLineLimit,
    ).split('\n').first;
    final outcome = switch (message) {
      StatementMessage(:final error?) => error,
      StatementMessage(:final rows?) => l.consoleRowsMeta(
        rows,
        groupDigits(rows),
      ),
      StatementMessage(:final affected?) when affected > 0 =>
        l.consoleRowsChanged(affected, groupDigits(affected)),
      _ => null,
    };
    final start = message.start;
    final line = start == null ? null : lineOf(start) + 1;
    final code = AppFonts.of(context).code;
    return InkWell(
      mouseCursor: start == null
          ? MouseCursor.defer
          : WidgetStateMouseCursor.clickable,
      onTap: start == null ? null : () => onGoTo(start),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          spacing: 12,
          children: [
            Text(
              '${two(at.hour)}:${two(at.minute)}:${two(at.second)}',
              style: muted,
            ),
            StatusDot(
              message.outcome == .failed ? status.error : status.success,
            ),
            Expanded(
              child: Text(
                outcome == null ? first : '$first — $outcome',
                maxLines: 1,
                overflow: .ellipsis,
                style: TextStyle(
                  fontFamily: code,
                  color: message.outcome == .failed ? status.error : null,
                ),
              ),
            ),
            if (message.elapsed case final elapsed?)
              Text(l.milliseconds(elapsed.inMilliseconds), style: muted),
            if (line != null) Text(l.consoleGoToLine(line), style: muted),
          ],
        ),
      ),
    );
  }
}
