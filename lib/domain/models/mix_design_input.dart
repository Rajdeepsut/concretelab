import 'enums.dart';

const Object _unset = Object();

/// All technical inputs required to proportion a normal-weight concrete mix.
///
/// The engine is intentionally pure: the same input always produces the same
/// result, which keeps saved history reproducible and testable.
class MixDesignInput {
  const MixDesignInput({
    this.grade = ConcreteGrade.m25,
    this.exposure = ExposureClass.moderate,
    this.memberType = MemberType.reinforced,
    this.siteControl = SiteControl.good,
    this.slumpMm = 100,
    this.placement = PlacementMethod.normal,
    this.pumpReductionPercent = 5,
    this.batchVolume = 0.05,
    this.cementType = CementType.opc53,
    this.cementSg = 3.15,
    this.cementStrengthMpa,
    this.maxCementContent = Is456Defaults.maxCementContent,
    this.faZone = FineAggregateZone.zoneII,
    this.faType = FineAggregateType.naturalSand,
    this.faSg = 2.65,
    this.faMoisturePercent = 0,
    this.faAbsorptionPercent = 1.0,
    this.caNominalSize = 20,
    this.caShape = CoarseAggregateShape.angular,
    this.caSg = 2.70,
    this.caMoisturePercent = 0,
    this.caAbsorptionPercent = 0.5,
    this.admixtureType = AdmixtureType.superplasticizer,
    this.admixtureDosagePercent = 1.0,
    this.admixtureWaterReductionPercent = 22,
    this.admixtureSg = 1.08,
    this.wcMode = WcMode.auto,
    this.manualWc = 0.45,
    this.applyMoistureCorrection = true,
  });

  final ConcreteGrade grade;
  final ExposureClass exposure;
  final MemberType memberType;
  final SiteControl siteControl;

  final int slumpMm;
  final PlacementMethod placement;
  final double pumpReductionPercent;
  final double batchVolume;

  final CementType cementType;
  final double cementSg;
  final double? cementStrengthMpa;
  final double maxCementContent;

  final FineAggregateZone faZone;
  final FineAggregateType faType;
  final double faSg;
  final double faMoisturePercent;
  final double faAbsorptionPercent;

  final int caNominalSize;
  final CoarseAggregateShape caShape;
  final double caSg;
  final double caMoisturePercent;
  final double caAbsorptionPercent;

  final AdmixtureType admixtureType;
  final double admixtureDosagePercent;
  final double admixtureWaterReductionPercent;
  final double admixtureSg;

  final WcMode wcMode;
  final double manualWc;
  final bool applyMoistureCorrection;

  bool get hasAdmixture => admixtureType != AdmixtureType.none;

  double get effectivePumpReduction =>
      placement == PlacementMethod.pumped
          ? pumpReductionPercent.clamp(0, 10).toDouble()
          : 0;

  MixDesignInput copyWith({
    ConcreteGrade? grade,
    ExposureClass? exposure,
    MemberType? memberType,
    SiteControl? siteControl,
    int? slumpMm,
    PlacementMethod? placement,
    double? pumpReductionPercent,
    double? batchVolume,
    CementType? cementType,
    double? cementSg,
    Object? cementStrengthMpa = _unset,
    double? maxCementContent,
    FineAggregateZone? faZone,
    FineAggregateType? faType,
    double? faSg,
    double? faMoisturePercent,
    double? faAbsorptionPercent,
    int? caNominalSize,
    CoarseAggregateShape? caShape,
    double? caSg,
    double? caMoisturePercent,
    double? caAbsorptionPercent,
    AdmixtureType? admixtureType,
    double? admixtureDosagePercent,
    double? admixtureWaterReductionPercent,
    double? admixtureSg,
    WcMode? wcMode,
    double? manualWc,
    bool? applyMoistureCorrection,
  }) {
    return MixDesignInput(
      grade: grade ?? this.grade,
      exposure: exposure ?? this.exposure,
      memberType: memberType ?? this.memberType,
      siteControl: siteControl ?? this.siteControl,
      slumpMm: slumpMm ?? this.slumpMm,
      placement: placement ?? this.placement,
      pumpReductionPercent: pumpReductionPercent ?? this.pumpReductionPercent,
      batchVolume: batchVolume ?? this.batchVolume,
      cementType: cementType ?? this.cementType,
      cementSg: cementSg ?? this.cementSg,
      cementStrengthMpa: identical(cementStrengthMpa, _unset)
          ? this.cementStrengthMpa
          : cementStrengthMpa as double?,
      maxCementContent: maxCementContent ?? this.maxCementContent,
      faZone: faZone ?? this.faZone,
      faType: faType ?? this.faType,
      faSg: faSg ?? this.faSg,
      faMoisturePercent: faMoisturePercent ?? this.faMoisturePercent,
      faAbsorptionPercent: faAbsorptionPercent ?? this.faAbsorptionPercent,
      caNominalSize: caNominalSize ?? this.caNominalSize,
      caShape: caShape ?? this.caShape,
      caSg: caSg ?? this.caSg,
      caMoisturePercent: caMoisturePercent ?? this.caMoisturePercent,
      caAbsorptionPercent: caAbsorptionPercent ?? this.caAbsorptionPercent,
      admixtureType: admixtureType ?? this.admixtureType,
      admixtureDosagePercent:
          admixtureDosagePercent ?? this.admixtureDosagePercent,
      admixtureWaterReductionPercent: admixtureWaterReductionPercent ??
          this.admixtureWaterReductionPercent,
      admixtureSg: admixtureSg ?? this.admixtureSg,
      wcMode: wcMode ?? this.wcMode,
      manualWc: manualWc ?? this.manualWc,
      applyMoistureCorrection:
          applyMoistureCorrection ?? this.applyMoistureCorrection,
    );
  }

  Map<String, Object?> toJson() => {
        'grade': grade.name,
        'exposure': exposure.name,
        'memberType': memberType.name,
        'siteControl': siteControl.name,
        'slumpMm': slumpMm,
        'placement': placement.name,
        'pumpReductionPercent': pumpReductionPercent,
        'batchVolume': batchVolume,
        'cementType': cementType.name,
        'cementSg': cementSg,
        'cementStrengthMpa': cementStrengthMpa,
        'maxCementContent': maxCementContent,
        'faZone': faZone.name,
        'faType': faType.name,
        'faSg': faSg,
        'faMoisturePercent': faMoisturePercent,
        'faAbsorptionPercent': faAbsorptionPercent,
        'caNominalSize': caNominalSize,
        'caShape': caShape.name,
        'caSg': caSg,
        'caMoisturePercent': caMoisturePercent,
        'caAbsorptionPercent': caAbsorptionPercent,
        'admixtureType': admixtureType.name,
        'admixtureDosagePercent': admixtureDosagePercent,
        'admixtureWaterReductionPercent': admixtureWaterReductionPercent,
        'admixtureSg': admixtureSg,
        'wcMode': wcMode.name,
        'manualWc': manualWc,
        'applyMoistureCorrection': applyMoistureCorrection,
      };

  factory MixDesignInput.fromJson(Map<String, dynamic> json) {
    double d(String key, double fallback) =>
        (json[key] as num?)?.toDouble() ?? fallback;
    int i(String key, int fallback) => (json[key] as num?)?.toInt() ?? fallback;
    bool b(String key, bool fallback) =>
        json[key] is bool ? json[key] as bool : fallback;

    return MixDesignInput(
      grade: ConcreteGrade.fromName(json['grade'] as String?),
      exposure: ExposureClass.fromName(json['exposure'] as String?),
      memberType: MemberType.values.firstWhere(
        (m) => m.name == json['memberType'],
        orElse: () => MemberType.reinforced,
      ),
      siteControl: SiteControl.values.firstWhere(
        (s) => s.name == json['siteControl'],
        orElse: () => SiteControl.good,
      ),
      slumpMm: i('slumpMm', 100),
      placement: PlacementMethod.values.firstWhere(
        (p) => p.name == json['placement'],
        orElse: () => PlacementMethod.normal,
      ),
      pumpReductionPercent: d('pumpReductionPercent', 5),
      batchVolume: d('batchVolume', 0.05),
      cementType: CementType.fromName(json['cementType'] as String?),
      cementSg: d('cementSg', 3.15),
      cementStrengthMpa: (json['cementStrengthMpa'] as num?)?.toDouble(),
      maxCementContent: d('maxCementContent', Is456Defaults.maxCementContent),
      faZone: FineAggregateZone.fromName(json['faZone'] as String?),
      faType: FineAggregateType.fromName(json['faType'] as String?),
      faSg: d('faSg', 2.65),
      faMoisturePercent: d('faMoisturePercent', 0),
      faAbsorptionPercent: d('faAbsorptionPercent', 1.0),
      caNominalSize: i('caNominalSize', 20),
      caShape: CoarseAggregateShape.fromName(json['caShape'] as String?),
      caSg: d('caSg', 2.70),
      caMoisturePercent: d('caMoisturePercent', 0),
      caAbsorptionPercent: d('caAbsorptionPercent', 0.5),
      admixtureType: AdmixtureType.fromName(json['admixtureType'] as String?),
      admixtureDosagePercent: d('admixtureDosagePercent', 1.0),
      admixtureWaterReductionPercent:
          d('admixtureWaterReductionPercent', 22),
      admixtureSg: d('admixtureSg', 1.08),
      wcMode: WcMode.values.firstWhere(
        (w) => w.name == json['wcMode'],
        orElse: () => WcMode.auto,
      ),
      manualWc: d('manualWc', 0.45),
      applyMoistureCorrection: b('applyMoistureCorrection', true),
    );
  }
}

abstract final class Is456Defaults {
  static const double maxCementContent = 450;
}
