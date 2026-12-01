import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/app_repository.dart';
import 'data/app_settings.dart';
import 'ui/shell/app_shell.dart';

class ConcreteLabApp extends StatelessWidget {
  const ConcreteLabApp({
    super.key,
    required this.repository,
    required this.settings,
  });

  final AppRepository repository;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppRepository>.value(value: repository),
        ChangeNotifierProvider<AppSettings>.value(value: settings),
      ],
      child: Consumer<AppSettings>(
        builder: (context, current, _) {
          return MaterialApp(
            title: 'ConcreteLab',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: current.themeMode,
            home: const AppShell(),
          );
        },
      ),
    );
  }
}
