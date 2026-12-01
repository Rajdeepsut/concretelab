import 'package:concretelab/core/theme/app_theme.dart';
import 'package:concretelab/data/app_repository.dart';
import 'package:concretelab/data/app_settings.dart';
import 'package:concretelab/data/design_record.dart';
import 'package:concretelab/data/project.dart';
import 'package:concretelab/domain/mix_design_engine.dart';
import 'package:concretelab/domain/models/enums.dart';
import 'package:concretelab/domain/models/mix_design_input.dart';
import 'package:concretelab/ui/result/result_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('result screen shows the mix and all four tabs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = await AppSettings.load();
    const input = MixDesignInput(
      grade: ConcreteGrade.m30,
      exposure: ExposureClass.moderate,
      memberType: MemberType.reinforced,
      cementType: CementType.opc53,
    );
    final now = DateTime(2026, 1, 1);
    final design = DesignRecord(
      id: 1,
      projectId: 1,
      title: 'M30 trial mix',
      input: input,
      result: MixDesignEngine.calculate(input),
      createdAt: now,
      updatedAt: now,
    );
    final repository = AppRepository.memory(
      projects: [
        Project(
          id: 1,
          name: 'Demo project',
          createdAt: now,
          updatedAt: now,
        ),
      ],
      designs: [design],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppRepository>.value(value: repository),
          ChangeNotifierProvider<AppSettings>.value(value: settings),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ResultScreen(designId: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('M30 trial mix'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Checks'), findsOneWidget);
    expect(find.text('Batching'), findsOneWidget);

    await tester.tap(find.text('Batching'));
    await tester.pumpAndSettle();
    expect(find.text('Weigh this batch'), findsOneWidget);
    expect(find.text('Batch schedule'), findsOneWidget);

    await tester.tap(find.text('Steps'));
    await tester.pumpAndSettle();
    expect(find.textContaining('calculation steps'), findsOneWidget);
  });
}
