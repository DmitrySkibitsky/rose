import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:rose_shell/app_spec.dart';
import 'package:rose_shell/app_version.dart';
import 'package:rose_shell/shell_app.dart';
import 'package:rose_shell/shell_database.dart';
import 'package:rose_shell/system_fonts.dart';
import 'package:rose_shell/window_geometry.dart';

import 'app_spec.dart';
import 'workspace_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dataDir = await getApplicationSupportDirectory();
  await dataDir.create(recursive: true);
  final database = ShellDatabase(
    ShellDatabase.openFile(p.join(dataDir.path, 'rosegit.sqlite')),
  );
  // Known before the first frame, so the text does not change font after it.
  final systemFonts = await SystemFonts.load();
  final appVersion = await AppVersion.load();
  await WindowGeometry.restore(database);
  runApp(
    ProviderScope(
      overrides: [
        shellDatabaseProvider.overrideWithValue(database),
        appSpecProvider.overrideWithValue(rosegitSpec),
        systemFontsProvider.overrideWithValue(systemFonts),
        appVersionProvider.overrideWithValue(appVersion),
      ],
      child: const RosegitApp(),
    ),
  );
}

class RosegitApp extends StatelessWidget {
  const RosegitApp({super.key});

  @override
  Widget build(BuildContext context) =>
      const ShellApp(supportedLocales: [Locale('en')], home: WorkspacePage());
}
