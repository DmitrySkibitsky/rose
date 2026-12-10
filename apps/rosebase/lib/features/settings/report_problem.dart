import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_log/rose_log.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/problem_report.dart';
import 'problem_report.dart';

Future<void> showReportProblem(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const ReportProblemDialog(),
);

/// What a bug report on GitHub will hold: the version and the system, and
/// the log only once the user ticks it under its text
/// (`docs/architecture/007-diagnostics.md#report-a-problem`).
class const ReportProblemDialog({super.key}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<ReportProblemDialog> createState() =>
      _ReportProblemDialogState();
}

class _ReportProblemDialogState() extends ConsumerState<ReportProblemDialog> {
  var _addLog = false;

  /// What the desktop did not open, told in place: a snack bar would sit
  /// under the dialog's barrier.
  String? _unopened;

  Future<void> _open(Uri uri) async {
    final opened = await ref.read(linkOpenerProvider)(uri);
    if (!mounted) return;
    if (opened) {
      Navigator.pop(context);
    } else {
      setState(() => _unopened = '$uri');
    }
  }

  Future<void> _openFolder(LogFile log) async {
    final opened = await ref.read(folderOpenerProvider)(log.directory);
    if (mounted) setState(() => _unopened = opened ? null : log.directory.path);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final font = UiFont.of(context);
    final version = ref.watch(appVersionProvider).full;
    final system = ref.watch(systemDescriptionProvider).value;
    final logText = ref.watch(logTextProvider);
    final log = ref.watch(appLogProvider);
    final draft = ProblemReport(version: version, system: system ?? '');
    final shownLog = switch (logText) {
      AsyncData(:final value) => draft.fitLog(value),
      _ => null,
    };
    final report = ProblemReport(
      version: version,
      system: system ?? '',
      log: _addLog && shownLog != null && shownLog.isNotEmpty ? shownLog : null,
    );
    Widget field(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          SizedBox(
            width: font.scale(80),
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );

    return AlertDialog(
      title: Text(l.settingReportProblemTitle),
      content: SizedBox(
        width: font.scale(620),
        height: font.scale(480),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            if (_unopened case final what?)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Alert(kind: .error, message: l.cannotOpenLink(what)),
              ),
            Text(l.reportProblemIntro),
            const SizedBox(height: 12),
            field(l.reportVersionLabel, version),
            field(l.reportSystemLabel, system ?? ''),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: .leading,
              value: _addLog,
              onChanged: shownLog == null || shownLog.isEmpty
                  ? null
                  : (v) => setState(() => _addLog = v ?? false),
              title: Text(l.reportAddLog),
            ),
            Expanded(
              child: _LogPreview(
                text: logText,
                shown: shownLog,
                included: _addLog,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    switch ((logText, shownLog)) {
                      (AsyncData(:final value), final shown?)
                          when shown.isNotEmpty =>
                        l.reportLogFits(
                          '\n'.allMatches(shown).length + 1,
                          '\n'.allMatches(value.trimRight()).length + 1,
                        ),
                      _ => '',
                    },
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (log != null)
                  TextButton.icon(
                    onPressed: () => _openFolder(log),
                    icon: const Icon(Icons.folder_open_outlined, size: 18),
                    label: Text(l.openLogFolder),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          autofocus: true,
          onPressed: system == null ? null : () => _open(report.uri),
          child: Text(l.openOnGitHub),
        ),
      ],
    );
  }
}

/// The part of the log a report would hold, exactly as it would hold it:
/// muted until it is included.
class const _LogPreview({
  required final AsyncValue<String> text,
  required final String? shown,
  required final bool included,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Corners.control),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: switch ((text, shown)) {
        (AsyncError(), _) => Padding(
          padding: const EdgeInsets.all(8),
          child: Alert(kind: .error, message: l.logUnreadable),
        ),
        (AsyncData(), final shown?) when shown.isNotEmpty => GlidingScroll(
          builder: (context, scroll) => SingleChildScrollView(
            controller: scroll,
            // The end, which is what goes into the report, in view first.
            reverse: true,
            padding: const EdgeInsets.all(8),
            child: SelectableText(
              shown,
              style: TextStyle(
                fontFamily: AppFonts.of(context).code,
                fontSize: theme.textTheme.bodySmall?.fontSize,
                color: included ? colors.onSurface : colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
        (AsyncData(), _) => Center(child: Text(l.logEmpty)),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

/// The About page's way to a report.
class const ReportProblemButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FilledButton.tonal(
    onPressed: () => showReportProblem(context),
    child: Text(context.l10n.reportProblemButton),
  );
}
