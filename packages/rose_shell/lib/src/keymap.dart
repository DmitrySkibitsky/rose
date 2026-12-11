import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Intent, ShortcutActivator;
import 'package:rose_ui/rose_ui.dart' show usesMacKeyboard;

/// A key a shortcut can end with. Shortcuts match the key's position
/// ([physical]), and every key is named by its US-layout label, whatever
/// layout is active (`docs/architecture/004-interface.md#commands-and-shortcuts`).
enum ShortcutKey(
  final PhysicalKeyboardKey physical,

  /// The key this one types on a US layout: what the SQL editor's own
  /// bindings are compared with.
  final LogicalKeyboardKey logical,

  /// The key's name in a shortcut, the same in every interface language.
  final String label, {

  /// Whether the key makes a shortcut without Ctrl, Alt or Super: every
  /// other key types or moves the caret on its own.
  final bool standalone = false,
}) {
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
  contextMenu(
    PhysicalKeyboardKey.contextMenu,
    LogicalKeyboardKey.contextMenu,
    'Menu',
    standalone: true,
  ),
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

  static final _byPhysical = {for (final k in values) k.physical: k};

  static ShortcutKey? ofPhysical(PhysicalKeyboardKey key) => _byPhysical[key];
}

/// A key held with a shortcut's [ShortcutKey], in the order a shortcut
/// names them.
enum KeyModifier(
  final String _name,

  /// The sign on a Mac's keyboard.
  final String _macSign,

  /// The keys that are this modifier, on the left and on the right.
  final List<PhysicalKeyboardKey> keys,
) {
  control('Ctrl', '⌃', [
    PhysicalKeyboardKey.controlLeft,
    PhysicalKeyboardKey.controlRight,
  ]),
  alt('Alt', '⌥', [PhysicalKeyboardKey.altLeft, PhysicalKeyboardKey.altRight]),
  shift('Shift', '⇧', [
    PhysicalKeyboardKey.shiftLeft,
    PhysicalKeyboardKey.shiftRight,
  ]),
  meta('Super', '⌘', [
    PhysicalKeyboardKey.metaLeft,
    PhysicalKeyboardKey.metaRight,
  ]);

  String get label => usesMacKeyboard ? _macSign : _name;

  /// [held] as a shortcut names them, before [key] or, without one, before
  /// a key still to come: `Ctrl+Shift+Enter`, `⇧⌘Enter` on macOS.
  static String describe(Iterable<KeyModifier> held, [String key = '']) =>
      [for (final m in held) m.label, key].join(usesMacKeyboard ? '' : '+');

  static KeyModifier? ofPhysical(PhysicalKeyboardKey key) {
    for (final m in values) {
      if (m.keys.contains(key)) return m;
    }
    return null;
  }
}

/// What a command is bound to: a key with modifiers ([KeyCombo]), or a
/// modifier pressed twice ([ModifierTwice]). Named the same in every
/// keyboard layout and interface language.
@immutable
sealed class const Shortcut() implements ShortcutActivator {
  /// Such as `Ctrl+Shift+Enter` or `Shift, Shift`; `⇧⌘Enter` on macOS.
  String get label;

  /// How the keymap stores the shortcut.
  String get storageName;

  /// Whether the shortcut leaves typing alone.
  bool get isValid;

  static Shortcut? parse(String stored) =>
      ModifierTwice.parse(stored) ?? KeyCombo.parse(stored);

  /// Every key event is checked: the logical key of a position depends on
  /// the layout, and a modifier pressed twice ends on a release.
  @override
  Iterable<LogicalKeyboardKey>? get triggers => null;

  @override
  String debugDescribeKeys() => label;
}

/// A key with the modifiers held with it. It matches an event by the key's
/// position, so Ctrl+S is the same key under any keyboard layout.
final class const KeyCombo(
  final ShortcutKey key, {
  final bool control = false,
  final bool alt = false,
  final bool shift = false,
  final bool meta = false,
}) extends Shortcut {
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

  bool has(KeyModifier modifier) => switch (modifier) {
    .control => control,
    .alt => alt,
    .shift => shift,
    .meta => meta,
  };

  /// It holds Ctrl, Alt or Super, or its key does nothing by itself.
  @override
  bool get isValid => control || alt || meta || key.standalone;

  @override
  String get label =>
      KeyModifier.describe(KeyModifier.values.where(has), key.label);

  /// The same shortcut with Command in place of Ctrl.
  KeyCombo get withCommand =>
      control ? KeyCombo(key, alt: alt, shift: shift, meta: true) : this;

  /// Such as `control+shift+enter`.
  @override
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

  @override
  bool accepts(KeyEvent event, HardwareKeyboard state) =>
      (event is KeyDownEvent || event is KeyRepeatEvent) &&
      event.physicalKey == key.physical &&
      state.isControlPressed == control &&
      state.isAltPressed == alt &&
      state.isShiftPressed == shift &&
      state.isMetaPressed == meta;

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

/// A modifier pressed and released twice in quick succession, with no
/// other key or click meanwhile: Shift, Shift. It fires as the second press
/// ends, so capitals typed with Shift never do, nor Shift+clicks, nor a
/// modifier held long.
final class const ModifierTwice(final KeyModifier modifier) extends Shortcut {
  /// The longest a press and the pause between the presses take.
  static const interval = Duration(milliseconds: 500);

  @override
  String get label => '${modifier.label}, ${modifier.label}';

  /// Such as `twice+shift`.
  @override
  String get storageName => 'twice+${modifier.name}';

  @override
  bool get isValid => true;

  static ModifierTwice? parse(String stored) {
    final parts = stored.split('+');
    if (parts.length != 2 || parts.first != 'twice') return null;
    return switch (KeyModifier.values.asNameMap()[parts.last]) {
      final modifier? => ModifierTwice(modifier),
      null => null,
    };
  }

  /// The shortcut [event] completes, or null; for a widget that records a
  /// shortcut.
  static ModifierTwice? completedBy(KeyEvent event) => switch (event) {
    KeyUpEvent() => _ModifierTaps.instance.completes(event),
    _ => null,
  };

  @override
  bool accepts(KeyEvent event, HardwareKeyboard state) =>
      event is KeyUpEvent &&
      _ModifierTaps.instance.completes(event)?.modifier == modifier;

  @override
  bool operator ==(Object other) =>
      other is ModifierTwice && other.modifier == modifier;

  @override
  int get hashCode => modifier.hashCode;

  @override
  String toString() => 'ModifierTwice($label)';
}

/// Follows every key event for presses of a modifier alone: a shortcut
/// sees only the events that reach its widget, and a key handled before
/// (a letter typed into a field) would not tell it that a press was not
/// alone.
final class _ModifierTaps() {
  static final instance = _ModifierTaps();

  bool _routed = false;

  /// Starts following the events, or goes on: the keyboard's handlers are
  /// cleared between tests, so each keymap that binds a modifier twice
  /// hands this one again.
  void listen() {
    HardwareKeyboard.instance
      ..removeHandler(_handle)
      ..addHandler(_handle);
    if (!_routed) {
      GestureBinding.instance.pointerRouter.addGlobalRoute(_pointer);
      _routed = true;
    }
  }

  /// A click with the modifier held is no press of it alone.
  void _pointer(PointerEvent event) {
    if (event is PointerDownEvent) {
      _alone = null;
      _tap = null;
    }
  }

  /// The modifier held alone so far, and since when.
  ({KeyModifier modifier, Duration since})? _alone;

  /// The last press of a modifier alone, and when it ended.
  ({KeyModifier modifier, Duration at})? _tap;

  /// The last event seen, and the shortcut it completed.
  KeyEvent? _last;
  ModifierTwice? _lastCompleted;

  bool _handle(KeyEvent event) {
    _lastCompleted = _step(event, apply: true);
    _last = event;
    return false;
  }

  /// The shortcut that [event] completes. The shortcuts may see the event
  /// before this follows it, or after.
  ModifierTwice? completes(KeyUpEvent event) =>
      identical(event, _last) ? _lastCompleted : _step(event, apply: false);

  ModifierTwice? _step(KeyEvent event, {required bool apply}) {
    var alone = _alone;
    var tap = _tap;
    ModifierTwice? completed;
    final modifier = KeyModifier.ofPhysical(event.physicalKey);
    switch (event) {
      case KeyDownEvent():
        if (modifier != null && alone == null && !_othersHeld(modifier)) {
          alone = (modifier: modifier, since: event.timeStamp);
        } else {
          alone = null;
          tap = null;
        }
      case KeyRepeatEvent():
        break;
      case KeyUpEvent():
        if (alone != null && modifier != null && modifier == alone.modifier) {
          final quick = event.timeStamp - alone.since <= ModifierTwice.interval;
          if (!quick) {
            tap = null;
          } else if (tap != null &&
              tap.modifier == modifier &&
              event.timeStamp - tap.at <= ModifierTwice.interval * 2) {
            completed = ModifierTwice(modifier);
            tap = null;
          } else {
            tap = (modifier: modifier, at: event.timeStamp);
          }
        }
        alone = null;
    }
    if (apply) {
      _alone = alone;
      _tap = tap;
    }
    return completed;
  }

  /// Whether a key other than [modifier]'s is held.
  bool _othersHeld(KeyModifier modifier) => HardwareKeyboard
      .instance
      .physicalKeysPressed
      .any((key) => !modifier.keys.contains(key));
}

/// Where a command's shortcuts work. The shell's scope is [ShellScope];
/// an app adds its own as an enum that implements this.
abstract interface class CommandScope() implements Enum {}

enum ShellScope() implements CommandScope {
  /// Anywhere in the window.
  workspace,
}

/// A command the user can bind keys to. Each app lists its commands as an
/// enum that implements this, beside the shell's `CommonCommand`
/// (`docs/architecture/006-app-family.md#commands-settings-and-storage-across-packages`).
abstract interface class CommandSpec() implements Enum {
  CommandScope get scope;

  /// The keys the command has until the user changes them, written for a
  /// keyboard with Ctrl: what a platform makes of them is
  /// [PlatformDefaults.platformDefaults].
  List<Shortcut> get defaults;

  /// The keys on macOS where [defaults] with Command in place of Ctrl do not
  /// do: the system has them, or they edit text there.
  List<Shortcut>? get macDefaults;

  /// What the command's shortcuts invoke.
  Intent get intent;
}

extension PlatformDefaults on CommandSpec {
  /// The command's default keys on this platform.
  List<Shortcut> get platformDefaults => usesMacKeyboard
      ? macDefaults ??
            [
              for (final shortcut in defaults)
                switch (shortcut) {
                  KeyCombo() => shortcut.withCommand,
                  ModifierTwice() => shortcut,
                },
            ]
      : defaults;
}

/// The shortcuts of an app's [commands]: each its defaults unless the user
/// changed them. A shortcut belongs to one command at most, whatever the
/// scopes: a narrower scope's shortcuts would hide the wider one's.
@immutable
final class const Keymap(
  /// Every command of the app, in the order the keymap settings list them.
  final List<CommandSpec> commands, [

  /// The commands whose shortcuts differ from the defaults; an empty list
  /// is a command without any.
  final Map<CommandSpec, List<Shortcut>> _changed = const {},
]) {
  /// The stored keymap; a command it does not name keeps its defaults.
  /// Commands are stored by name, so names are unique among [commands].
  factory parse(List<CommandSpec> commands, String? stored) {
    final defaults = Keymap(commands);
    if (stored == null || stored.isEmpty) return defaults;
    final Object? json;
    try {
      json = jsonDecode(stored);
    } on FormatException {
      return defaults;
    }
    if (json is! Map<String, Object?>) return defaults;
    final byName = {for (final command in commands) command.name: command};
    return Keymap(commands, {
      for (final MapEntry(:key, :value) in json.entries)
        if (byName[key] case final command? when value is List)
          command: [
            for (final s in value)
              if (s is String) ?Shortcut.parse(s),
          ],
    });
  }

  List<Shortcut> of(CommandSpec command) =>
      _changed[command] ?? command.platformDefaults;

  /// The shortcut tooltips and hints name: the command's first.
  Shortcut? primary(CommandSpec command) => of(command).firstOrNull;

  bool isChanged(CommandSpec command) => _changed.containsKey(command);

  /// The command [combo] is bound to.
  CommandSpec? commandOf(Shortcut combo) {
    for (final command in commands) {
      if (of(command).contains(combo)) return command;
    }
    return null;
  }

  Keymap bind(CommandSpec command, List<Shortcut> combos) {
    final changed = {..._changed};
    if (listEquals(combos, command.platformDefaults)) {
      changed.remove(command);
    } else {
      changed[command] = List.unmodifiable(combos);
    }
    return Keymap(commands, changed);
  }

  /// Adds [combo] to [command], taking it from the command that had it.
  Keymap add(CommandSpec command, Shortcut combo) {
    var keymap = this;
    final owner = commandOf(combo);
    if (owner == command) return this;
    if (owner != null) keymap = keymap.remove(owner, combo);
    return keymap.bind(command, [...keymap.of(command), combo]);
  }

  Keymap remove(CommandSpec command, Shortcut combo) =>
      bind(command, [...of(command)]..remove(combo));

  /// Gives [command] its defaults back. A default another command has
  /// taken meanwhile stays there.
  Keymap reset(CommandSpec command) {
    final changed = {..._changed}..remove(command);
    final others = Keymap(commands, changed);
    final free = [
      for (final combo in command.platformDefaults)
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

  /// The `Shortcuts` of the commands in [scope].
  Map<ShortcutActivator, Intent> shortcutsOf(CommandScope scope) {
    final shortcuts = {
      for (final command in commands)
        if (command.scope == scope)
          for (final combo in of(command)) combo: command.intent,
    };
    // A modifier pressed twice is told from the first press of the app on.
    if (shortcuts.keys.any((s) => s is ModifierTwice)) {
      _ModifierTaps.instance.listen();
    }
    return shortcuts;
  }

  @override
  bool operator ==(Object other) =>
      other is Keymap &&
      listEquals(other.commands, commands) &&
      other._changed.length == _changed.length &&
      _changed.entries.every((e) => listEquals(other._changed[e.key], e.value));

  @override
  int get hashCode => Object.hash(
    Object.hashAll(commands),
    Object.hashAllUnordered(
      _changed.entries.map((e) => Object.hash(e.key, Object.hashAll(e.value))),
    ),
  );
}
