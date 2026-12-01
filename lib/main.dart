import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/app_repository.dart';
import 'data/app_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await AppSettings.load();
  final repository = AppRepository();
  await repository.load();
  runApp(ConcreteLabApp(repository: repository, settings: settings));
}
