import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_shell/shell_database.dart';
import 'package:rose_shell/window_geometry.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('rose/window');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late ShellDatabase db;
  late List<MethodCall> calls;
  setUp(() {
    db = ShellDatabase(sqlite3.openInMemory());
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    db.close();
  });

  /// A report from the runner, as it arrives on the channel.
  Future<void> report(Map<String, Object> geometry) =>
      messenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('changed', geometry),
        ),
        (_) {},
      );

  test('a first start hands the runner nothing to restore', () async {
    await WindowGeometry.restore(db);
    expect(calls.single.method, 'restore');
    expect(calls.single.arguments, isEmpty);
  });

  test('the reported geometry is restored at the next start', () async {
    await WindowGeometry.restore(db);
    await report({
      'x': 40,
      'y': 30,
      'width': 1600,
      'height': 900,
      'maximized': false,
    });

    calls.clear();
    await WindowGeometry.restore(db);
    expect(calls.single.arguments, {
      'x': 40,
      'y': 30,
      'width': 1600,
      'height': 900,
    });
  });

  test('a maximized window keeps the size it had before', () async {
    await WindowGeometry.restore(db);
    await report({'x': 0, 'y': 0, 'width': 1600, 'height': 900});
    await report({'maximized': true});

    calls.clear();
    await WindowGeometry.restore(db);
    expect(calls.single.arguments, {
      'x': 0,
      'y': 0,
      'width': 1600,
      'height': 900,
      'maximized': true,
    });
  });

  test('without the runner nothing is restored or saved', () async {
    messenger.setMockMethodCallHandler(channel, null);
    await WindowGeometry.restore(db);
    await report({'width': 1600, 'height': 900});
    expect(db.setting('window_width'), isNull);
  });
}
