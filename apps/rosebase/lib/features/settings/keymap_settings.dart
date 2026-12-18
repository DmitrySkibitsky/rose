import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/keymap.dart';

/// The commands are rosebase's [rosebaseCommands]: a [CommandSpec] of
/// another kind is not one of them.
String commandTitle(AppLocalizations l, CommandSpec command) =>
    switch (command) {
      CommonCommand() => _commonTitle(l, command),
      DbCommand() => _dbTitle(l, command),
      _ => throw ArgumentError.value(command, 'command'),
    };

String commandDescription(AppLocalizations l, CommandSpec command) =>
    switch (command) {
      CommonCommand() => _commonDescription(l, command),
      DbCommand() => _dbDescription(l, command),
      _ => throw ArgumentError.value(command, 'command'),
    };

String _commonTitle(AppLocalizations l, CommonCommand command) =>
    switch (command) {
      .closeTab => l.commandCloseTabTitle,
      .reopenClosedTab => l.commandReopenClosedTabTitle,
      .nextTab => l.commandNextTabTitle,
      .previousTab => l.commandPreviousTabTitle,
      .openSettings => l.commandOpenSettingsTitle,
      .zoomIn => l.commandZoomInTitle,
      .zoomOut => l.commandZoomOutTitle,
      .zoomReset => l.commandZoomResetTitle,
      .showContextMenu => l.commandShowContextMenuTitle,
      .nextBlock => l.commandNextBlockTitle,
      .previousBlock => l.commandPreviousBlockTitle,
    };

String _dbTitle(AppLocalizations l, DbCommand command) => switch (command) {
  .globalSearch => l.commandGlobalSearchTitle,
  .openFile => l.commandOpenFileTitle,
  .newConsole => l.commandNewConsoleTitle,
  .saveFile => l.commandSaveFileTitle,
  .saveFileAs => l.commandSaveFileAsTitle,
  .runQuery => l.commandRunQueryTitle,
  .runScript => l.commandRunScriptTitle,
  .stopQuery => l.commandStopQueryTitle,
  .openHistory => l.commandOpenHistoryTitle,
  .refreshSchema => l.commandRefreshSchemaTitle,
  .toggleSoftWrap => l.commandToggleSoftWrapTitle,
  .formatSql => l.commandFormatSqlTitle,
  .compactSql => l.commandCompactSqlTitle,
  .explainPlan => l.commandExplainPlanTitle,
  .toggleOutput => l.commandToggleOutputTitle,
  .goToExplorer => l.commandGoToExplorerTitle,
  .goToTabs => l.commandGoToTabsTitle,
  .goToToolbar => l.commandGoToToolbarTitle,
  .goToEditor => l.commandGoToEditorTitle,
  .goToGrid => l.commandGoToGridTitle,
  .addRow => l.commandAddRowTitle,
  .deleteRows => l.commandDeleteRowsTitle,
  .setNull => l.commandSetNullTitle,
  .revertChanges => l.commandRevertChangesTitle,
  .selectAllCells => l.commandSelectAllCellsTitle,
  .copyCells => l.commandCopyCellsTitle,
  .editCell => l.commandEditCellTitle,
};

String _commonDescription(AppLocalizations l, CommonCommand command) =>
    switch (command) {
      .closeTab => l.commandCloseTabDescription,
      .reopenClosedTab => l.commandReopenClosedTabDescription,
      .nextTab => l.commandNextTabDescription,
      .previousTab => l.commandPreviousTabDescription,
      .openSettings => l.commandOpenSettingsDescription,
      .zoomIn => l.commandZoomInDescription,
      .zoomOut => l.commandZoomOutDescription,
      .zoomReset => l.commandZoomResetDescription,
      .showContextMenu => l.commandShowContextMenuDescription,
      .nextBlock => l.commandNextBlockDescription,
      .previousBlock => l.commandPreviousBlockDescription,
    };

String _dbDescription(AppLocalizations l, DbCommand command) =>
    switch (command) {
      .globalSearch => l.commandGlobalSearchDescription,
      .openFile => l.commandOpenFileDescription,
      .newConsole => l.commandNewConsoleDescription,
      .saveFile => l.commandSaveFileDescription,
      .saveFileAs => l.commandSaveFileAsDescription,
      .runQuery => l.commandRunQueryDescription,
      .runScript => l.commandRunScriptDescription,
      .stopQuery => l.commandStopQueryDescription,
      .openHistory => l.commandOpenHistoryDescription,
      .refreshSchema => l.commandRefreshSchemaDescription,
      .toggleSoftWrap => l.commandToggleSoftWrapDescription,
      .formatSql => l.commandFormatSqlDescription,
      .compactSql => l.commandCompactSqlDescription,
      .explainPlan => l.commandExplainPlanDescription,
      .toggleOutput => l.commandToggleOutputDescription,
      .goToExplorer => l.commandGoToExplorerDescription,
      .goToTabs => l.commandGoToTabsDescription,
      .goToToolbar => l.commandGoToToolbarDescription,
      .goToEditor => l.commandGoToEditorDescription,
      .goToGrid => l.commandGoToGridDescription,
      .addRow => l.commandAddRowDescription,
      .deleteRows => l.commandDeleteRowsDescription,
      .setNull => l.commandSetNullDescription,
      .revertChanges => l.commandRevertChangesDescription,
      .selectAllCells => l.commandSelectAllCellsDescription,
      .copyCells => l.commandCopyCellsDescription,
      .editCell => l.commandEditCellDescription,
    };

/// Takes the keyboard and reports the first shortcut pressed: a key with
/// modifiers, or a modifier pressed twice. Its key events go nowhere else:
/// Ctrl+W closes no tab while it listens. Escape on its own cancels.
class const ShortcutCapture({
  super.key,
  final FocusNode? focusNode,
  final bool autofocus = true,
  required final ValueChanged<Shortcut> onCombo,
  required final VoidCallback onCancel,

  /// Shows the modifiers held so far, such as `Ctrl+Alt+`, or null.
  required final Widget Function(BuildContext context, String? held) builder,
}) extends StatefulWidget {
  @override
  State<ShortcutCapture> createState() => _ShortcutCaptureState();
}

class _ShortcutCaptureState() extends State<ShortcutCapture> {
  String? _held;

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    final held = [
      if (keyboard.isControlPressed) KeyModifier.control,
      if (keyboard.isAltPressed) KeyModifier.alt,
      if (keyboard.isShiftPressed) KeyModifier.shift,
      if (keyboard.isMetaPressed) KeyModifier.meta,
    ];
    final shown = held.isEmpty ? null : KeyModifier.describe(held);
    if (shown != _held) setState(() => _held = shown);
    if (ModifierTwice.completedBy(event) case final twice?) {
      widget.onCombo(twice);
      return .handled;
    }
    if (event is! KeyDownEvent) return .handled;
    final combo = KeyCombo.fromEvent(event, keyboard);
    if (combo == null) return .handled;
    if (combo == const KeyCombo(.escape)) {
      widget.onCancel();
    } else {
      widget.onCombo(combo);
    }
    return .handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: widget.focusNode,
    autofocus: widget.autofocus,
    onKeyEvent: _key,
    child: widget.builder(context, _held),
  );
}

/// What went wrong with the shortcut last pressed for a command.
sealed class const _Refused(final Shortcut combo);

/// A key that types on its own.
class const _NeedsModifier(super.combo) extends _Refused;

/// A shortcut another command has.
class const _Taken(super.combo, final CommandSpec owner) extends _Refused;

/// A command's shortcuts: each can be removed, one more recorded, and the
/// defaults restored. A shortcut another command has is refused, with a
/// button that moves it here.
class const CommandShortcuts({
  super.key,
  required final CommandSpec command,
  required final Keymap keymap,
  required final ValueChanged<Keymap> onChanged,
}) extends StatefulWidget {
  @override
  State<CommandShortcuts> createState() => _CommandShortcutsState();
}

class _CommandShortcutsState() extends State<CommandShortcuts> {
  final _captureFocus = FocusNode(debugLabel: 'Shortcut capture');
  bool _recording = false;
  _Refused? _refused;

  @override
  void initState() {
    super.initState();
    _captureFocus.addListener(() {
      // Clicking elsewhere stops recording; a refusal stays until it is
      // answered or another shortcut is pressed.
      if (!_captureFocus.hasFocus && _recording && _refused == null) {
        setState(() => _recording = false);
      }
    });
  }

  @override
  void dispose() {
    _captureFocus.dispose();
    super.dispose();
  }

  void _record() => setState(() {
    _recording = true;
    _refused = null;
  });

  void _stop() => setState(() {
    _recording = false;
    _refused = null;
  });

  void _pressed(Shortcut combo) {
    final owner = widget.keymap.commandOf(combo);
    if (!combo.isValid) {
      setState(() => _refused = _NeedsModifier(combo));
    } else if (owner != null && owner != widget.command) {
      setState(() => _refused = _Taken(combo, owner));
    } else {
      _stop();
      widget.onChanged(widget.keymap.add(widget.command, combo));
    }
  }

  void _reassign(_Taken taken) {
    _stop();
    widget.onChanged(widget.keymap.add(widget.command, taken.combo));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final combos = widget.keymap.of(widget.command);
    final chips = Wrap(
      alignment: .end,
      crossAxisAlignment: .center,
      spacing: 4,
      runSpacing: 4,
      children: [
        if (combos.isEmpty && !_recording)
          Text(
            l.noShortcut,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        for (final combo in combos)
          _ShortcutChip(
            label: combo.label,
            removeTooltip: l.removeShortcutTooltip(combo.label),
            onRemove: () =>
                widget.onChanged(widget.keymap.remove(widget.command, combo)),
          ),
        if (_recording)
          ShortcutCapture(
            focusNode: _captureFocus,
            onCombo: _pressed,
            onCancel: _stop,
            builder: (context, held) =>
                _CaptureBox(text: held ?? l.pressShortcut, focused: true),
          )
        else
          _SmallButton(
            tooltip: l.addShortcutTooltip,
            icon: Icons.add,
            onPressed: _record,
          ),
        if (widget.keymap.isChanged(widget.command))
          _SmallButton(
            tooltip: l.resetShortcutsTooltip,
            icon: Icons.restart_alt,
            onPressed: () {
              _stop();
              widget.onChanged(widget.keymap.reset(widget.command));
            },
          ),
      ],
    );
    final refused = _refused;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: UiFont.of(context).scale(340)),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .end,
        children: [
          chips,
          if (refused != null) ...[
            const SizedBox(height: 6),
            Alert(
              kind: .warning,
              message: switch (refused) {
                _NeedsModifier(:final combo) => l.shortcutNeedsModifier(
                  combo.label,
                  KeyModifier.control.label,
                  KeyModifier.alt.label,
                  KeyModifier.meta.label,
                ),
                _Taken(:final combo, :final owner) => l.shortcutTaken(
                  combo.label,
                  commandTitle(l, owner),
                ),
              },
            ),
            if (refused case final _Taken taken)
              Row(
                mainAxisSize: .min,
                children: [
                  TextButton(onPressed: _stop, child: Text(l.cancel)),
                  const SizedBox(width: 4),
                  FilledButton.tonal(
                    onPressed: () => _reassign(taken),
                    child: Text(l.reassignShortcut),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

/// A shortcut's keys in a rounded box, as the keymap shows them.
class const _CaptureBox({
  required final String text,
  final bool focused = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Corners.item),
        border: Border.all(
          color: focused ? colors.primary : colors.outlineVariant,
          width: focused ? 1.5 : 1,
        ),
      ),
      child: Text(text, style: theme.textTheme.bodySmall),
    );
  }
}

class const _ShortcutChip({
  required final String label,
  required final String removeTooltip,
  required final VoidCallback onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.only(left: 8, right: 2),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(Corners.item),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          _SmallButton(
            tooltip: removeTooltip,
            icon: Icons.close,
            size: 12,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

class const _SmallButton({
  required final String tooltip,
  required final IconData icon,
  required final VoidCallback onPressed,
  final double size = 16,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    iconSize: size,
    padding: EdgeInsets.zero,
    constraints: BoxConstraints.tightFor(width: size + 10, height: size + 10),
    onPressed: onPressed,
    icon: Icon(icon),
  );
}

/// The settings search while it looks for a shortcut: shows the shortcut
/// pressed last, or what to do.
class const ShortcutSearchBox({
  super.key,
  required final FocusNode focusNode,
  required final Shortcut? combo,
  required final ValueChanged<Shortcut> onCombo,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme.bodyMedium;
    return ShortcutCapture(
      focusNode: focusNode,
      onCombo: onCombo,
      onCancel: onCancel,
      builder: (context, held) => ListenableBuilder(
        listenable: focusNode,
        builder: (context, _) => GestureDetector(
          onTap: focusNode.requestFocus,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: InputDecorator(
              isFocused: focusNode.hasFocus,
              expands: true,
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: colors.surface,
                visualDensity: VisualDensity.standard,
                contentPadding: EdgeInsets.zero,
                prefixIcon: const Icon(Icons.keyboard_outlined, size: 16),
                prefixIconConstraints: const BoxConstraints(minWidth: 30),
              ),
              child: Text(
                held ?? combo?.label ?? context.l10n.pressShortcut,
                maxLines: 1,
                overflow: .ellipsis,
                style: held == null && combo == null
                    ? text?.copyWith(color: colors.onSurfaceVariant)
                    : text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
