import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_shell/keymap.dart';

enum _Scope implements CommandScope { panel }

class _Run extends Intent {
  const _Run();
}

class _Stop extends Intent {
  const _Stop();
}

enum _Command implements CommandSpec {
  run(ShellScope.workspace, [KeyCombo(ShortcutKey.r, control: true)], _Run()),
  stop(_Scope.panel, [KeyCombo(ShortcutKey.s, control: true)], _Stop());

  const _Command(this.scope, this.defaults, this.intent);

  @override
  final CommandScope scope;
  @override
  final List<KeyCombo> defaults;
  @override
  final Intent intent;
}

void main() {
  const ctrlShiftK = KeyCombo(ShortcutKey.k, control: true, shift: true);
  const ctrlF4 = KeyCombo(ShortcutKey.f4, control: true);
  const keymap = Keymap(_Command.values);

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

  test("a scope's shortcuts invoke its commands' intents", () {
    expect(keymap.shortcutsOf(ShellScope.workspace), {
      const KeyCombo(ShortcutKey.r, control: true): const _Run(),
    });
    expect(keymap.shortcutsOf(_Scope.panel), {
      const KeyCombo(ShortcutKey.s, control: true): const _Stop(),
    });
  });

  test('a keymap stores its commands by name', () {
    final changed = keymap.add(_Command.stop, ctrlShiftK);
    expect(changed.encode(), '{"stop":["control+s","control+shift+k"]}');
    expect(Keymap.parse(_Command.values, changed.encode()), changed);
  });
}
