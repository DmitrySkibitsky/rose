import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_shell/src/messages.g.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const prefix = 'dev.flutter.pigeon.rose_shell';
  const codec = WindowApi.pigeonChannelCodec;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late ShellDatabase db;
  late List<(String, List<Object?>)> calls;

  /// Answers [method] of the runner's WindowApi, recording its arguments.
  void host(String method) => messenger.setMockDecodedMessageHandler<Object?>(
    BasicMessageChannel('$prefix.WindowApi.$method', codec),
    (message) async {
      calls.add((method, message! as List<Object?>));
      return <Object?>[];
    },
  );

  void noHost(String method) => messenger.setMockDecodedMessageHandler<Object?>(
    BasicMessageChannel('$prefix.WindowApi.$method', codec),
    null,
  );

  WindowState restored() => calls.single.$2.single! as WindowState;

  setUp(() {
    db = ShellDatabase(sqlite3.openInMemory());
    calls = [];
    host('restore');
    host('setMinimumSize');
  });
  tearDown(() {
    noHost('restore');
    noHost('setMinimumSize');
    db.close();
  });

  /// A report from the runner, as it arrives on its channel.
  Future<void> report(WindowState state) => messenger.handlePlatformMessage(
    '$prefix.WindowEvents.changed',
    codec.encodeMessage(<Object?>[state]),
    (_) {},
  );

  test('a first start hands the runner nothing to restore', () async {
    await WindowGeometry.restore(db);
    final state = restored();
    expect(
      (state.x, state.y, state.width, state.height, state.maximized),
      (null, null, null, null, false),
    );
  });

  test('the reported geometry is restored at the next start', () async {
    await WindowGeometry.restore(db);
    await report(
      WindowState(x: 40, y: 30, width: 1600, height: 900, maximized: false),
    );

    calls.clear();
    await WindowGeometry.restore(db);
    final state = restored();
    expect(
      (state.x, state.y, state.width, state.height, state.maximized),
      (40, 30, 1600, 900, false),
    );
  });

  test('a maximized window keeps the size it had before', () async {
    await WindowGeometry.restore(db);
    await report(WindowState(x: 0, y: 0, width: 1600, height: 900));
    await report(WindowState(maximized: true));

    calls.clear();
    await WindowGeometry.restore(db);
    final state = restored();
    expect(
      (state.x, state.y, state.width, state.height, state.maximized),
      (0, 0, 1600, 900, true),
    );
  });

  test('the minimum size follows the interface scale', () async {
    await WindowGeometry.setMinimumSize(WindowGeometry.minimumSize, 1.5);
    expect(calls.single.$1, 'setMinimumSize');
    expect(calls.single.$2, [540, 480]);
  });

  test('without the runner nothing is restored or saved', () async {
    noHost('restore');
    noHost('setMinimumSize');
    await WindowGeometry.restore(db);
    await WindowGeometry.setMinimumSize(WindowGeometry.minimumSize, 1);
    await report(WindowState(width: 1600, height: 900));
    expect(db.setting('window_width'), isNull);
  });
}
