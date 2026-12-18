import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/app/file_dialogs.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/workspace.dart';

void main() {
  setUpWorkspace();
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('rosebase_sql_'));
  tearDown(() => dir.deleteSync(recursive: true));

  /// Drops [paths] on the window as the platform does.
  Future<void> drop(WidgetTester tester, List<String> paths) async {
    const codec = StandardMethodCodec();
    Future<void> send(String method, Object arguments) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'desktop_drop',
          codec.encodeMethodCall(MethodCall(method, arguments)),
          (_) {},
        );
    await send('entered', [800.0, 500.0]);
    await tester.pump();
    expect(
      find.text('Drop a SQL file or a database file to open it'),
      findsOneWidget,
    );
    await send('performOperation', paths);
    await tester.pump();
    // The console reads the file.
    await realIo(tester);
    await tester.pumpAndSettle();
  }

  /// A SQL file opened by dropping it, and the app's provider container.
  Future<(ProviderContainer, File)> openFile(WidgetTester tester) async {
    final file = File('${dir.path}/report.sql')
      ..writeAsStringSync('SELECT 1;\n');
    final container = await pumpApp(tester);
    await drop(tester, [file.path]);
    return (container, file);
  }

  Finder unsaved() => find.byTooltip('Unsaved changes');

  testDesktop('a dropped SQL file opens in a console with its text', (
    tester,
  ) async {
    final (container, file) = await openFile(tester);
    expect(
      find.text('Drop a SQL file or a database file to open it'),
      findsNothing,
    );
    final active = container.read(workspaceProvider).active;
    expect(active, isA<ConsoleTab>().having((t) => t.file, 'file', file.path));
    expect(active!.title, 'report.sql');
    expect(code(tester).text, 'SELECT 1;\n');
    expect(unsaved(), findsNothing);
  });

  testDesktop('an edit marks the file unsaved until Ctrl+S saves it', (
    tester,
  ) async {
    final (_, file) = await openFile(tester);
    await typeSql(tester, 'SELECT 2;\n');
    expect(unsaved(), findsWidgets);
    expect(file.readAsStringSync(), 'SELECT 1;\n');
    await pressCtrl(tester, LogicalKeyboardKey.keyS);
    await realIo(tester);
    expect(file.readAsStringSync(), 'SELECT 2;\n');
    expect(unsaved(), findsNothing);
  });

  testDesktop('closing a file with unsaved changes asks first', (tester) async {
    final (container, file) = await openFile(tester);
    await typeSql(tester, 'SELECT 2;\n');
    await pressCtrl(tester, LogicalKeyboardKey.keyW);
    await tester.pumpAndSettle();
    expect(find.text('Close without saving?'), findsOneWidget);
    expect(find.text(file.path), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(container.read(workspaceProvider).active?.title, 'report.sql');
    await pressCtrl(tester, LogicalKeyboardKey.keyW);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(
      container.read(workspaceProvider).tabs.map((t) => t.title),
      isNot(contains('report.sql')),
    );
    expect(file.readAsStringSync(), 'SELECT 1;\n');
  });

  testDesktop('a console saved as a file goes on editing it', (tester) async {
    final container = await pumpApp(
      tester,
      overrides: [
        saveFileChooserProvider.overrideWithValue(
          ({
            required suggestedName,
            required label,
            required extension,
          }) async => '${dir.path}/new.sql',
        ),
      ],
    );
    final console = container.read(workspaceProvider).active!;
    await typeSql(tester, 'SELECT 3;');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await pressCtrl(tester, LogicalKeyboardKey.keyS);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await realIo(tester);
    await tester.pumpAndSettle();
    expect(File('${dir.path}/new.sql').readAsStringSync(), 'SELECT 3;');
    final tab = container.read(workspaceProvider).active!;
    expect(tab.id, console.id);
    expect(tab.title, 'new.sql');
    await typeSql(tester, 'SELECT 4;');
    await pressCtrl(tester, LogicalKeyboardKey.keyS);
    await realIo(tester);
    expect(File('${dir.path}/new.sql').readAsStringSync(), 'SELECT 4;');
  });

  testDesktop('a dropped database file opens as a data source', (tester) async {
    final container = await pumpApp(tester);
    await drop(tester, ['/data/crm.sqlite']);
    expect(container.read(workspaceProvider).active?.title, 'crm.sqlite');
  });
}
