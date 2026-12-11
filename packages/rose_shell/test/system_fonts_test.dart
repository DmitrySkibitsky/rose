import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_shell/src/messages.g.dart';
import 'package:rose_ui/rose_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const codec = FontsApi.pigeonChannelCodec;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// Answers [method] of the runner's FontsApi with [result].
  void answer(String method, Object? result) =>
      messenger.setMockDecodedMessageHandler<Object?>(
        BasicMessageChannel(
          'dev.flutter.pigeon.rose_shell.FontsApi.$method',
          codec,
        ),
        result == null ? null : (_) async => <Object?>[result],
      );

  tearDown(() {
    answer('defaults', null);
    answer('families', null);
  });

  test("the runner's defaults are the desktop's families", () async {
    answer('defaults', DesktopFonts(interfaceFont: 'Inter'));
    final fonts = await SystemFonts.load();
    expect((fonts.interface, fonts.monospace), ('Inter', null));
  });

  test('without the runner no family is known', () async {
    final fonts = await SystemFonts.load();
    expect((fonts.interface, fonts.monospace), (null, null));
    expect(await SystemFonts.families(), isEmpty);
  });

  test('the installed families come sorted by name, ignoring case', () async {
    answer('families', [
      FontFamilyInfo(name: 'ZedMono Nerd Font', monospace: true),
      FontFamilyInfo(name: 'cursor.pcf', monospace: false),
      FontFamilyInfo(name: 'DejaVu Sans', monospace: false),
    ]);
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
      system.resolve(),
      const AppFonts(interface: 'Inter', grid: 'Inter', code: 'Fira Code'),
    );
    expect(
      system.resolve(interface: 'Ubuntu', grid: 'Iosevka', code: 'Hack'),
      const AppFonts(interface: 'Ubuntu', grid: 'Iosevka', code: 'Hack'),
    );
  });

  test('the editor falls back to the monospace alias, the rest to Flutter', () {
    expect(const SystemFonts().resolve(), const AppFonts());
    expect(const AppFonts().code, AppFonts.monospace);
  });
}
