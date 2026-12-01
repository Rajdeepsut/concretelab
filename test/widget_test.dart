import 'package:concretelab/app.dart';
import 'package:concretelab/data/app_repository.dart';
import 'package:concretelab/data/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('opens the ConcreteLab dashboard', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = await AppSettings.load();
    final repository = AppRepository.memory();
    await tester.pumpWidget(
      ConcreteLabApp(repository: repository, settings: settings),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recent mix designs'), findsOneWidget);
    expect(find.text('No mixes yet'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Projects'), findsWidgets);
    expect(find.text('Library'), findsWidgets);
  });
}
