import 'package:material_ui/material_ui.dart';

import '../home/home_screen.dart';
import '../library/library_screen.dart';
import '../projects/projects_screen.dart';
import '../settings/settings_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  void _go(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _index != 0) _go(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            HomeScreen(
              onOpenProjects: () => _go(1),
              onOpenLibrary: () => _go(2),
              onOpenSettings: () => _go(3),
            ),
            const ProjectsScreen(),
            const LibraryScreen(),
            const SettingsScreen(),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _go,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(
                selectedIcon: Icon(Icons.grid_view_rounded),
                icon: Icon(Icons.grid_view_outlined),
                label: 'Home',
              ),
              NavigationDestination(
                selectedIcon: Icon(Icons.folder_copy_rounded),
                icon: Icon(Icons.folder_copy_outlined),
                label: 'Projects',
              ),
              NavigationDestination(
                selectedIcon: Icon(Icons.menu_book_rounded),
                icon: Icon(Icons.menu_book_outlined),
                label: 'Library',
              ),
              NavigationDestination(
                selectedIcon: Icon(Icons.tune_rounded),
                icon: Icon(Icons.tune_outlined),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
