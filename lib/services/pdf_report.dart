import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/format.dart';
import '../data/app_settings.dart';
import '../data/design_record.dart';
import '../data/project.dart';
import '../domain/models/enums.dart';
import '../domain/models/is_tables.dart';

class MixReportPdf {
  MixReportPdf._();

  static const _ink = PdfColor.fromInt(0x151A18);
  static const _oxide = PdfColor.fromInt(0x0E5A4F);
  static const _oxideDeep = PdfColor.fromInt(0x073B33);
  static const _lime = PdfColor.fromInt(0xD9F27A);
  static const _mint = PdfColor.fromInt(0x8BD6C4);
  static const _paper = PdfColor.fromInt(0xFCFAF4);
  static const _soft = PdfColor.fromInt(0xF2EEE4);
  static const _line = PdfColor.fromInt(0xDCD6C9);
  static const _muted = PdfColor.fromInt(0x555E58);
  static const _success = PdfColor.fromInt(0x2F7D5A);
  static const _warning = PdfColor.fromInt(0xB8741A);
  static const _danger = PdfColor.fromInt(0xB3261E);
  static const _water = PdfColor.fromInt(0x3C7FA6);

  static Future<Uint8List> build({
    required DesignRecord design,
    required Project? project,
    required AppSettings settings,
  }) async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Barlow-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Barlow-Bold.ttf'),
    );
    final mono = pw.Font.ttf(
      await rootBundle.load('assets/fonts/IBMPlexMono-Regular.ttf'),
    );
    final monoBold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/IBMPlexMono-SemiBold.ttf'),
    );

    final theme = pw.ThemeData.withFont(
      base: regular,
      bold: bold,
      italic: regular,
      boldItalic: bold,
    );
    final result = design.result;
    final input = design.input;
    final preparedBy = settings.preparedBy.isEmpty
        ? '—'
        : settings.preparedBy;
    final organisation = settings.organisationName.isEmpty
        ? 'ConcreteLab'
        : settings.organisationName;
    final document = pw.Document(
      title: 'Concrete mix design — ${design.title}',
      author: organisation,
      subject: 'IS 10262:2019 mix proportioning report',
      creator: 'ConcreteLab',
      theme: theme,
    );

    pw.TextStyle monoStyle({
      double size = 9,
      PdfColor color = _ink,
      pw.FontWeight weight = pw.FontWeight.normal,
    }) => pw.TextStyle(
      font: weight == pw.FontWeight.bold ? monoBold : mono,
      fontFallback: [regular],
      fontSize: size,
      color: color,
    );

    pw.TextStyle bodyStyle({
      double size = 9,
      PdfColor color = _ink,
      pw.FontWeight weight = pw.FontWeight.normal,
    }) => pw.TextStyle(
      font: weight == pw.FontWeight.bold ? bold : regular,
      fontSize: size,
      color: color,
      lineSpacing: 2,
    );

    pw.Widget sectionTitle(String number, String title, {String? note}) {
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 8, top: 16),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Container(
                  width: 22,
                  height: 22,
                  alignment: pw.Alignment.center,
                  decoration: pw.BoxDecoration(
                    color: _oxide,
                    borderRadius: pw.BorderRadius.circular(5),
                  ),
                  child: pw.Text(
                    number,
                    style: monoStyle(
                      size: 9,
                      color: PdfColors.white,
                      weight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Text(
                  title.toUpperCase(),
                  style: bodyStyle(
                    size: 11,
                    weight: pw.FontWeight.bold,
                    color: _oxide,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Container(height: 1.2, color: _line),
            if (note != null) ...[
              pw.SizedBox(height: 4),
              pw.Text(note, style: bodyStyle(size: 8, color: _muted)),
            ],
          ],
        ),
      );
    }

    pw.Widget kv(String label, String value) {
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 4),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 4,
              child: pw.Text(label, style: bodyStyle(size: 8.5, color: _muted)),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              flex: 5,
              child: pw.Text(
                value,
                textAlign: pw.TextAlign.right,
                style: bodyStyle(size: 8.5, weight: pw.FontWeight.bold),
              ),
            ),
          ],
        ),
      );
    }

    pw.Widget table({
      required List<String> headers,
      required List<List<String>> rows,
      List<int>? flex,
      bool monoFirstColumn = false,
    }) {
      final widths = <int, pw.TableColumnWidth>{};
      for (var i = 0; i < headers.length; i++) {
        widths[i] = pw.FlexColumnWidth((flex?[i] ?? (i == 0 ? 2 : 1)).toDouble());
      }
      return pw.Table(
        columnWidths: widths,
        border: pw.TableBorder.all(color: _line, width: 0.5),
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: _soft),
            children: [
              for (final header in headers)
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                  child: pw.Text(
                    header,
                    style: bodyStyle(
                      size: 7.5,
                      weight: pw.FontWeight.bold,
                      color: _muted,
                    ),
                  ),
                ),
            ],
          ),
          for (final row in rows)
            pw.TableRow(
              children: [
                for (var i = 0; i < row.length; i++)
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 5,
                    ),
                    child: pw.Text(
                      row[i],
                      style: monoFirstColumn && i == 0
                          ? monoStyle(size: 7.5)
                          : bodyStyle(size: 8),
                    ),
                  ),
              ],
            ),
        ],
      );
    }

    pw.Widget statusChip(CheckStatus status) {
      final (label, color) = switch (status) {
        CheckStatus.pass => ('PASS', _success),
        CheckStatus.warn => ('REVIEW', _warning),
        CheckStatus.fail => ('FAIL', _danger),
        CheckStatus.info => ('NOTE', _water),
      };
      return pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: pw.BoxDecoration(
          color: color,
          borderRadius: pw.BorderRadius.circular(3),
        ),
        child: pw.Text(
          label,
          style: bodyStyle(
            size: 6.5,
            weight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
        ),
      );
    }

    pw.Widget bullet(String text) => pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          width: 4,
          height: 4,
          margin: const pw.EdgeInsets.only(top: 4, right: 5),
          decoration: const pw.BoxDecoration(
            color: _oxide,
            shape: pw.BoxShape.circle,
          ),
        ),
        pw.Expanded(child: pw.Text(text, style: bodyStyle(size: 8.5, color: _muted))),
      ],
    );

    // -----------------------------------------------------------------------
    // Cover
    // -----------------------------------------------------------------------
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        theme: theme,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Container(
                height: 292,
                padding: const pw.EdgeInsets.fromLTRB(42, 40, 42, 32),
                decoration: const pw.BoxDecoration(
                  gradient: pw.LinearGradient(
                    colors: [_oxideDeep, _ink],
                    begin: pw.Alignment.topLeft,
                    end: pw.Alignment.bottomRight,
                  ),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      children: [
                        pw.Container(
                          width: 34,
                          height: 34,
                          decoration: pw.BoxDecoration(
                            color: _lime,
                            borderRadius: pw.BorderRadius.circular(9),
                          ),
                          alignment: pw.Alignment.center,
                          child: pw.Text(
                            'CL',
                            style: bodyStyle(
                              size: 12,
                              weight: pw.FontWeight.bold,
                              color: _ink,
                            ),
                          ),
                        ),
                        pw.SizedBox(width: 10),
                        pw.Text(
                          'ConcreteLab',
                          style: bodyStyle(
                            size: 20,
                            weight: pw.FontWeight.bold,
                            color: PdfColors.white,
                          ),
                        ),
                        pw.Spacer(),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(
                              color: PdfColors.white,
                              width: 0.5,
                            ),
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Text(
                            'OFFLINE MIX DESIGN',
                            style: bodyStyle(
                              size: 6.5,
                              weight: pw.FontWeight.bold,
                              color: PdfColors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    pw.Spacer(),
                    pw.Text(
                      'CONCRETE MIX\nDESIGN REPORT',
                      style: bodyStyle(
                        size: 30,
                        weight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 10),
                    pw.Text(
                      'IS 10262:2019 · IS 456:2000',
                      style: monoStyle(size: 9, color: _mint),
                    ),
                  ],
                ),
              ),
              pw.Expanded(
                child: pw.Container(
                  color: _paper,
                  padding: const pw.EdgeInsets.fromLTRB(42, 34, 42, 28),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        design.gradeLabel,
                        style: monoStyle(
                          size: 42,
                          weight: pw.FontWeight.bold,
                          color: _oxide,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        design.title,
                        style: bodyStyle(
                          size: 17,
                          weight: pw.FontWeight.bold,
                        ),
                      ),
                      if (project != null) ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                          [
                            project.name,
                            if (project.location.isNotEmpty) project.location,
                          ].join(' · '),
                          style: bodyStyle(size: 9.5, color: _muted),
                        ),
                      ],
                      pw.SizedBox(height: 22),
                      pw.Row(
                        children: [
                          _coverMetric(
                            'FREE W/C',
                            n(result.designWc, decimals: 3),
                            monoStyle,
                            bodyStyle,
                          ),
                          _coverMetric(
                            'CEMENT',
                            '${n(result.cementContent, decimals: 0)} kg/m³',
                            monoStyle,
                            bodyStyle,
                          ),
                          _coverMetric(
                            'MIX RATIO',
                            result.mixRatioString,
                            monoStyle,
                            bodyStyle,
                          ),
                          _coverMetric(
                            'TOTAL MASS',
                            '${n(result.totalMass, decimals: 0)} kg/m³',
                            monoStyle,
                            bodyStyle,
                          ),
                        ],
                      ),
                      pw.Spacer(),
                      pw.Container(height: 1, color: _line),
                      pw.SizedBox(height: 12),
                      pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Expanded(
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  'PREPARED BY',
                                  style: bodyStyle(
                                    size: 6.5,
                                    weight: pw.FontWeight.bold,
                                    color: _muted,
                                  ),
                                ),
                                pw.SizedBox(height: 2),
                                pw.Text(
                                  preparedBy,
                                  style: bodyStyle(
                                    size: 9,
                                    weight: pw.FontWeight.bold,
                                  ),
                                ),
                                pw.Text(
                                  organisation,
                                  style: bodyStyle(size: 8, color: _muted),
                                ),
                              ],
                            ),
                          ),
                          pw.Expanded(
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  'ISSUED',
                                  style: bodyStyle(
                                    size: 6.5,
                                    weight: pw.FontWeight.bold,
                                    color: _muted,
                                  ),
                                ),
                                pw.SizedBox(height: 2),
                                pw.Text(
                                  fmtDate(design.createdAt),
                                  style: bodyStyle(
                                    size: 9,
                                    weight: pw.FontWeight.bold,
                                  ),
                                ),
                                pw.Text(
                                  'Revision ${design.id ?? '—'}',
                                  style: bodyStyle(size: 8, color: _muted),
                                ),
                              ],
                            ),
                          ),
                          pw.Expanded(
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  'STATUS',
                                  style: bodyStyle(
                                    size: 6.5,
                                    weight: pw.FontWeight.bold,
                                    color: _muted,
                                  ),
                                ),
                                pw.SizedBox(height: 4),
                                statusChip(
                                  result.meetsDurability
                                      ? CheckStatus.pass
                                      : CheckStatus.fail,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 16),
                      pw.Text(
                        'Design aid only. Confirm every proportion with trial mixes and the current BIS-controlled standards before construction.',
                        style: bodyStyle(
                          size: 7,
                          color: _muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    // -----------------------------------------------------------------------
    // Report body
    // -----------------------------------------------------------------------
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 34),
        theme: theme,
        header: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 12),
          padding: const pw.EdgeInsets.only(bottom: 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.6)),
          ),
          child: pw.Row(
            children: [
              pw.Text(
                'ConcreteLab',
                style: bodyStyle(
                  size: 8,
                  weight: pw.FontWeight.bold,
                  color: _oxide,
                ),
              ),
              pw.SizedBox(width: 6),
              pw.Text(
                '·  ${design.gradeLabel} mix design  ·  ${design.title}',
                style: bodyStyle(size: 7, color: _muted),
              ),
              pw.Spacer(),
              pw.Text(
                project?.name ?? '',
                style: bodyStyle(size: 7, color: _muted),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: _line, width: 0.6)),
          ),
          child: pw.Row(
            children: [
              pw.Text(
                'ConcreteLab · offline concrete mix design',
                style: bodyStyle(size: 6.5, color: _muted),
              ),
              pw.Spacer(),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: monoStyle(size: 6.5, color: _muted),
              ),
            ],
          ),
        ),
        build: (context) => [
          sectionTitle('1', 'Project & design basis'),
          table(
            headers: const ['Field', 'Value', 'Field', 'Value'],
            flex: const [2, 3, 2, 3],
            rows: [
              [
                'Project',
                project?.name ?? '—',
                'Grade',
                '${input.grade.label} (fck ${n(input.grade.fck, decimals: 0)} N/mm²)',
              ],
              [
                'Client',
                project?.client.isNotEmpty == true ? project!.client : '—',
                'Exposure',
                '${input.exposure.label} · ${input.memberType.label}',
              ],
              [
                'Location',
                project?.location.isNotEmpty == true ? project!.location : '—',
                'Site control',
                input.siteControl.label,
              ],
              [
                'Prepared by',
                preparedBy,
                'Slump / placement',
                '${input.slumpMm} mm · ${input.placement.label}',
              ],
              [
                'Organisation',
                organisation,
                'Trial batch',
                '${n(input.batchVolume, decimals: 3)} m³',
              ],
              [
                'Design date',
                fmtDate(design.createdAt),
                'w/c basis',
                result.wcBasis,
              ],
            ],
          ),
          sectionTitle('2', 'Material inputs'),
          table(
            headers: const ['Material', 'Property', 'Value'],
            flex: const [3, 4, 3],
            rows: [
              [
                'Cement',
                'Type / specific gravity',
                '${input.cementType.label} · ${n(input.cementSg, decimals: 2)}',
              ],
              [
                'Cement',
                'Measured 28-day strength',
                input.cementStrengthMpa == null
                    ? 'Not provided (type default)'
                    : '${n(input.cementStrengthMpa!, decimals: 1)} N/mm²',
              ],
              [
                'Cement',
                'Maximum cement content',
                '${n(input.maxCementContent, decimals: 0)} kg/m³',
              ],
              [
                'Fine aggregate',
                'Type / zone / specific gravity',
                '${input.faType.label} · ${input.faZone.label} · ${n(input.faSg, decimals: 2)}',
              ],
              [
                'Fine aggregate',
                'Moisture / absorption',
                '${n(input.faMoisturePercent, decimals: 2)}% / ${n(input.faAbsorptionPercent, decimals: 2)}%',
              ],
              [
                'Coarse aggregate',
                'Size / shape / specific gravity',
                '${input.caNominalSize} mm · ${input.caShape.label} · ${n(input.caSg, decimals: 2)}',
              ],
              [
                'Coarse aggregate',
                'Moisture / absorption',
                '${n(input.caMoisturePercent, decimals: 2)}% / ${n(input.caAbsorptionPercent, decimals: 2)}%',
              ],
              [
                'Admixture',
                'Type / dosage',
                input.hasAdmixture
                    ? '${input.admixtureType.label} · ${n(input.admixtureDosagePercent, decimals: 2)}%'
                    : 'None',
              ],
              [
                'Admixture',
                'Water reduction / specific gravity',
                input.hasAdmixture
                    ? '${n(input.admixtureWaterReductionPercent, decimals: 1)}% · ${n(input.admixtureSg, decimals: 2)}'
                    : '—',
              ],
            ],
          ),
          sectionTitle('3', 'Proportions'),
          table(
            headers: const [
              'Component',
              'Per m³ (kg)',
              'Per batch (kg)',
              'Per 50 kg cement (kg)',
            ],
            flex: const [4, 2, 3, 3],
            rows: [
              [
                'Cement',
                n(result.cementContent, decimals: 1),
                n(result.batchCement(input.batchVolume), decimals: 2),
                '50.00',
              ],
              [
                'Free water',
                n(result.waterContent, decimals: 1),
                n(result.batchWater(input.batchVolume), decimals: 2),
                n(result.perBagFactor * result.waterContent, decimals: 2),
              ],
              [
                'Fine aggregate (SSD)',
                n(result.faMass, decimals: 1),
                n(result.batchFine(input.batchVolume), decimals: 2),
                n(result.perBagFactor * result.faMass, decimals: 2),
              ],
              [
                'Coarse aggregate (SSD)',
                n(result.caMass, decimals: 1),
                n(result.batchCoarse(input.batchVolume), decimals: 2),
                n(result.perBagFactor * result.caMass, decimals: 2),
              ],
              if (result.admixtureContent > 0)
                [
                  'Admixture',
                  n(result.admixtureContent, decimals: 2),
                  n(result.batchAdmixture(input.batchVolume), decimals: 3),
                  n(result.perBagFactor * result.admixtureContent, decimals: 2),
                ],
              [
                'Total mass',
                n(result.totalMass, decimals: 0),
                n(result.totalMass * input.batchVolume, decimals: 2),
                n(result.perBagFactor * result.totalMass, decimals: 2),
              ],
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: _soft,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'MIX RATIO (CEMENT : FINE : COARSE)',
                        style: bodyStyle(
                          size: 6.5,
                          weight: pw.FontWeight.bold,
                          color: _muted,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        result.mixRatioString,
                        style: monoStyle(size: 16, weight: pw.FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: _soft,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'TARGET MEAN STRENGTH',
                        style: bodyStyle(
                          size: 6.5,
                          weight: pw.FontWeight.bold,
                          color: _muted,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        '${n(result.targetStrength, decimals: 2)} N/mm²',
                        style: monoStyle(size: 16, weight: pw.FontWeight.bold),
                      ),
                      pw.Text(
                        '${result.targetBasis} · S = ${n(result.sigmaUsed, decimals: 2)} N/mm²',
                        style: bodyStyle(size: 7, color: _muted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          sectionTitle(
            '4',
            'Step-by-step calculation',
            note:
                'All quantities are based on saturated-surface-dry (SSD) aggregate unless moisture correction is shown.',
          ),
          for (final step in result.steps) ...[
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 7),
              padding: const pw.EdgeInsets.fromLTRB(8, 6, 8, 7),
              decoration: pw.BoxDecoration(
                border: pw.Border(
                  left: pw.BorderSide(color: _oxide, width: 2.5),
                ),
                color: _paper,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        '${step.number}. ',
                        style: monoStyle(
                          size: 9,
                          weight: pw.FontWeight.bold,
                          color: _oxide,
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Text(
                          step.title,
                          style: bodyStyle(
                            size: 9,
                            weight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                      pw.SizedBox(width: 8),
                      pw.Text(
                        step.reference,
                        style: bodyStyle(size: 6.5, color: _muted),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    step.narrative,
                    style: bodyStyle(size: 8, color: _muted),
                  ),
                  if (step.formula != null) ...[
                    pw.SizedBox(height: 3),
                    pw.Text(
                      step.formula!,
                      style: monoStyle(size: 7.5, color: _ink),
                    ),
                  ],
                  if (step.substitution != null) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      step.substitution!,
                      style: monoStyle(size: 7.5, color: _muted),
                    ),
                  ],
                  pw.SizedBox(height: 4),
                  pw.Row(
                    children: [
                      pw.Text(
                        '${step.resultLabel}: ',
                        style: bodyStyle(size: 8, color: _muted),
                      ),
                      pw.Text(
                        step.resultValue,
                        style: monoStyle(
                          size: 8.5,
                          weight: pw.FontWeight.bold,
                          color: _oxide,
                        ),
                      ),
                      if (step.resultUnit != null)
                        pw.Text(
                          ' ${step.resultUnit}',
                          style: bodyStyle(size: 7, color: _muted),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          sectionTitle('5', 'IS 456 durability checks'),
          table(
            headers: const [
              'Check',
              'Requirement',
              'Provided',
              'Result',
            ],
            flex: const [4, 3, 3, 2],
            rows: [
              for (final check in result.checks)
                [
                  check.title,
                  check.requirement,
                  check.provided,
                  switch (check.status) {
                    CheckStatus.pass => 'PASS',
                    CheckStatus.warn => 'REVIEW',
                    CheckStatus.fail => 'FAIL',
                    CheckStatus.info => 'NOTE',
                  },
                ],
            ],
          ),
          if (result.moisture.applied) ...[
            sectionTitle('6', 'Moisture correction'),
            table(
              headers: const [
                'Aggregate',
                'SSD mass (kg)',
                'Moisture (%)',
                'Absorption (%)',
                'Wet mass (kg)',
                'Free water (kg)',
              ],
              flex: const [2, 2, 2, 2, 2, 2],
              rows: [
                [
                  'Fine',
                  n(result.moisture.fine.ssdMass, decimals: 1),
                  n(result.moisture.fine.moisturePercent, decimals: 2),
                  n(result.moisture.fine.absorptionPercent, decimals: 2),
                  n(result.moisture.fine.wetMass, decimals: 1),
                  n(result.moisture.fine.freeWater, decimals: 2),
                ],
                [
                  'Coarse',
                  n(result.moisture.coarse.ssdMass, decimals: 1),
                  n(result.moisture.coarse.moisturePercent, decimals: 2),
                  n(result.moisture.coarse.absorptionPercent, decimals: 2),
                  n(result.moisture.coarse.wetMass, decimals: 1),
                  n(result.moisture.coarse.freeWater, decimals: 2),
                ],
              ],
            ),
            pw.SizedBox(height: 6),
            pw.Row(
              children: [
                pw.Expanded(
                  child: kv(
                    'Design free water',
                    '${n(result.moisture.designWater, decimals: 2)} kg/m³',
                  ),
                ),
                pw.SizedBox(width: 12),
                pw.Expanded(
                  child: kv(
                    'Water to add at the mixer',
                    '${n(result.moisture.addedWater, decimals: 2)} kg/m³',
                  ),
                ),
              ],
            ),
            pw.Text(
              'Positive free water means the aggregate is wetter than SSD and replaces part of the added water. Negative values mean the aggregate absorbs water and extra water is required.',
              style: bodyStyle(size: 7, color: _muted),
            ),
          ],
          if (result.warnings.isNotEmpty || result.assumptions.isNotEmpty) ...[
            sectionTitle('7', 'Notes & assumptions'),
            if (result.warnings.isNotEmpty) ...[
              pw.Text(
                'Warnings',
                style: bodyStyle(
                  size: 8.5,
                  weight: pw.FontWeight.bold,
                  color: _warning,
                ),
              ),
              pw.SizedBox(height: 3),
              for (final warning in result.warnings) bullet(warning),
              pw.SizedBox(height: 8),
            ],
            pw.Text(
              'Assumptions',
              style: bodyStyle(size: 8.5, weight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 3),
            for (final assumption in result.assumptions) bullet(assumption),
          ],
          sectionTitle('8', 'Reference values used'),
          table(
            headers: const ['Item', 'Value / basis'],
            flex: const [3, 7],
            rows: [
              [
                'Target strength',
                '${n(result.targetStrength, decimals: 2)} N/mm² · ${result.targetBasis}',
              ],
              [
                'Fig. 1 curve',
                Is10262.fig1CurveLabel(result.fig1Curve),
              ],
              [
                'Fig. 1 w/c estimate',
                n(result.fig1Wc, decimals: 4),
              ],
              [
                'IS 456 maximum w/c',
                n(result.durabilityMaxWc, decimals: 2),
              ],
              [
                'Design free w/c',
                '${n(result.designWc, decimals: 4)} · ${result.wcBasis}',
              ],
              [
                'Base water (Table 4)',
                '${n(result.baseWater, decimals: 0)} kg/m³ at 50 mm slump, angular',
              ],
              [
                'Air content (Table 3)',
                '${n(result.airPercent, decimals: 1)}%',
              ],
              [
                'Coarse fraction (Table 5)',
                '${n(result.caFractionBase, decimals: 3)} at w/c 0.50 · adjusted ${n(result.caFraction, decimals: 3)}',
              ],
              [
                'Minimum cement (IS 456)',
                '${n(result.minimumCement, decimals: 0)} kg/m³${result.minimumCementApplied ? ' · applied' : ''}',
              ],
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: _soft,
              borderRadius: pw.BorderRadius.circular(5),
              border: pw.Border.all(color: _line, width: 0.5),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'IMPORTANT',
                  style: bodyStyle(
                    size: 7.5,
                    weight: pw.FontWeight.bold,
                    color: _oxide,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'This report is a design aid prepared from IS 10262:2019 and IS 456:2000. It does not replace engineering judgement, site trials or the current BIS-controlled standards. Trial mixes 1–4 should be cast and tested, and the free w/c ratio adjusted by about ±10% as required, before adopting the proportion on site. Confirm all material properties independently.',
                  style: bodyStyle(size: 7.5, color: _muted),
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  children: [
                    pw.Text(
                      'Generated by ConcreteLab  ·  ${fmtDate(DateTime.now())}',
                      style: monoStyle(size: 6.5, color: _muted),
                    ),
                    pw.Spacer(),
                    pw.Text(
                      '${design.gradeLabel} · ${n(result.designWc, decimals: 3)} w/c',
                      style: monoStyle(size: 6.5, color: _muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return document.save();
  }

  static pw.Widget _coverMetric(
    String label,
    String value,
    pw.TextStyle Function({
      double size,
      PdfColor color,
      pw.FontWeight weight,
    })
    monoStyle,
    pw.TextStyle Function({
      double size,
      PdfColor color,
      pw.FontWeight weight,
    })
    bodyStyle,
  ) {
    return pw.Expanded(
      child: pw.Container(
        margin: const pw.EdgeInsets.only(right: 6),
        padding: const pw.EdgeInsets.all(7),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: pw.BorderRadius.circular(4),
          border: pw.Border.all(color: _line, width: 0.5),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: bodyStyle(
                size: 6,
                weight: pw.FontWeight.bold,
                color: _muted,
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              value,
              style: monoStyle(
                size: 10,
                weight: pw.FontWeight.bold,
                color: _oxide,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
