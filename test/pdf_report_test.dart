import 'package:concretelab/data/app_settings.dart';
import 'package:concretelab/data/design_record.dart';
import 'package:concretelab/data/project.dart';
import 'package:concretelab/domain/mix_design_engine.dart';
import 'package:concretelab/domain/models/enums.dart';
import 'package:concretelab/domain/models/mix_design_input.dart';
import 'package:concretelab/services/pdf_report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('builds a PDF report with the bundled fonts', (tester) async {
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
    final project = Project(
      id: 1,
      name: 'Test project',
      client: 'Test client',
      location: 'Pune',
      createdAt: now,
      updatedAt: now,
    );

    final bytes = await MixReportPdf.build(
      design: design,
      project: project,
      settings: settings,
    );

    expect(bytes.length, greaterThan(5000));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
