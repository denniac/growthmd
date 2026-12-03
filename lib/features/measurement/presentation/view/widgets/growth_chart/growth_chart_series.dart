import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_chart_data.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_theme.dart';

/// The conventions the chart is read by, in drawing order.
///
/// Each one says how a series is painted, how the legend shows it and how the
/// tooltip introduces it, so the three cannot drift apart: the mark beside a
/// tooltip row is the very line the chart draws for that series, and the dot of
/// the patient is the very dot.
enum GrowthChartConvention {
  p3('P3'),
  p15('P15'),
  p50('P50'),
  p85('P85'),
  p97('P97'),
  patient('Paciente');

  /// How the reader is told which series a number belongs to.
  final String label;

  const GrowthChartConvention(this.label);

  /// The colour of the series, shared by the bands that are drawn alike.
  Color get color => switch (this) {
    GrowthChartConvention.p3 ||
    GrowthChartConvention.p97 => GrowthChartTheme.p3p97,
    GrowthChartConvention.p15 ||
    GrowthChartConvention.p85 => GrowthChartTheme.p15p85,
    GrowthChartConvention.p50 => GrowthChartTheme.p50,
    GrowthChartConvention.patient => GrowthChartTheme.patient,
  };

  /// The dash of the bands, or null for a continuous line.
  ///
  /// The median is the line every other band is read against, so it is the one
  /// drawn continuously; the child's single measurement is not a line at all.
  List<int>? get dashArray => switch (this) {
    GrowthChartConvention.p50 || GrowthChartConvention.patient => null,
    _ => GrowthChartConvention.bandDash,
  };

  /// How thick the line is, or zero for the point that has no line.
  ///
  /// The child is a dot for a single round; once the history has more than one
  /// measurement the same convention joins them, because the trajectory is the
  /// reason the history is read.
  double get strokeWidth => switch (this) {
    GrowthChartConvention.p50 => 2.8,
    GrowthChartConvention.patient => 0,
    _ => 2,
  };

  /// The stroke this convention draws for [data].
  double strokeWidthFor(GrowthChartData data) =>
      this == GrowthChartConvention.patient && data.patientTrajectory.length > 1
      ? 2
      : strokeWidth;

  /// The child's own measurement is a single round marker.
  bool get isDot => this == GrowthChartConvention.patient;

  /// The spots of [data] this convention draws.
  List<GrowthPoint> spotsOf(GrowthChartData data) => switch (this) {
    GrowthChartConvention.p3 => data.p3,
    GrowthChartConvention.p15 => data.p15,
    GrowthChartConvention.p50 => data.p50,
    GrowthChartConvention.p85 => data.p85,
    GrowthChartConvention.p97 => data.p97,
    GrowthChartConvention.patient =>
      data.patientTrajectory.isNotEmpty
          ? data.patientTrajectory
          : [?data.patient],
  };

  /// The dash the bands are drawn with, in pixels, shared by the chart and by
  /// every mark that stands for a band.
  static const List<int> bandDash = [4, 3];
}

/// The mark that identifies a series, at the size a legend entry or a tooltip
/// row has room for.
class GrowthChartMark extends StatelessWidget {
  final GrowthChartConvention convention;
  final double width;
  final double height;

  /// Thinner than the drawn line by default: a mark has to read at 20 pixels
  /// wide, and a 2.8 pixel stroke fills that box.
  final double? strokeWidth;

  /// The radius of the patient's dot. It defaults to the height, so the dot
  /// fills the box it is given.
  final double? radius;

  const GrowthChartMark(
    this.convention, {
    super.key,
    this.width = 18,
    this.height = 10,
    this.strokeWidth,
    this.radius,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _MarkPainter(
          color: convention.color,
          dashArray: convention.dashArray,
          strokeWidth: strokeWidth ?? convention.strokeWidth,
          radius: radius ?? height / 2,
          isDot: convention.isDot,
        ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  final Color color;
  final List<int>? dashArray;
  final double strokeWidth;
  final double radius;
  final bool isDot;

  const _MarkPainter({
    required this.color,
    required this.dashArray,
    required this.strokeWidth,
    required this.radius,
    required this.isDot,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (isDot) {
      canvas.drawCircle(
        size.center(Offset.zero),
        math.min(radius, math.min(size.width, size.height) / 2),
        Paint()..color = color,
      );

      return;
    }

    final paint = Paint()
      ..color = color
      ..strokeWidth = math.min(strokeWidth, size.height)
      ..strokeCap = StrokeCap.butt;

    final y = size.height / 2;

    if (dashArray == null) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);

      return;
    }

    final dash = dashArray!.first.toDouble();
    final gap = dashArray!.last.toDouble();
    var x = 0.0;

    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dash, size.width), y),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.dashArray != dashArray ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.radius != radius ||
      oldDelegate.isDot != isDot;
}
