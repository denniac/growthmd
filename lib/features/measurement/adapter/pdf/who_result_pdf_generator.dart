import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:growthmd/features/measurement/application/result_report.dart';
import 'package:growthmd/features/measurement/application/result_share_service.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Loaded font pair used by [WhoResultPdfGenerator].
final class WhoPdfFonts {
  const WhoPdfFonts({required this.sans, required this.mono});

  final pw.Font sans;
  final pw.Font mono;
}

/// Generates a 1-page A4 read-only clinical PDF report aligned with `DESIGN.md`.
class WhoResultPdfGenerator implements ResultPdfGenerator {
  WhoResultPdfGenerator({Future<WhoPdfFonts> Function()? fontLoader})
    : _fontLoader = fontLoader ?? _loadAssetFonts;

  final Future<WhoPdfFonts> Function() _fontLoader;
  WhoPdfFonts? _cachedFonts;

  static const PdfColor _primaryTeal = PdfColor.fromInt(0xFF196B7C);
  static const PdfColor _patientCardFill = PdfColor.fromInt(0xFF2F7A89);
  static const PdfColor _headerSubtleText = PdfColor.fromInt(0xFFD4E5E9);
  static const PdfColor _ink = PdfColor.fromInt(0xFF101820);
  static const PdfColor _muted = PdfColor.fromInt(0xFF64748B);
  static const PdfColor _subtle = PdfColor.fromInt(0xFF94A3B8);
  static const PdfColor _border = PdfColor.fromInt(0xFFE1E7EC);
  static const PdfColor _surfaceSubtle = PdfColor.fromInt(0xFFF8FAFC);
  static const PdfColor _pillFill = PdfColor.fromInt(0xFFFAFBFC);

  @override
  Future<Uint8List> generate(ResultReport report) async {
    final fonts = _cachedFonts ??= await _fontLoader();
    final document = pw.Document(
      title: 'GrowthMD — ${report.patientName}',
      author: 'GrowthMD',
      subject: 'Reporte de crecimiento OMS (${report.whoCoverageLabel})',
      creator: 'GrowthMD',
    );

    final theme = pw.ThemeData.withFont(
      base: fonts.sans,
      bold: fonts.sans,
      italic: fonts.sans,
      boldItalic: fonts.sans,
    );

    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        theme: theme,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _buildHeader(report, fonts),
            pw.SizedBox(height: 10),
            _buildMeasurementsCard(report, fonts),
            pw.SizedBox(height: 10),
            _buildIndicatorsTable(report, fonts),
            pw.SizedBox(height: 10),
            _buildZScoreReference(report),
            pw.Spacer(),
            _buildFooter(report, fonts),
          ],
        ),
      ),
    );

    return document.save();
  }

  pw.Widget _buildHeader(ResultReport report, WhoPdfFonts fonts) {
    final demographicParts = <String>[
      if (report.nuip case final nuip?) 'NUIP $nuip',
      report.sexLabel,
      'Nac: ${report.birthDateLabel}',
      'Edad: ${report.ageLabel} (${report.ageDays} días)',
    ];

    return pw.Container(
      decoration: const pw.BoxDecoration(
        color: _primaryTeal,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(10)),
      ),
      padding: const pw.EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'REPORTE DE CRECIMIENTO · PERCENTILES OMS (0–5 AÑOS)',
                    style: pw.TextStyle(
                      font: fonts.sans,
                      fontSize: 7.5,
                      fontWeight: pw.FontWeight.bold,
                      letterSpacing: 0.8,
                      color: _headerSubtleText,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'GrowthMD',
                    style: pw.TextStyle(
                      font: fonts.sans,
                      fontSize: 17,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: const pw.BoxDecoration(
                      color: _patientCardFill,
                      borderRadius: pw.BorderRadius.all(pw.Radius.circular(5)),
                    ),
                    child: pw.Text(
                      'SOLO LECTURA',
                      style: pw.TextStyle(
                        font: fonts.sans,
                        fontSize: 7,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 0.5,
                        color: PdfColors.white,
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Fecha: ${report.measurementDateLabel}',
                    style: pw.TextStyle(
                      font: fonts.mono,
                      fontSize: 8,
                      color: _headerSubtleText,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Container(
            decoration: const pw.BoxDecoration(
              color: _patientCardFill,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            padding: const pw.EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  report.patientName,
                  style: pw.TextStyle(
                    font: fonts.sans,
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  demographicParts.join(' · '),
                  style: pw.TextStyle(
                    font: fonts.sans,
                    fontSize: 8.5,
                    color: _headerSubtleText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildMeasurementsCard(ResultReport report, WhoPdfFonts fonts) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: _border, width: 0.8),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      padding: const pw.EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'MEDICIONES REGISTRADAS',
                style: pw.TextStyle(
                  font: fonts.sans,
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 0.6,
                  color: _muted,
                ),
              ),
              if (report.postureLabel case final posture?)
                pw.Text(
                  'Postura: $posture',
                  style: pw.TextStyle(
                    font: fonts.sans,
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: _primaryTeal,
                  ),
                ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Wrap(
            spacing: 6,
            runSpacing: 5,
            children: [
              for (final m in report.recordedMeasurements)
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: pw.BoxDecoration(
                    color: _pillFill,
                    border: pw.Border.all(color: _border, width: 0.6),
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(6),
                    ),
                  ),
                  child: pw.Row(
                    mainAxisSize: pw.MainAxisSize.min,
                    children: [
                      pw.Text(
                        '${m.label}: ',
                        style: pw.TextStyle(
                          font: fonts.sans,
                          fontSize: 8,
                          color: _muted,
                        ),
                      ),
                      pw.Text(
                        m.valueLabel,
                        style: pw.TextStyle(
                          font: fonts.mono,
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: _ink,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (report.postureAdjustmentNote case final note?) ...[
            pw.SizedBox(height: 5),
            pw.Text(
              note,
              style: pw.TextStyle(
                font: fonts.sans,
                fontSize: 7.5,
                color: _primaryTeal,
              ),
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildIndicatorsTable(ResultReport report, WhoPdfFonts fonts) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: _border, width: 0.8),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: const pw.BoxDecoration(
              color: _surfaceSubtle,
              borderRadius: pw.BorderRadius.only(
                topLeft: pw.Radius.circular(8),
                topRight: pw.Radius.circular(8),
              ),
            ),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 42,
                  child: _tableHeader('INDICADOR Y REFERENCIA OMS', fonts),
                ),
                pw.Expanded(
                  flex: 16,
                  child: _tableHeader(
                    'VALOR',
                    fonts,
                    align: pw.TextAlign.right,
                  ),
                ),
                pw.Expanded(
                  flex: 13,
                  child: _tableHeader(
                    'PERCENTIL',
                    fonts,
                    align: pw.TextAlign.right,
                  ),
                ),
                pw.Expanded(
                  flex: 13,
                  child: _tableHeader(
                    'Z-SCORE',
                    fonts,
                    align: pw.TextAlign.right,
                  ),
                ),
                pw.Expanded(
                  flex: 16,
                  child: _tableHeader(
                    'ESTADO',
                    fonts,
                    align: pw.TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < report.indicators.length; i++)
            _buildIndicatorRow(
              report.indicators[i],
              fonts,
              isLast: i == report.indicators.length - 1,
            ),
        ],
      ),
    );
  }

  pw.Widget _tableHeader(
    String text,
    WhoPdfFonts fonts, {
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        font: fonts.sans,
        fontSize: 7.5,
        fontWeight: pw.FontWeight.bold,
        letterSpacing: 0.4,
        color: _muted,
      ),
    );
  }

  pw.Widget _buildIndicatorRow(
    ResultReportIndicator item,
    WhoPdfFonts fonts, {
    required bool isLast,
  }) {
    final palette = _statusPalette(item.status);

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
      decoration: pw.BoxDecoration(
        border: isLast
            ? null
            : const pw.Border(
                bottom: pw.BorderSide(color: _border, width: 0.6),
              ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Expanded(
            flex: 42,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  item.indicatorLabel,
                  style: pw.TextStyle(
                    font: fonts.sans,
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                ),
                pw.SizedBox(height: 1),
                pw.Text(
                  item.referenceLabel,
                  style: pw.TextStyle(
                    font: fonts.sans,
                    fontSize: 6.8,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
          pw.Expanded(
            flex: 16,
            child: pw.Text(
              '${item.valueLabel} ${item.unitLabel}',
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                font: fonts.mono,
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
                color: _ink,
              ),
            ),
          ),
          pw.Expanded(
            flex: 13,
            child: pw.Text(
              item.percentileLabel,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                font: fonts.mono,
                fontSize: 8.5,
                color: _muted,
              ),
            ),
          ),
          pw.Expanded(
            flex: 13,
            child: pw.Text(
              item.zScoreLabel,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                font: fonts.mono,
                fontSize: 8.5,
                color: _muted,
              ),
            ),
          ),
          pw.Expanded(
            flex: 16,
            child: pw.Align(
              alignment: pw.Alignment.center,
              child: pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 3,
                ),
                decoration: pw.BoxDecoration(
                  color: palette.fill,
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(5),
                  ),
                ),
                child: pw.Text(
                  item.statusLabel,
                  style: pw.TextStyle(
                    font: fonts.sans,
                    fontSize: 7.2,
                    fontWeight: pw.FontWeight.bold,
                    letterSpacing: 0.4,
                    color: palette.ink,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildZScoreReference(ResultReport report) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: _border, width: 0.8),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      padding: const pw.EdgeInsets.all(10),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'REFERENCIA Z-SCORE OMS',
            style: pw.TextStyle(
              fontSize: 7.5,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 0.6,
              color: _muted,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.ClipRRect(
            horizontalRadius: 5,
            verticalRadius: 5,
            child: pw.Row(
              children: [
                for (final band in report.zScoreBands)
                  pw.Expanded(
                    child: pw.Container(
                      color: _statusPalette(band.status).fill,
                      padding: const pw.EdgeInsets.symmetric(
                        vertical: 5,
                        horizontal: 3,
                      ),
                      child: pw.Column(
                        children: [
                          pw.Text(
                            band.rangeLabel,
                            style: pw.TextStyle(
                              fontSize: 7.8,
                              fontWeight: pw.FontWeight.bold,
                              color: _statusPalette(band.status).ink,
                            ),
                          ),
                          pw.SizedBox(height: 1),
                          pw.Text(
                            band.label,
                            style: pw.TextStyle(
                              fontSize: 7.2,
                              color: _statusPalette(band.status).ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            'Clasificación clínica por indicador (OMS / Res. 2465): Talla/Edad '
            'normal > −1 DE; Perímetro cefálico normal dentro de ±2 DE.',
            style: const pw.TextStyle(fontSize: 7, color: _muted),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(ResultReport report, WhoPdfFonts fonts) {
    final professionalLine = switch ((
      report.professionalName,
      report.professionalSubtitle,
    )) {
      (final String name, final String subtitle) =>
        'Profesional: $name · $subtitle',
      (final String name, null) => 'Profesional: $name',
      _ => null,
    };

    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _border, width: 0.7)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (professionalLine != null) ...[
            pw.Text(
              professionalLine,
              style: pw.TextStyle(
                font: fonts.sans,
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: _ink,
              ),
            ),
            pw.SizedBox(height: 3),
          ],
          pw.Text(
            'Referencia: ${report.whoReferenceSummary}.',
            style: const pw.TextStyle(fontSize: 7.2, color: _subtle),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'Atribución OMS: datos derivados de los Patrones de Crecimiento '
            'Infantil de la OMS (Ginebra, 2006). GrowthMD es una herramienta '
            'independiente no afiliada ni certificada por la OMS.',
            style: const pw.TextStyle(fontSize: 6.8, color: _subtle),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'Documento informativo de solo lectura generado offline en el '
            'dispositivo del profesional. No requiere cuenta ni acceso de escritura.',
            style: const pw.TextStyle(fontSize: 6.8, color: _subtle),
          ),
        ],
      ),
    );
  }

  /// Exact `DESIGN.md` status badge fills (8% over white) and darkened inks.
  static ({PdfColor fill, PdfColor ink}) _statusPalette(GrowthStatus status) =>
      switch (status) {
        GrowthStatus.normal => (
          fill: const PdfColor.fromInt(0xFFEBF8F0),
          ink: const PdfColor.fromInt(0xFF056932),
        ),
        GrowthStatus.watch => (
          fill: const PdfColor.fromInt(0xFFFDF6E9),
          ink: const PdfColor.fromInt(0xFF9B5F00),
        ),
        GrowthStatus.alert => (
          fill: const PdfColor.fromInt(0xFFFDECEE),
          ink: const PdfColor.fromInt(0xFFAE1016),
        ),
      };

  static Future<WhoPdfFonts> _loadAssetFonts() async {
    final sansData = await rootBundle.load(
      'assets/fonts/DMSans-VariableFont_opsz,wght.ttf',
    );
    final monoData = await rootBundle.load(
      'assets/fonts/JetBrainsMono-VariableFont_wght.ttf',
    );

    return WhoPdfFonts(
      sans: pw.Font.ttf(sansData),
      mono: pw.Font.ttf(monoData),
    );
  }
}
