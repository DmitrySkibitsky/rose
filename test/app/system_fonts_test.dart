import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/app/app_theme.dart';
import 'package:wingbase/app/system_fonts.dart';
import 'package:wingbase/state/settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('wingbase/system_fonts');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void answer(Object? Function(MethodCall call) reply) =>
      messenger.setMockMethodCallHandler(channel, (call) async => reply(call));

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test("the runner's defaults are the desktop's families", () async {
    answer(
      (call) => switch (call.method) {
        'defaults' => {'interface': 'Inter', 'monospace': null},
        _ => null,
      },
    );
    final fonts = await SystemFonts.load();
    expect((fonts.interface, fonts.monospace), ('Inter', null));
  });

  test('without the runner no family is known', () async {
    final fonts = await SystemFonts.load();
    expect((fonts.interface, fonts.monospace), (null, null));
    expect(await SystemFonts.families(), isEmpty);
  });

  test('the installed families come sorted by name, ignoring case', () async {
    answer(
      (call) => [
        ['ZedMono Nerd Font', true],
        ['cursor.pcf', false],
        ['DejaVu Sans', false],
      ],
    );
    final families = await SystemFonts.families();
    expect(
      [for (final f in families) (f.name, f.monospace)],
      [
        ('cursor.pcf', false),
        ('DejaVu Sans', false),
        ('ZedMono Nerd Font', true),
      ],
    );
  });

  test('a chosen family wins over the system one', () {
    const system = SystemFonts(interface: 'Inter', monospace: 'Fira Code');
    expect(
      system.resolve(const AppSettings()),
      const AppFonts(interface: 'Inter', grid: 'Inter', code: 'Fira Code'),
    );
    expect(
      system.resolve(
        const AppSettings(
          interfaceFont: 'Ubuntu',
          gridFont: 'Iosevka',
          editorFont: 'Hack',
        ),
      ),
      const AppFonts(interface: 'Ubuntu', grid: 'Iosevka', code: 'Hack'),
    );
  });

  test('the editor falls back to the monospace alias, the rest to Flutter', () {
    expect(const SystemFonts().resolve(const AppSettings()), const AppFonts());
    expect(const AppFonts().code, AppFonts.monospace);
  });
}
