import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/state/keymap.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  const ctrlW = KeyCombo(ShortcutKey.w, control: true);
  const ctrlF4 = KeyCombo(ShortcutKey.f4, control: true);
  const ctrlShiftK = KeyCombo(ShortcutKey.k, control: true, shift: true);

  test('no shortcut is a default of two commands', () {
    final all = [for (final c in Command.values) ...c.defaults];
    expect(all.toSet(), hasLength(all.length));
    expect(all.every((c) => c.isValid), isTrue);
  });

  test('a shortcut is named by its US keys, modifiers first', () {
    expect(
      const KeyCombo(
        ShortcutKey.enter,
        control: true,
        shift: true,
        alt: true,
        meta: true,
      ).label,
      'Ctrl+Alt+Shift+Super+Enter',
    );
    expect(const KeyCombo(ShortcutKey.equal, control: true).label, 'Ctrl+=');
    expect(const KeyCombo(ShortcutKey.f5).label, 'F5');
  });

  test(
    'a key that types needs Ctrl, Alt or Super; a function key does not',
    () {
      expect(const KeyCombo(ShortcutKey.a).isValid, isFalse);
      expect(const KeyCombo(ShortcutKey.a, shift: true).isValid, isFalse);
      expect(const KeyCombo(ShortcutKey.a, alt: true).isValid, isTrue);
      expect(const KeyCombo(ShortcutKey.f2).isValid, isTrue);
    },
  );

  test('a shortcut survives storage', () {
    for (final combo in [ctrlShiftK, ctrlF4, const KeyCombo(ShortcutKey.f1)]) {
      expect(KeyCombo.parse(combo.storageName), combo);
    }
    expect(ctrlShiftK.storageName, 'control+shift+k');
    expect(KeyCombo.parse('control+nokey'), isNull);
    expect(KeyCombo.parse('hyper+k'), isNull);
  });

  test('a command keeps its defaults until it is changed', () {
    const keymap = Keymap();
    expect(keymap.of(Command.closeTab), [ctrlF4, ctrlW]);
    expect(keymap.primary(Command.closeTab), ctrlF4);
    expect(keymap.commandOf(ctrlW), Command.closeTab);
    expect(keymap.isChanged(Command.closeTab), isFalse);
  });

  test('adding a shortcut takes it from the command that had it', () {
    final keymap = const Keymap().add(Command.newConsole, ctrlW);
    expect(keymap.of(Command.newConsole), [
      const KeyCombo(ShortcutKey.t, control: true),
      ctrlW,
    ]);
    expect(keymap.of(Command.closeTab), [ctrlF4]);
    expect(keymap.commandOf(ctrlW), Command.newConsole);
    expect(keymap.isChanged(Command.closeTab), isTrue);
  });

  test('a command whose shortcuts are the defaults again is not changed', () {
    final keymap = const Keymap()
        .remove(Command.closeTab, ctrlW)
        .add(Command.closeTab, ctrlW);
    expect(keymap.isChanged(Command.closeTab), isFalse);
    expect(keymap, const Keymap());
  });

  test('a reset gives back the defaults no other command has taken', () {
    final keymap = const Keymap()
        .bind(Command.closeTab, const [])
        .add(Command.newConsole, ctrlW);
    final reset = keymap.reset(Command.closeTab);
    expect(reset.of(Command.closeTab), [ctrlF4]);
    expect(reset.commandOf(ctrlW), Command.newConsole);
    expect(
      reset.reset(Command.newConsole).reset(Command.closeTab),
      const Keymap(),
    );
  });

  test('a keymap survives storage; unknown names are skipped', () {
    final keymap = const Keymap()
        .bind(Command.runQuery, const [])
        .add(Command.openHistory, ctrlShiftK);
    expect(Keymap.parse(keymap.encode()), keymap);
    expect(
      Keymap.parse('{"gone":["control+k"],"openHistory":["nokey","alt+h"]}')
          .of(Command.openHistory),
      [const KeyCombo(ShortcutKey.h, alt: true)],
    );
    expect(Keymap.parse('not json'), const Keymap());
    expect(Keymap.parse(null), const Keymap());
  });

  test('the keymap is saved with the settings', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    ProviderContainer start() {
      final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(c.dispose);
      return c;
    }

    final first = start();
    final settings = first.read(settingsProvider);
    first
        .read(settingsProvider.notifier)
        .update(
          settings.copyWith(
            keymap: settings.keymap.add(Command.openHistory, ctrlShiftK),
          ),
        );
    expect(
      start().read(keymapProvider).commandOf(ctrlShiftK),
      Command.openHistory,
    );
  });

  group('matching', () {
    const ctrlS = KeyCombo(ShortcutKey.s, control: true, alt: true);

    testWidgets('a shortcut matches its key under any layout', (tester) async {
      final keyboard = HardwareKeyboard.instance;
      bool accepts(LogicalKeyboardKey logical) => ctrlS.accepts(
        KeyDownEvent(
          physicalKey: PhysicalKeyboardKey.keyS,
          logicalKey: logical,
          timeStamp: Duration.zero,
        ),
        keyboard,
      );
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      // What the S key types on a Russian and on a Dvorak layout.
      expect(accepts(const LogicalKeyboardKey(0x44b)), isTrue);
      expect(accepts(LogicalKeyboardKey.keyO), isTrue);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      expect(accepts(LogicalKeyboardKey.keyS), isFalse);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    });

    testWidgets('an event is read as the shortcut of its key', (tester) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      final combo = KeyCombo.fromEvent(
        const KeyDownEvent(
          physicalKey: PhysicalKeyboardKey.keyW,
          logicalKey: LogicalKeyboardKey(0x446),
          timeStamp: Duration.zero,
        ),
        HardwareKeyboard.instance,
      );
      expect(combo, ctrlW);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    });
  });
}
