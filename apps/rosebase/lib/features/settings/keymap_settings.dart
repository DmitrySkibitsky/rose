import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/alert.dart';
import 'package:rose_ui/app_theme.dart';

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
      CommonCommand.closeTab => l.commandCloseTabTitle,
      CommonCommand.reopenClosedTab => l.commandReopenClosedTabTitle,
      CommonCommand.nextTab => l.commandNextTabTitle,
      CommonCommand.previousTab => l.commandPreviousTabTitle,
      CommonCommand.openSettings => l.commandOpenSettingsTitle,
      CommonCommand.zoomIn => l.commandZoomInTitle,
      CommonCommand.zoomOut => l.commandZoomOutTitle,
      CommonCommand.zoomReset => l.commandZoomResetTitle,
      CommonCommand.showContextMenu => l.commandShowContextMenuTitle,
    };

String _dbTitle(AppLocalizations l, DbCommand command) => switch (command) {
  DbCommand.openFile => l.commandOpenFileTitle,
  DbCommand.newConsole => l.commandNewConsoleTitle,
  DbCommand.runQuery => l.commandRunQueryTitle,
  DbCommand.runScript => l.commandRunScriptTitle,
  DbCommand.stopQuery => l.commandStopQueryTitle,
  DbCommand.openHistory => l.commandOpenHistoryTitle,
  DbCommand.refreshSchema => l.commandRefreshSchemaTitle,
  DbCommand.toggleExplorer => l.commandToggleExplorerTitle,
  DbCommand.toggleTabColumn => l.commandToggleTabColumnTitle,
  DbCommand.addRow => l.commandAddRowTitle,
  DbCommand.deleteRows => l.commandDeleteRowsTitle,
  DbCommand.setNull => l.commandSetNullTitle,
  DbCommand.revertChanges => l.commandRevertChangesTitle,
  DbCommand.selectAllCells => l.commandSelectAllCellsTitle,
  DbCommand.copyCells => l.commandCopyCellsTitle,
  DbCommand.editCell => l.commandEditCellTitle,
};

String _commonDescription(AppLocalizations l, CommonCommand command) =>
    switch (command) {
      CommonCommand.closeTab => l.commandCloseTabDescription,
      CommonCommand.reopenClosedTab => l.commandReopenClosedTabDescription,
      CommonCommand.nextTab => l.commandNextTabDescription,
      CommonCommand.previousTab => l.commandPreviousTabDescription,
      CommonCommand.openSettings => l.commandOpenSettingsDescription,
      CommonCommand.zoomIn => l.commandZoomInDescription,
      CommonCommand.zoomOut => l.commandZoomOutDescription,
      CommonCommand.zoomReset => l.commandZoomResetDescription,
      CommonCommand.showContextMenu => l.commandShowContextMenuDescription,
    };

String _dbDescription(AppLocalizations l, DbCommand command) =>
    switch (command) {
      DbCommand.openFile => l.commandOpenFileDescription,
      DbCommand.newConsole => l.commandNewConsoleDescription,
      DbCommand.runQuery => l.commandRunQueryDescription,
      DbCommand.runScript => l.commandRunScriptDescription,
      DbCommand.stopQuery => l.commandStopQueryDescription,
      DbCommand.openHistory => l.commandOpenHistoryDescription,
      DbCommand.refreshSchema => l.commandRefreshSchemaDescription,
      DbCommand.toggleExplorer => l.commandToggleExplorerDescription,
      DbCommand.toggleTabColumn => l.commandToggleTabColumnDescription,
      DbCommand.addRow => l.commandAddRowDescription,
      DbCommand.deleteRows => l.commandDeleteRowsDescription,
      DbCommand.setNull => l.commandSetNullDescription,
      DbCommand.revertChanges => l.commandRevertChangesDescription,
      DbCommand.selectAllCells => l.commandSelectAllCellsDescription,
      DbCommand.copyCells => l.commandCopyCellsDescription,
      DbCommand.editCell => l.commandEditCellDescription,
    };

/// Takes the keyboard and reports the first shortcut pressed. Its key
/// events go nowhere else: Ctrl+W closes no tab while it listens. Escape
/// on its own cancels.
class ShortcutCapture extends StatefulWidget {
  const ShortcutCapture({
    super.key,
    this.focusNode,
    this.autofocus = true,
    required this.onCombo,
    required this.onCancel,
    required this.builder,
  });

  final FocusNode? focusNode;
  final bool autofocus;
  final ValueChanged<KeyCombo> onCombo;
  final VoidCallback onCancel;

  /// Shows the modifiers held so far, such as `Ctrl+Alt+`, or null.
  final Widget Function(BuildContext context, String? held) builder;

  @override
  State<ShortcutCapture> createState() => _ShortcutCaptureState();
}

class _ShortcutCaptureState extends State<ShortcutCapture> {
  String? _held;

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    final held = [
      if (keyboard.isControlPressed) KeyModifier.control.label,
      if (keyboard.isAltPressed) KeyModifier.alt.label,
      if (keyboard.isShiftPressed) KeyModifier.shift.label,
      if (keyboard.isMetaPressed) KeyModifier.meta.label,
    ];
    final shown = held.isEmpty ? null : '${held.join('+')}+';
    if (shown != _held) setState(() => _held = shown);
    if (event is! KeyDownEvent) return KeyEventResult.handled;
    final combo = KeyCombo.fromEvent(event, keyboard);
    if (combo == null) return KeyEventResult.handled;
    if (combo == const KeyCombo(ShortcutKey.escape)) {
      widget.onCancel();
    } else {
      widget.onCombo(combo);
    }
    return KeyEventResult.handled;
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
sealed class _Refused {
  const _Refused(this.combo);

  final KeyCombo combo;
}

/// A key that types on its own.
class _NeedsModifier extends _Refused {
  const _NeedsModifier(super.combo);
}

/// A shortcut another command has.
class _Taken extends _Refused {
  const _Taken(super.combo, this.owner);

  final CommandSpec owner;
}

/// A command's shortcuts: each can be removed, one more recorded, and the
/// defaults restored. A shortcut another command has is refused, with a
/// button that moves it here.
class CommandShortcuts extends StatefulWidget {
  const CommandShortcuts({
    super.key,
    required this.command,
    required this.keymap,
    required this.onChanged,
  });

  final CommandSpec command;
  final Keymap keymap;
  final ValueChanged<Keymap> onChanged;

  @override
  State<CommandShortcuts> createState() => _CommandShortcutsState();
}

class _CommandShortcutsState extends State<CommandShortcuts> {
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

  void _pressed(KeyCombo combo) {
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
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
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
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          chips,
          if (refused != null) ...[
            const SizedBox(height: 6),
            Alert(
              kind: AlertKind.warning,
              message: switch (refused) {
                _NeedsModifier(:final combo) => l.shortcutNeedsModifier(
                  combo.label,
                ),
                _Taken(:final combo, :final owner) => l.shortcutTaken(
                  combo.label,
                  commandTitle(l, owner),
                ),
              },
            ),
            if (refused case final _Taken taken)
              Row(
                mainAxisSize: MainAxisSize.min,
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
class _CaptureBox extends StatelessWidget {
  const _CaptureBox({required this.text, this.focused = false});

  final String text;
  final bool focused;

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

class _ShortcutChip extends StatelessWidget {
  const _ShortcutChip({
    required this.label,
    required this.removeTooltip,
    required this.onRemove,
  });

  final String label;
  final String removeTooltip;
  final VoidCallback onRemove;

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
        mainAxisSize: MainAxisSize.min,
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

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.size = 16,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final double size;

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
class ShortcutSearchBox extends StatelessWidget {
  const ShortcutSearchBox({
    super.key,
    required this.focusNode,
    required this.combo,
    required this.onCombo,
    required this.onCancel,
  });

  final FocusNode focusNode;
  final KeyCombo? combo;
  final ValueChanged<KeyCombo> onCombo;
  final VoidCallback onCancel;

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
              overflow: TextOverflow.ellipsis,
              style: held == null && combo == null
                  ? text?.copyWith(color: colors.onSurfaceVariant)
                  : text,
            ),
          ),
        ),
      ),
    );
  }
}
