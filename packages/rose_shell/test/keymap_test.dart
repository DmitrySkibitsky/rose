import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_shell/rose_shell.dart';

enum _Scope() implements CommandScope {
  panel,
}

class const _Run() extends Intent;

class const _Stop() extends Intent;

class const _Find() extends Intent;

enum _Command(
  @override final CommandScope scope,
  @override final List<Shortcut> defaults,
  @override final Intent intent, {
  @override final List<Shortcut>? macDefaults,
}) implements CommandSpec {
  run(ShellScope.workspace, [KeyCombo(ShortcutKey.r, control: true)], _Run()),
  stop(
    _Scope.panel,
    [KeyCombo(.s, control: true)],
    _Stop(),
    macDefaults: [KeyCombo(.period, meta: true)],
  ),
  find(_Scope.panel, [ModifierTwice(.shift)], _Find()),
}

void main() {
  const ctrlShiftK = KeyCombo(.k, control: true, shift: true);
  const ctrlF4 = KeyCombo(.f4, control: true);
  const keymap = Keymap(_Command.values);

  test('a shortcut is named by its US keys, modifiers first', () {
    expect(
      const KeyCombo(
        .enter,
        control: true,
        shift: true,
        alt: true,
        meta: true,
      ).label,
      'Ctrl+Alt+Shift+Super+Enter',
    );
    expect(const KeyCombo(.equal, control: true).label, 'Ctrl+=');
    expect(const KeyCombo(.f5).label, 'F5');
  });

  test(
    'a key that types needs Ctrl, Alt or Super; a function key does not',
    () {
      expect(const KeyCombo(.a).isValid, isFalse);
      expect(const KeyCombo(.a, shift: true).isValid, isFalse);
      expect(const KeyCombo(.a, alt: true).isValid, isTrue);
      expect(const KeyCombo(.f2).isValid, isTrue);
    },
  );

  test('a shortcut survives storage', () {
    for (final combo in [ctrlShiftK, ctrlF4, const KeyCombo(.f1)]) {
      expect(KeyCombo.parse(combo.storageName), combo);
    }
    expect(ctrlShiftK.storageName, 'control+shift+k');
    expect(KeyCombo.parse('control+nokey'), isNull);
    expect(KeyCombo.parse('hyper+k'), isNull);
  });

  group('on macOS', () {
    setUp(() => debugDefaultTargetPlatformOverride = .macOS);
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('a default has Command in place of Ctrl, or keys of its own', () {
      expect(keymap.of(_Command.run), [const KeyCombo(.r, meta: true)]);
      expect(keymap.of(_Command.stop), [const KeyCombo(.period, meta: true)]);
      expect(keymap.of(_Command.find), [const ModifierTwice(.shift)]);
    });

    test('binding the platform defaults again leaves nothing changed', () {
      final changed = keymap.bind(_Command.run, const []);
      expect(changed.isChanged(_Command.run), isTrue);
      expect(changed.reset(_Command.run), keymap);
    });

    test('a shortcut is named by the signs of its modifiers', () {
      expect(const KeyCombo(.k, shift: true, meta: true).label, '⇧⌘K');
      expect(KeyModifier.describe([KeyModifier.alt]), '⌥');
    });
  });

  test("a scope's shortcuts invoke its commands' intents", () {
    expect(keymap.shortcutsOf(ShellScope.workspace), {
      const KeyCombo(.r, control: true): const _Run(),
    });
    expect(keymap.shortcutsOf(_Scope.panel), {
      const KeyCombo(.s, control: true): const _Stop(),
      const ModifierTwice(.shift): const _Find(),
    });
  });

  test('a keymap stores its commands by name', () {
    final changed = keymap.add(_Command.stop, ctrlShiftK);
    expect(changed.encode(), '{"stop":["control+s","control+shift+k"]}');
    expect(Keymap.parse(_Command.values, changed.encode()), changed);
  });

  group('a modifier pressed twice', () {
    test('is named and stored as its own kind', () {
      const twice = ModifierTwice(.shift);
      expect(twice.label, 'Shift, Shift');
      expect(twice.storageName, 'twice+shift');
      expect(Shortcut.parse('twice+shift'), twice);
      expect(Shortcut.parse('control+k'), const KeyCombo(.k, control: true));
      expect(Shortcut.parse('twice+k'), isNull);
      expect(twice.isValid, isTrue);
      final changed = keymap.bind(_Command.run, [twice]);
      expect(changed.encode(), '{"run":["twice+shift"]}');
      expect(Keymap.parse(_Command.values, changed.encode()), changed);
    });

    /// Counts the times the [_Find] command fires in a focused panel.
    Future<List<void>> pumpPanel(WidgetTester tester) async {
      final found = <void>[];
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFF000000),
          builder: (context, _) => Shortcuts(
            shortcuts: keymap.shortcutsOf(_Scope.panel),
            child: Actions(
              actions: {
                _Find: CallbackAction<_Find>(onInvoke: (_) => found.add(null)),
              },
              child: const Focus(autofocus: true, child: SizedBox()),
            ),
          ),
        ),
      );
      await tester.pump();
      return found;
    }

    testWidgets('fires as the second press of Shift alone ends', (
      tester,
    ) async {
      final found = await pumpPanel(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      expect(found, isEmpty);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftRight);
      expect(found, isEmpty, reason: 'not before the key is released');
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftRight);
      expect(found, hasLength(1));
      await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      expect(found, hasLength(1), reason: 'a third press starts anew');
    });

    testWidgets('capitals typed with Shift do not fire it', (tester) async {
      final found = await pumpPanel(tester);
      for (final letter in [LogicalKeyboardKey.keyA, LogicalKeyboardKey.keyB]) {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(letter);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      }
      // A capital, then Shift alone: the first press was not alone.
      await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      expect(found, isEmpty);
      // A letter between two presses.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      expect(found, isEmpty);
    });

    testWidgets('a click with Shift held is no press alone', (tester) async {
      final found = await pumpPanel(tester);
      for (var i = 0; i < 2; i++) {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.tapAt(const Offset(10, 10));
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      }
      expect(found, isEmpty);
    });

    testWidgets('a press held long or a long pause between them does not '
        'fire it', (tester) async {
      await pumpPanel(tester);
      final keyboard = HardwareKeyboard.instance;
      ModifierTwice? press(Duration down, Duration up) {
        keyboard.handleKeyEvent(
          KeyDownEvent(
            physicalKey: PhysicalKeyboardKey.shiftLeft,
            logicalKey: LogicalKeyboardKey.shiftLeft,
            timeStamp: down,
          ),
        );
        final release = KeyUpEvent(
          physicalKey: PhysicalKeyboardKey.shiftLeft,
          logicalKey: LogicalKeyboardKey.shiftLeft,
          timeStamp: up,
        );
        keyboard.handleKeyEvent(release);
        return ModifierTwice.completedBy(release);
      }

      const ms = Duration(milliseconds: 1);
      expect(press(ms * 1000, ms * 1100), isNull);
      expect(press(ms * 1200, ms * 1300), const ModifierTwice(.shift));
      expect(press(ms * 5000, ms * 5100), isNull);
      expect(press(ms * 5200, ms * 6000), isNull, reason: 'held long');
      expect(press(ms * 6100, ms * 6200), isNull);
      expect(press(ms * 8000, ms * 8100), isNull, reason: 'a long pause');
    });
  });
}
