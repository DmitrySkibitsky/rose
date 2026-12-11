import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/state/keymap.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  const ctrlW = KeyCombo(.w, control: true);
  const ctrlF4 = KeyCombo(.f4, control: true);
  const ctrlShiftK = KeyCombo(.k, control: true, shift: true);

  test('rosebase lists each of its commands once', () {
    expect(rosebaseCommands.toSet(), {
      ...CommonCommand.values,
      ...DbCommand.values,
    });
    expect(rosebaseCommands, hasLength(rosebaseCommands.toSet().length));
  });

  test('no shortcut is a default of two commands', () {
    final all = [for (final c in rosebaseCommands) ...c.defaults];
    expect(all.toSet(), hasLength(all.length));
    expect(all.every((c) => c.isValid), isTrue);
  });

  test('macOS defaults are free of each other and of the system', () {
    debugDefaultTargetPlatformOverride = .macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final all = [for (final c in rosebaseCommands) ...c.platformDefaults];
    expect(all.toSet(), hasLength(all.length));
    expect(all.every((c) => c.isValid), isTrue);
    // Hide, quit, minimize, the app switcher, its windows, Spotlight and
    // VoiceOver.
    for (final key in <ShortcutKey>[
      .h,
      .q,
      .m,
      .tab,
      .backquote,
      .space,
      .f5,
    ]) {
      expect(all, isNot(contains(KeyCombo(key, meta: true))));
    }
    // What edits text in a field: the commands would take it from there.
    for (final key in <ShortcutKey>[
      .arrowLeft,
      .arrowRight,
      .arrowUp,
      .arrowDown,
      .backspace,
    ]) {
      expect(all, isNot(contains(KeyCombo(key, alt: true))));
      expect(all, isNot(contains(KeyCombo(key, meta: true))));
    }
  });

  test('a command keeps its defaults until it is changed', () {
    const keymap = defaultKeymap;
    expect(keymap.of(CommonCommand.closeTab), [ctrlF4, ctrlW]);
    expect(keymap.primary(CommonCommand.closeTab), ctrlF4);
    expect(keymap.commandOf(ctrlW), CommonCommand.closeTab);
    expect(keymap.isChanged(CommonCommand.closeTab), isFalse);
  });

  test('adding a shortcut takes it from the command that had it', () {
    final keymap = defaultKeymap.add(DbCommand.newConsole, ctrlW);
    expect(keymap.of(DbCommand.newConsole), [
      const KeyCombo(.t, control: true),
      ctrlW,
    ]);
    expect(keymap.of(CommonCommand.closeTab), [ctrlF4]);
    expect(keymap.commandOf(ctrlW), DbCommand.newConsole);
    expect(keymap.isChanged(CommonCommand.closeTab), isTrue);
  });

  test('a command whose shortcuts are the defaults again is not changed', () {
    final keymap = defaultKeymap
        .remove(CommonCommand.closeTab, ctrlW)
        .add(CommonCommand.closeTab, ctrlW);
    expect(keymap.isChanged(CommonCommand.closeTab), isFalse);
    expect(keymap, defaultKeymap);
  });

  test('a reset gives back the defaults no other command has taken', () {
    final keymap = defaultKeymap
        .bind(CommonCommand.closeTab, const [])
        .add(DbCommand.newConsole, ctrlW);
    final reset = keymap.reset(CommonCommand.closeTab);
    expect(reset.of(CommonCommand.closeTab), [ctrlF4]);
    expect(reset.commandOf(ctrlW), DbCommand.newConsole);
    expect(
      reset.reset(DbCommand.newConsole).reset(CommonCommand.closeTab),
      defaultKeymap,
    );
  });

  test('a keymap survives storage; unknown names are skipped', () {
    final keymap = defaultKeymap
        .bind(DbCommand.runQuery, const [])
        .add(DbCommand.openHistory, ctrlShiftK);
    expect(Keymap.parse(rosebaseCommands, keymap.encode()), keymap);
    expect(
      Keymap.parse(
        rosebaseCommands,
        '{"gone":["control+k"],"openHistory":["nokey","alt+h"]}',
      ).of(DbCommand.openHistory),
      [const KeyCombo(.h, alt: true)],
    );
    expect(Keymap.parse(rosebaseCommands, 'not json'), defaultKeymap);
    expect(Keymap.parse(rosebaseCommands, null), defaultKeymap);
  });

  test('the keymap is saved with the settings', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    ProviderContainer start() {
      final c = ProviderContainer(overrides: [...appOverrides(db)]);
      addTearDown(c.dispose);
      return c;
    }

    final first = start();
    final settings = first.read(shellSettingsProvider);
    first
        .read(shellSettingsProvider.notifier)
        .update(
          settings.copyWith(
            keymap: settings.keymap.add(DbCommand.openHistory, ctrlShiftK),
          ),
        );
    expect(
      start().read(keymapProvider).commandOf(ctrlShiftK),
      DbCommand.openHistory,
    );
  });

  group('matching', () {
    const ctrlS = KeyCombo(.s, control: true, alt: true);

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
