import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app/app_theme.dart';
import 'app/editor_bench_page.dart';
import 'app/grid_lab_page.dart';
import 'app/ui_scale.dart';
import 'app/workspace_page.dart';
import 'state/profiles.dart';
import 'state/settings.dart';
import 'storage/app_database.dart';

/// `wingbase [file.sqlite | saved data source name]`: opens a console on
/// it.
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final dataDir = await getApplicationSupportDirectory();
  await dataDir.create(recursive: true);
  final appDatabase = AppDatabase.open(p.join(dataDir.path, 'wingbase.sqlite'));
  runApp(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(appDatabase)],
      child: WingbaseApp(initialDatabase: args.isEmpty ? null : args.first),
    ),
  );
}

class WingbaseApp extends ConsumerWidget {
  const WingbaseApp({super.key, this.initialDatabase});

  final String? initialDatabase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (themeMode, uiScale, light, dark, fontSize) = ref.watch(
      settingsProvider.select((s) {
        // The grid lab benchmarks a fixed look: no settings apply to it.
        final shown = gridLabRequested ? const AppSettings() : s;
        return (
          shown.themeMode,
          shown.uiScale,
          shown.lightColorTheme,
          shown.darkColorTheme,
          shown.uiFontSize,
        );
      }),
    );
    return MaterialApp(
      title: 'Wingbase',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      // Wraps the navigator, so dialogs and menus scale too.
      builder: (context, child) => UiScale(scale: uiScale, child: child!),
      theme: appTheme(light, fontSize: fontSize),
      darkTheme: appTheme(dark, fontSize: fontSize),
      home: editorBenchRequested
          ? const EditorBenchPage()
          : gridLabRequested
          ? const GridLabPage()
          : WorkspacePage(initialDatabase: initialDatabase),
    );
  }
}
