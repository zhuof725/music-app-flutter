import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'screens/root_shell.dart';
import 'services/settings_store.dart';
import 'services/source_store.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LiquidGlassWidgets.initialize();
  await SettingsStore.instance.load();
  await SourceStore.instance.load();
  runApp(LiquidGlassWidgets.wrap(child: const MusicApp()));
}

class MusicApp extends StatelessWidget {
  const MusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '音乐',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE5484D),
          brightness: Brightness.light,
        ).copyWith(surface: Colors.white),
      ),
      home: const RootShell(),
    );
  }
}
