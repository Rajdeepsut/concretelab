import '../domain/models/enums.dart';
import '../domain/models/mix_design_input.dart';
import 'app_repository.dart';
import 'design_record.dart';
import 'project.dart';

abstract final class DemoData {
  DemoData._();

  static const workedExampleInput = MixDesignInput(
    grade: ConcreteGrade.m30,
    exposure: ExposureClass.moderate,
    memberType: MemberType.reinforced,
    slumpMm: 100,
    placement: PlacementMethod.pumped,
    pumpReductionPercent: 5,
    batchVolume: 0.05,
    cementType: CementType.opc53,
    cementSg: 3.15,
    faZone: FineAggregateZone.zoneII,
    faType: FineAggregateType.naturalSand,
    faSg: 2.65,
    faMoisturePercent: 2.0,
    faAbsorptionPercent: 1.0,
    caNominalSize: 20,
    caShape: CoarseAggregateShape.angular,
    caSg: 2.70,
    caMoisturePercent: 0.8,
    caAbsorptionPercent: 0.5,
    admixtureType: AdmixtureType.superplasticizer,
    admixtureDosagePercent: 1.0,
    admixtureWaterReductionPercent: 22,
    admixtureSg: 1.08,
    wcMode: WcMode.auto,
  );

  static Future<DesignRecord> createWorkedExample(AppRepository repository) async {
    final project = await repository.createProject(
      name: 'Worked example — M30 raft',
      client: 'ConcreteLab sample',
      location: 'Pune, Maharashtra',
      engineer: 'Site engineer',
      notes:
          'Reference mix demonstrating IS 10262:2019 proportioning with '
          'moisture correction. Replace the material data with your own.',
    );
    return repository.saveDesign(
      projectId: project.id!,
      title: 'M30 · worked example',
      input: workedExampleInput,
    );
  }

  /// Creates a small, realistic set of projects for previews and screenshots.
  static Future<void> seed(AppRepository repository) async {
    final now = DateTime.now();

    final skyline = await repository.createProject(
      name: 'Skyline Residency — raft',
      client: 'Skyline Developers',
      location: 'Baner, Pune',
      engineer: 'A. Kulkarni',
      notes: 'M30 raft foundation, moderate exposure, pumped placement.',
    );
    await repository.saveDesign(
      projectId: skyline.id!,
      title: 'M30 raft · Revision 2',
      input: workedExampleInput,
    );
    await repository.saveDesign(
      projectId: skyline.id!,
      title: 'M30 raft · Revision 1',
      input: workedExampleInput.copyWith(
        slumpMm: 75,
        faMoisturePercent: 1.4,
        caMoisturePercent: 0.6,
      ),
    );

    final metro = await repository.createProject(
      name: 'Metro Pier P-12',
      client: 'NCR Metro Rail',
      location: 'Sector 21, Noida',
      engineer: 'R. Iyer',
      notes: 'M40 pier, severe exposure, 75 mm slump.',
    );
    await repository.saveDesign(
      projectId: metro.id!,
      title: 'M40 pier · trial 1',
      input: workedExampleInput.copyWith(
        grade: ConcreteGrade.m40,
        exposure: ExposureClass.severe,
        slumpMm: 75,
        faMoisturePercent: 3.0,
        faAbsorptionPercent: 1.2,
        caMoisturePercent: 1.0,
        admixtureDosagePercent: 1.2,
        admixtureWaterReductionPercent: 25,
      ),
    );

    final boundary = await repository.createProject(
      name: 'Boundary wall — Phase 2',
      client: 'Greenfield Estate',
      location: 'Nashik',
      engineer: 'S. Deshmukh',
      notes: 'M20 plain concrete boundary wall, mild exposure.',
    );
    await repository.saveDesign(
      projectId: boundary.id!,
      title: 'M20 PCC · boundary wall',
      input: workedExampleInput.copyWith(
        grade: ConcreteGrade.m20,
        exposure: ExposureClass.mild,
        memberType: MemberType.plain,
        slumpMm: 50,
        placement: PlacementMethod.normal,
        cementType: CementType.opc43,
        faZone: FineAggregateZone.zoneIII,
        faMoisturePercent: 4.0,
        faAbsorptionPercent: 1.5,
        caMoisturePercent: 1.5,
        caAbsorptionPercent: 0.8,
        admixtureType: AdmixtureType.plasticizer,
        admixtureDosagePercent: 0.6,
        admixtureWaterReductionPercent: 8,
        admixtureSg: 1.10,
      ),
    );

    // Ensure the newest sample appears at the top of the home list.
    final touch = Project(
      id: skyline.id,
      name: skyline.name,
      client: skyline.client,
      location: skyline.location,
      engineer: skyline.engineer,
      notes: skyline.notes,
      createdAt: now.subtract(const Duration(days: 2)),
      updatedAt: now,
    );
    await repository.updateProject(touch);
  }
}
