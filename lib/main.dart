import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app/grid_lab_page.dart';
import 'features/query/query_page.dart';
import 'state/profiles.dart';
import 'storage/app_database.dart';

/// `wingbase [database.sqlite]`: opens the file in the query console.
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

class WingbaseApp extends StatelessWidget {
  const WingbaseApp({super.key, this.initialDatabase});

  final String? initialDatabase;

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF3B6EA8);
    return MaterialApp(
      title: 'Wingbase',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        visualDensity: VisualDensity.compact,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
        visualDensity: VisualDensity.compact,
      ),
      home: gridLabRequested
          ? const GridLabPage()
          : QueryPage(tabId: 'console-1', initialDatabase: initialDatabase),
    );
  }
}
