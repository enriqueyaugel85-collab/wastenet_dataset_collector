import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'screens/home_screen.dart';
import 'services/dataset_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dataset = DatasetService();
  await dataset.initialize();
  runApp(WasteNetApp(dataset: dataset));
}

class WasteNetApp extends StatelessWidget {
  const WasteNetApp({super.key, required this.dataset});
  final DatasetService dataset;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WasteNet Collector',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF168451),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
        cardTheme: const CardThemeData(
          elevation: 0,
          margin: EdgeInsets.zero,
          color: Colors.white,
        ),
      ),
      home: HomeScreen(dataset: dataset),
    );
  }
}
