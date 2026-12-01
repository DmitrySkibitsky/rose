import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show ShortcutActivator;

/// A key a shortcut can end with. Shortcuts match the key's position
/// ([physical]), and every key is named by its US-layout label, whatever
/// layout is active (`docs/architecture/004-interface.md#commands-and-shortcuts`).
enum ShortcutKey {
  a(PhysicalKeyboardKey.keyA, LogicalKeyboardKey.keyA, 'A'),
  b(PhysicalKeyboardKey.keyB, LogicalKeyboardKey.keyB, 'B'),
  c(PhysicalKeyboardKey.keyC, LogicalKeyboardKey.keyC, 'C'),
  d(PhysicalKeyboardKey.keyD, LogicalKeyboardKey.keyD, 'D'),
  e(PhysicalKeyboardKey.keyE, LogicalKeyboardKey.keyE, 'E'),
  f(PhysicalKeyboardKey.keyF, LogicalKeyboardKey.keyF, 'F'),
  g(PhysicalKeyboardKey.keyG, LogicalKeyboardKey.keyG, 'G'),
  h(PhysicalKeyboardKey.keyH, LogicalKeyboardKey.keyH, 'H'),
  i(PhysicalKeyboardKey.keyI, LogicalKeyboardKey.keyI, 'I'),
  j(PhysicalKeyboardKey.keyJ, LogicalKeyboardKey.keyJ, 'J'),
  k(PhysicalKeyboardKey.keyK, LogicalKeyboardKey.keyK, 'K'),
  l(PhysicalKeyboardKey.keyL, LogicalKeyboardKey.keyL, 'L'),
  m(PhysicalKeyboardKey.keyM, LogicalKeyboardKey.keyM, 'M'),
  n(PhysicalKeyboardKey.keyN, LogicalKeyboardKey.keyN, 'N'),
  o(PhysicalKeyboardKey.keyO, LogicalKeyboardKey.keyO, 'O'),
  p(PhysicalKeyboardKey.keyP, LogicalKeyboardKey.keyP, 'P'),
  q(PhysicalKeyboardKey.keyQ, LogicalKeyboardKey.keyQ, 'Q'),
  r(PhysicalKeyboardKey.keyR, LogicalKeyboardKey.keyR, 'R'),
  s(PhysicalKeyboardKey.keyS, LogicalKeyboardKey.keyS, 'S'),
  t(PhysicalKeyboardKey.keyT, LogicalKeyboardKey.keyT, 'T'),
  u(PhysicalKeyboardKey.keyU, LogicalKeyboardKey.keyU, 'U'),
  v(PhysicalKeyboardKey.keyV, LogicalKeyboardKey.keyV, 'V'),
  w(PhysicalKeyboardKey.keyW, LogicalKeyboardKey.keyW, 'W'),
  x(PhysicalKeyboardKey.keyX, LogicalKeyboardKey.keyX, 'X'),
  y(PhysicalKeyboardKey.keyY, LogicalKeyboardKey.keyY, 'Y'),
  z(PhysicalKeyboardKey.keyZ, LogicalKeyboardKey.keyZ, 'Z'),
  digit0(PhysicalKeyboardKey.digit0, LogicalKeyboardKey.digit0, '0'),
  digit1(PhysicalKeyboardKey.digit1, LogicalKeyboardKey.digit1, '1'),
  digit2(PhysicalKeyboardKey.digit2, LogicalKeyboardKey.digit2, '2'),
  digit3(PhysicalKeyboardKey.digit3, LogicalKeyboardKey.digit3, '3'),
  digit4(PhysicalKeyboardKey.digit4, LogicalKeyboardKey.digit4, '4'),
  digit5(PhysicalKeyboardKey.digit5, LogicalKeyboardKey.digit5, '5'),
  digit6(PhysicalKeyboardKey.digit6, LogicalKeyboardKey.digit6, '6'),
  digit7(PhysicalKeyboardKey.digit7, LogicalKeyboardKey.digit7, '7'),
  digit8(PhysicalKeyboardKey.digit8, LogicalKeyboardKey.digit8, '8'),
  digit9(PhysicalKeyboardKey.digit9, LogicalKeyboardKey.digit9, '9'),
  f1(PhysicalKeyboardKey.f1, LogicalKeyboardKey.f1, 'F1', standalone: true),
  f2(PhysicalKeyboardKey.f2, LogicalKeyboardKey.f2, 'F2', standalone: true),
  f3(PhysicalKeyboardKey.f3, LogicalKeyboardKey.f3, 'F3', standalone: true),
  f4(PhysicalKeyboardKey.f4, LogicalKeyboardKey.f4, 'F4', standalone: true),
  f5(PhysicalKeyboardKey.f5, LogicalKeyboardKey.f5, 'F5', standalone: true),
  f6(PhysicalKeyboardKey.f6, LogicalKeyboardKey.f6, 'F6', standalone: true),
  f7(PhysicalKeyboardKey.f7, LogicalKeyboardKey.f7, 'F7', standalone: true),
  f8(PhysicalKeyboardKey.f8, LogicalKeyboardKey.f8, 'F8', standalone: true),
  f9(PhysicalKeyboardKey.f9, LogicalKeyboardKey.f9, 'F9', standalone: true),
  f10(PhysicalKeyboardKey.f10, LogicalKeyboardKey.f10, 'F10', standalone: true),
  f11(PhysicalKeyboardKey.f11, LogicalKeyboardKey.f11, 'F11', standalone: true),
  f12(PhysicalKeyboardKey.f12, LogicalKeyboardKey.f12, 'F12', standalone: true),
  enter(PhysicalKeyboardKey.enter, LogicalKeyboardKey.enter, 'Enter'),
  tab(PhysicalKeyboardKey.tab, LogicalKeyboardKey.tab, 'Tab'),
  space(PhysicalKeyboardKey.space, LogicalKeyboardKey.space, 'Space'),
  backspace(
    PhysicalKeyboardKey.backspace,
    LogicalKeyboardKey.backspace,
    'Backspace',
  ),
  delete(PhysicalKeyboardKey.delete, LogicalKeyboardKey.delete, 'Delete'),
  insert(PhysicalKeyboardKey.insert, LogicalKeyboardKey.insert, 'Insert'),
  home(PhysicalKeyboardKey.home, LogicalKeyboardKey.home, 'Home'),
  end(PhysicalKeyboardKey.end, LogicalKeyboardKey.end, 'End'),
  pageUp(PhysicalKeyboardKey.pageUp, LogicalKeyboardKey.pageUp, 'Page Up'),
  pageDown(
    PhysicalKeyboardKey.pageDown,
    LogicalKeyboardKey.pageDown,
    'Page Down',
  ),
  arrowUp(PhysicalKeyboardKey.arrowUp, LogicalKeyboardKey.arrowUp, 'Up'),
  arrowDown(
    PhysicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowDown,
    'Down',
  ),
  arrowLeft(
    PhysicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowLeft,
    'Left',
  ),
  arrowRight(
    PhysicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.arrowRight,
    'Right',
  ),
  escape(PhysicalKeyboardKey.escape, LogicalKeyboardKey.escape, 'Esc'),
  minus(PhysicalKeyboardKey.minus, LogicalKeyboardKey.minus, '-'),
  equal(PhysicalKeyboardKey.equal, LogicalKeyboardKey.equal, '='),
  bracketLeft(
    PhysicalKeyboardKey.bracketLeft,
    LogicalKeyboardKey.bracketLeft,
    '[',
  ),
  bracketRight(
    PhysicalKeyboardKey.bracketRight,
    LogicalKeyboardKey.bracketRight,
    ']',
  ),
  backslash(PhysicalKeyboardKey.backslash, LogicalKeyboardKey.backslash, r'\'),
  semicolon(PhysicalKeyboardKey.semicolon, LogicalKeyboardKey.semicolon, ';'),
  quote(PhysicalKeyboardKey.quote, LogicalKeyboardKey.quote, "'"),
  backquote(PhysicalKeyboardKey.backquote, LogicalKeyboardKey.backquote, '`'),
  comma(PhysicalKeyboardKey.comma, LogicalKeyboardKey.comma, ','),
  period(PhysicalKeyboardKey.period, LogicalKeyboardKey.period, '.'),
  slash(PhysicalKeyboardKey.slash, LogicalKeyboardKey.slash, '/'),
  numpad0(PhysicalKeyboardKey.numpad0, LogicalKeyboardKey.numpad0, 'Num 0'),
  numpad1(PhysicalKeyboardKey.numpad1, LogicalKeyboardKey.numpad1, 'Num 1'),
  numpad2(PhysicalKeyboardKey.numpad2, LogicalKeyboardKey.numpad2, 'Num 2'),
  numpad3(PhysicalKeyboardKey.numpad3, LogicalKeyboardKey.numpad3, 'Num 3'),
  numpad4(PhysicalKeyboardKey.numpad4, LogicalKeyboardKey.numpad4, 'Num 4'),
  numpad5(PhysicalKeyboardKey.numpad5, LogicalKeyboardKey.numpad5, 'Num 5'),
  numpad6(PhysicalKeyboardKey.numpad6, LogicalKeyboardKey.numpad6, 'Num 6'),
  numpad7(PhysicalKeyboardKey.numpad7, LogicalKeyboardKey.numpad7, 'Num 7'),
  numpad8(PhysicalKeyboardKey.numpad8, LogicalKeyboardKey.numpad8, 'Num 8'),
  numpad9(PhysicalKeyboardKey.numpad9, LogicalKeyboardKey.numpad9, 'Num 9'),
  numpadAdd(
    PhysicalKeyboardKey.numpadAdd,
    LogicalKeyboardKey.numpadAdd,
    'Num +',
  ),
  numpadSubtract(
    PhysicalKeyboardKey.numpadSubtract,
    LogicalKeyboardKey.numpadSubtract,
    'Num -',
  ),
  numpadMultiply(
    PhysicalKeyboardKey.numpadMultiply,
    LogicalKeyboardKey.numpadMultiply,
    'Num *',
  ),
  numpadDivide(
    PhysicalKeyboardKey.numpadDivide,
    LogicalKeyboardKey.numpadDivide,
    'Num /',
  ),
  numpadDecimal(
    PhysicalKeyboardKey.numpadDecimal,
    LogicalKeyboardKey.numpadDecimal,
    'Num .',
  ),
  numpadEnter(
    PhysicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.numpadEnter,
    'Num Enter',
  );

  const ShortcutKey(
    this.physical,
    this.logical,
    this.label, {
    this.standalone = false,
  });

  final PhysicalKeyboardKey physical;

  /// The key this one types on a US layout: what the SQL editor's own
  /// bindings are compared with.
  final LogicalKeyboardKey logical;

  /// The key's name in a shortcut, the same in every interface language.
  final String label;

  /// Whether the key makes a shortcut without Ctrl, Alt or Super: every
  /// other key types or moves the caret on its own.
  final bool standalone;

  static final _byPhysical = {for (final k in values) k.physical: k};

  static ShortcutKey? ofPhysical(PhysicalKeyboardKey key) => _byPhysical[key];
}

/// A key held with a shortcut's [ShortcutKey], in the order a shortcut
/// names them.
enum KeyModifier {
  control('Ctrl'),
  alt('Alt'),
  shift('Shift'),
  meta('Super');

  const KeyModifier(this.label);

  final String label;
}

/// A key with the modifiers held with it. It matches an event by the key's
/// position, so Ctrl+S is the same key under any keyboard layout.
@immutable
class KeyCombo implements ShortcutActivator {
  const KeyCombo(
    this.key, {
    this.control = false,
    this.alt = false,
    this.shift = false,
    this.meta = false,
  });

  /// The shortcut of [event], or null when its key is a modifier or no
  /// [ShortcutKey].
  static KeyCombo? fromEvent(KeyEvent event, HardwareKeyboard keyboard) {
    final key = ShortcutKey.ofPhysical(event.physicalKey);
    if (key == null) return null;
    return KeyCombo(
      key,
      control: keyboard.isControlPressed,
      alt: keyboard.isAltPressed,
      shift: keyboard.isShiftPressed,
      meta: keyboard.isMetaPressed,
    );
  }

  final ShortcutKey key;
  final bool control;
  final bool alt;
  final bool shift;
  final bool meta;

  bool has(KeyModifier modifier) => switch (modifier) {
    KeyModifier.control => control,
    KeyModifier.alt => alt,
    KeyModifier.shift => shift,
    KeyModifier.meta => meta,
  };

  /// Whether the shortcut leaves typing alone: it holds Ctrl, Alt or Super,
  /// or its key does nothing by itself.
  bool get isValid => control || alt || meta || key.standalone;

  /// Such as `Ctrl+Shift+Enter`.
  String get label => [
    for (final m in KeyModifier.values)
      if (has(m)) m.label,
    key.label,
  ].join('+');

  /// How the keymap stores the shortcut, such as `control+shift+enter`.
  String get storageName => [
    for (final m in KeyModifier.values)
      if (has(m)) m.name,
    key.name,
  ].join('+');

  static KeyCombo? parse(String stored) {
    final parts = stored.split('+');
    final key = ShortcutKey.values.asNameMap()[parts.last];
    if (key == null) return null;
    final modifiers = <KeyModifier>{};
    for (final name in parts.take(parts.length - 1)) {
      final m = KeyModifier.values.asNameMap()[name];
      if (m == null) return null;
      modifiers.add(m);
    }
    return KeyCombo(
      key,
      control: modifiers.contains(KeyModifier.control),
      alt: modifiers.contains(KeyModifier.alt),
      shift: modifiers.contains(KeyModifier.shift),
      meta: modifiers.contains(KeyModifier.meta),
    );
  }

  /// Every key event is checked: the logical key of the position depends
  /// on the layout, so it cannot index the shortcut.
  @override
  Iterable<LogicalKeyboardKey>? get triggers => null;

  @override
  bool accepts(KeyEvent event, HardwareKeyboard state) =>
      (event is KeyDownEvent || event is KeyRepeatEvent) &&
      event.physicalKey == key.physical &&
      state.isControlPressed == control &&
      state.isAltPressed == alt &&
      state.isShiftPressed == shift &&
      state.isMetaPressed == meta;

  @override
  String debugDescribeKeys() => label;

  @override
  bool operator ==(Object other) =>
      other is KeyCombo &&
      other.key == key &&
      other.control == control &&
      other.alt == alt &&
      other.shift == shift &&
      other.meta == meta;

  @override
  int get hashCode => Object.hash(key, control, alt, shift, meta);

  @override
  String toString() => 'KeyCombo($label)';
}

/// Where a command's shortcuts work.
enum CommandScope {
  /// Anywhere in the workspace.
  workspace,

  /// In a table tab whose rows can be edited; there they win over the
  /// workspace's.
  tableEditing,
}

/// A command the user can bind keys to, with the keys it has by default.
enum Command {
  openFile(CommandScope.workspace, [KeyCombo(ShortcutKey.o, control: true)]),
  newConsole(CommandScope.workspace, [KeyCombo(ShortcutKey.t, control: true)]),
  closeTab(CommandScope.workspace, [
    KeyCombo(ShortcutKey.f4, control: true),
    KeyCombo(ShortcutKey.w, control: true),
  ]),
  reopenClosedTab(CommandScope.workspace, [
    KeyCombo(ShortcutKey.t, control: true, shift: true),
  ]),
  nextTab(CommandScope.workspace, [
    KeyCombo(ShortcutKey.arrowRight, alt: true),
    KeyCombo(ShortcutKey.tab, control: true),
  ]),
  previousTab(CommandScope.workspace, [
    KeyCombo(ShortcutKey.arrowLeft, alt: true),
    KeyCombo(ShortcutKey.tab, control: true, shift: true),
  ]),
  runQuery(CommandScope.workspace, [
    KeyCombo(ShortcutKey.enter, control: true),
  ]),
  runScript(CommandScope.workspace, [
    KeyCombo(ShortcutKey.enter, control: true, shift: true),
  ]),
  stopQuery(CommandScope.workspace, [KeyCombo(ShortcutKey.f2, control: true)]),
  openHistory(CommandScope.workspace, [KeyCombo(ShortcutKey.h, control: true)]),
  refreshSchema(CommandScope.workspace, [
    KeyCombo(ShortcutKey.f5, control: true),
  ]),
  openSettings(CommandScope.workspace, [
    KeyCombo(ShortcutKey.s, control: true, alt: true),
  ]),
  toggleExplorer(CommandScope.workspace, [
    KeyCombo(ShortcutKey.digit1, alt: true),
  ]),
  toggleTabColumn(CommandScope.workspace, [
    KeyCombo(ShortcutKey.digit2, alt: true),
  ]),
  zoomIn(CommandScope.workspace, [
    KeyCombo(ShortcutKey.equal, control: true),
    KeyCombo(ShortcutKey.equal, control: true, shift: true),
    KeyCombo(ShortcutKey.numpadAdd, control: true),
  ]),
  zoomOut(CommandScope.workspace, [
    KeyCombo(ShortcutKey.minus, control: true),
    KeyCombo(ShortcutKey.numpadSubtract, control: true),
  ]),
  zoomReset(CommandScope.workspace, [
    KeyCombo(ShortcutKey.digit0, control: true),
  ]),
  addRow(CommandScope.tableEditing, [KeyCombo(ShortcutKey.insert, alt: true)]),
  deleteRows(CommandScope.tableEditing, [
    KeyCombo(ShortcutKey.y, control: true),
  ]),
  setNull(CommandScope.tableEditing, [
    KeyCombo(ShortcutKey.n, control: true, alt: true),
  ]),
  revertChanges(CommandScope.tableEditing, [
    KeyCombo(ShortcutKey.z, control: true, alt: true),
  ]);

  const Command(this.scope, this.defaults);

  final CommandScope scope;
  final List<KeyCombo> defaults;
}

/// The shortcuts of every [Command]: its defaults unless the user changed
/// them. A shortcut belongs to one command at most, whatever the scopes:
/// a table tab's shortcuts would hide the workspace's.
@immutable
class Keymap {
  const Keymap([this._changed = const {}]);

  /// The stored keymap; a command it does not name keeps its defaults.
  factory Keymap.parse(String? stored) {
    if (stored == null || stored.isEmpty) return const Keymap();
    final Object? json;
    try {
      json = jsonDecode(stored);
    } on FormatException {
      return const Keymap();
    }
    if (json is! Map<String, Object?>) return const Keymap();
    final commands = Command.values.asNameMap();
    return Keymap({
      for (final MapEntry(:key, :value) in json.entries)
        if (commands[key] case final command? when value is List)
          command: [
            for (final s in value)
              if (s is String) ?KeyCombo.parse(s),
          ],
    });
  }

  /// The commands whose shortcuts differ from the defaults; an empty list
  /// is a command without any.
  final Map<Command, List<KeyCombo>> _changed;

  List<KeyCombo> of(Command command) => _changed[command] ?? command.defaults;

  /// The shortcut tooltips and hints name: the command's first.
  KeyCombo? primary(Command command) => of(command).firstOrNull;

  bool isChanged(Command command) => _changed.containsKey(command);

  /// The command [combo] is bound to.
  Command? commandOf(KeyCombo combo) {
    for (final command in Command.values) {
      if (of(command).contains(combo)) return command;
    }
    return null;
  }

  Keymap bind(Command command, List<KeyCombo> combos) {
    final changed = {..._changed};
    if (listEquals(combos, command.defaults)) {
      changed.remove(command);
    } else {
      changed[command] = List.unmodifiable(combos);
    }
    return Keymap(changed);
  }

  /// Adds [combo] to [command], taking it from the command that had it.
  Keymap add(Command command, KeyCombo combo) {
    var keymap = this;
    final owner = commandOf(combo);
    if (owner == command) return this;
    if (owner != null) keymap = keymap.remove(owner, combo);
    return keymap.bind(command, [...keymap.of(command), combo]);
  }

  Keymap remove(Command command, KeyCombo combo) =>
      bind(command, [...of(command)]..remove(combo));

  /// Gives [command] its defaults back. A default another command has
  /// taken meanwhile stays there.
  Keymap reset(Command command) {
    final changed = {..._changed}..remove(command);
    final others = Keymap(changed);
    final free = [
      for (final combo in command.defaults)
        if (others.commandOf(combo) case final owner
            when owner == null || owner == command)
          combo,
    ];
    return others.bind(command, free);
  }

  String encode() => jsonEncode({
    for (final MapEntry(:key, :value) in _changed.entries)
      key.name: [for (final combo in value) combo.storageName],
  });

  @override
  bool operator ==(Object other) =>
      other is Keymap &&
      other._changed.length == _changed.length &&
      _changed.entries.every((e) => listEquals(other._changed[e.key], e.value));

  @override
  int get hashCode => Object.hashAllUnordered(
    _changed.entries.map((e) => Object.hash(e.key, Object.hashAll(e.value))),
  );
}
