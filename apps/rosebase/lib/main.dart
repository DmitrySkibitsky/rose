import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:rose_shell/app_version.dart';
import 'package:rose_shell/system_fonts.dart';
import 'package:rose_shell/window_geometry.dart';
import 'package:rose_ui/app_theme.dart';
import 'package:rose_ui/ui_scale.dart';
import 'package:rose_ui/ui_strings.dart';

import 'app/branding.dart';
import 'app/editor_bench_page.dart';
import 'app/grid_lab_page.dart';
import 'app/workspace_page.dart';
import 'l10n/l10n.dart';
import 'state/keymap.dart';
import 'state/profiles.dart';
import 'state/settings.dart';
import 'storage/app_database.dart';

/// `rosebase [file.sqlite | saved data source name]`: opens a console on
/// it.
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final dataDir = await getApplicationSupportDirectory();
  await dataDir.create(recursive: true);
  final appDatabase = AppDatabase.open(p.join(dataDir.path, 'rosebase.sqlite'));
  // Known before the first frame, so the text does not change font after it.
  final systemFonts = await SystemFonts.load();
  final appVersion = await AppVersion.load();
  // The lab and the benchmarks keep the default window, so their reports
  // compare.
  if (!gridLabRequested && !editorBenchRequested) {
    await WindowGeometry.restore(appDatabase);
  }
  runApp(
    ProviderScope(
      overrides: [
        ...appOverrides(appDatabase),
        systemFontsProvider.overrideWithValue(systemFonts),
        appVersionProvider.overrideWithValue(appVersion),
      ],
      child: RosebaseApp(initialDatabase: args.isEmpty ? null : args.first),
    ),
  );
}

class RosebaseApp extends ConsumerWidget {
  const RosebaseApp({super.key, this.initialDatabase});

  final String? initialDatabase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final systemFonts = ref.watch(systemFontsProvider);
    // The grid lab benchmarks a fixed look: no settings apply to it.
    final shell = gridLabRequested
        ? const ShellSettings(keymap: defaultKeymap)
        : ref.watch(shellSettingsProvider);
    final (gridFont, editorFont) = ref.watch(
      dbSettingsProvider.select((s) => (s.gridFont, s.editorFont)),
    );
    final fonts = gridLabRequested
        ? const AppFonts()
        : systemFonts.resolve(
            interface: shell.interfaceFont,
            grid: gridFont,
            code: editorFont,
          );
    final (language, mode, uiScale, light, dark, contrast, fontSize) = (
      shell.language,
      shell.themeMode,
      shell.uiScale,
      shell.lightColorTheme,
      shell.darkColorTheme,
      shell.highContrast,
      shell.uiFontSize,
    );
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      locale: language.locale,
      supportedLocales: appLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        UiLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      themeMode: mode,
      // Wraps the navigator, so dialogs and menus scale too.
      builder: (context, child) => UiScale(scale: uiScale, child: child!),
      theme: appTheme(
        light,
        fontSize: fontSize,
        fonts: fonts,
        highContrast: contrast,
      ),
      darkTheme: appTheme(
        dark,
        fontSize: fontSize,
        fonts: fonts,
        highContrast: contrast,
      ),
      home: editorBenchRequested
          ? const EditorBenchPage()
          : gridLabRequested
          ? const GridLabPage()
          : WorkspacePage(initialDatabase: initialDatabase),
    );
  }
}
