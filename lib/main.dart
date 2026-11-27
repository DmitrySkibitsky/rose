import 'package:material_ui/material_ui.dart';

import 'app/grid_lab_page.dart';

void main() {
  runApp(const WingbaseApp());
}

class WingbaseApp extends StatelessWidget {
  const WingbaseApp({super.key});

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
      home: const GridLabPage(),
    );
  }
}
