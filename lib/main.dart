import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'features/workflow_canvas/ui/workflow_canvas_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      fullScreen: true,
      skipTaskbar: false,
      title: 'Workflow Tool',
    );
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.setResizable(false);
      await windowManager.setFullScreen(true);
      await windowManager.show();
      await windowManager.focus();
    });
  }

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Workflow Tool',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF171520),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF7EDB),
          brightness: Brightness.dark,
          primary: const Color(0xFFFF7EDB),
          secondary: const Color(0xFF03EDF9),
          tertiary: const Color(0xFF72F1B8),
          error: const Color(0xFFFE4450),
          surface: const Color(0xFF241B2F),
        ),
        fontFamily: 'Segoe UI',
        useMaterial3: true,
      ),
      home: const WorkflowCanvasScreen(),
    );
  }
}
