import 'package:flutter/material.dart';

import '../features/home/presentation/home_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/timer/presentation/timer_page.dart';
import 'app_scope.dart';
import 'theme/app_theme.dart';
import 'widgets/app_bottom_nav.dart';

/// Root widget: theme from the settings, and the three-tab shell.
class SolveMyCubeApp extends StatelessWidget {
  const SolveMyCubeApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: services,
      child: ListenableBuilder(
        listenable: services.settings,
        builder: (context, _) {
          final settings = services.settings.settings;
          return MaterialApp(
            title: 'SolveMyCube',
            debugShowCheckedModeBanner: false,
            themeMode: settings.themeMode,
            theme: AppTheme.build(brightness: Brightness.light, bodyFont: settings.fontFamily),
            darkTheme: AppTheme.build(brightness: Brightness.dark, bodyFont: settings.fontFamily),
            home: const AppShell(),
          );
        },
      ),
    );
  }
}

/// Home / Timer / Settings tabs. Each tab keeps its state when switching.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: const [HomePage(), TimerPage(), SettingsPage()]),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onSelected: (i) => setState(() => _index = i),
      ),
    );
  }
}
