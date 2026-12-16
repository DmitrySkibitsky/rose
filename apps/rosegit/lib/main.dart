import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import 'app_spec.dart';
import 'workspace_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerBundledFontLicenses();
  final dataDir = await getApplicationSupportDirectory();
  await dataDir.create(recursive: true);
  final database = ShellDatabase(
    ShellDatabase.openFile(p.join(dataDir.path, 'rosegit.sqlite')),
  );
  // Known before the first frame, so the text does not change font after it.
  final systemFonts = await SystemFonts.load();
  final appVersion = await AppVersion.load();
  final ownTitleBar = await WindowControls.ownTitleBar();
  startLogging(app: 'rosegit', version: appVersion, supportDir: dataDir);
  await WindowGeometry.restore(database);
  runApp(
    ProviderScope(
      overrides: [
        shellDatabaseProvider.overrideWithValue(database),
        appSpecProvider.overrideWithValue(rosegitSpec),
        systemFontsProvider.overrideWithValue(systemFonts),
        appVersionProvider.overrideWithValue(appVersion),
        ownTitleBarProvider.overrideWithValue(ownTitleBar),
      ],
      child: const RosegitApp(),
    ),
  );
}

class const RosegitApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const ShellApp(supportedLocales: [Locale('en')], home: WorkspacePage());
}
