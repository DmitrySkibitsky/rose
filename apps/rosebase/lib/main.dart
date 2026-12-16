import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import 'app/editor_bench_page.dart';
import 'app/grid_lab_page.dart';
import 'app/workspace_page.dart';
import 'l10n/l10n.dart';
import 'state/profiles.dart';
import 'state/settings.dart';
import 'storage/app_database.dart';

/// `rosebase [file.sqlite | saved data source name]`: opens a console on
/// it.
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_jackcessLicense);
  registerBundledFontLicenses();
  final dataDir = await getApplicationSupportDirectory();
  await dataDir.create(recursive: true);
  final appDatabase = AppDatabase.open(p.join(dataDir.path, 'rosebase.sqlite'));
  // Known before the first frame, so the text does not change font after it.
  final systemFonts = await SystemFonts.load();
  final appVersion = await AppVersion.load();
  final ownTitleBar = await WindowControls.ownTitleBar();
  final log = startLogging(
    app: 'rosebase',
    version: appVersion,
    supportDir: dataDir,
  );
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
        ownTitleBarProvider.overrideWithValue(ownTitleBar),
        appLogProvider.overrideWithValue(log),
      ],
      child: RosebaseApp(initialDatabase: args.isEmpty ? null : args.first),
    ),
  );
}

/// The Access sort order tables come from Jackcess, which is not a package
/// and so not in the package licenses.
Stream<LicenseEntry> _jackcessLicense() async* {
  yield LicenseEntryWithLineBreaks(const [
    'Jackcess',
  ], await rootBundle.loadString('assets/licenses/jackcess.txt'));
}

class const RosebaseApp({super.key, final String? initialDatabase})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (gridFont, editorFont) = ref.watch(
      dbSettingsProvider.select((s) => (s.gridFont, s.editorFont)),
    );
    return ShellApp(
      // The grid lab benchmarks a fixed look: no settings apply to it.
      // ignore: avoid_redundant_argument_values, false only without the define.
      fixedLook: gridLabRequested,
      supportedLocales: appLocales,
      localizationsDelegates: const [AppLocalizations.delegate],
      fonts: (system, settings) => system.resolve(
        interface: settings.interfaceFont,
        grid: gridFont,
        code: editorFont,
      ),
      home: editorBenchRequested
          ? const EditorBenchPage()
          : gridLabRequested
          ? const GridLabPage()
          : WorkspacePage(initialDatabase: initialDatabase),
    );
  }
}
