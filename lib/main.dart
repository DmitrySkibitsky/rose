import 'package:material_ui/material_ui.dart';

import 'app/grid_lab_page.dart';
import 'drivers/sqlite/sqlite_connection.dart';
import 'features/query/query_controller.dart';
import 'features/query/query_page.dart';

/// `wingbase [database.sqlite]`: opens the file in the query console.
void main(List<String> args) {
  runApp(WingbaseApp(initialDatabase: args.isEmpty ? null : args.first));
}

class WingbaseApp extends StatefulWidget {
  const WingbaseApp({super.key, this.initialDatabase});

  final String? initialDatabase;

  @override
  State<WingbaseApp> createState() => _WingbaseAppState();
}

class _WingbaseAppState extends State<WingbaseApp> {
  final QueryController _query = QueryController(
    openConnection: SqliteConnection.open,
  );

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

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
          : QueryPage(
              controller: _query,
              initialDatabase: widget.initialDatabase,
            ),
    );
  }
}
