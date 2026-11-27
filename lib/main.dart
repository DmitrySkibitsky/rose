import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/grid_lab_page.dart';
import 'features/query/query_page.dart';

/// `wingbase [database.sqlite]`: opens the file in the query console.
void main(List<String> args) {
  runApp(
    ProviderScope(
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
