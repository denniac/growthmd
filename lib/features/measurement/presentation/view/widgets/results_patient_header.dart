import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';
import 'package:growthmd/features/measurement/presentation/models/results_patient_header_presentation.dart';

/// The teal band the results screen opens with: who the percentiles belong to,
/// the age they were read at, and the WHO coverage they came from.
///
/// The header is a printer, like the result card: it receives a
/// [ResultsPatientHeaderPresentation] and holds no patient, no birth date and no
/// coverage range, so the words it shows cannot disagree with the calculation
/// behind them. It applies no [SafeArea] of its own - the page owns that, and
/// paints [backgroundColorOf] behind the top inset so the band reaches the edge
/// of the screen.
///
/// There is no status badge yet: a round has no single clinical state until the
/// presentation decides which indicator speaks for the child, and inventing one
/// here would print a claim the cards below do not support.
class ResultsPatientHeader extends StatelessWidget {
  const ResultsPatientHeader({super.key, required this.header});

  final ResultsPatientHeaderPresentation header;

  /// The band is this tall whatever the name or the age in it, so the cards
  /// below start at the same line on every round.
  static const double height = 138;

  /// The part above the patient card: the institution, the title of the screen
  /// and the coverage badge.
  static const double _titleAreaHeight = 73;

  /// The band's left and right margin. It is the one `CustomAppBar` insets its
  /// title by, so the institution, the title, the badge and the patient card all
  /// line up with the headers of MEDIR and HISTORIAL.
  static const double _horizontalMargin = 16;

  /// The teal the band keeps below the patient card before the cards begin.
  static const double _bottomSpacing = 15;

  /// The band's fill, read from the theme exactly as `CustomAppBar` reads its
  /// `AppBar` background (`colorScheme.primary`), so the two headers are the
  /// same colour and neither can drift from the seed.
  ///
  /// The page also paints this behind the top inset, so the band runs to the
  /// edge of the screen instead of starting under the status bar.
  static Color backgroundColorOf(BuildContext context) =>
      Theme.of(context).colorScheme.primary;

  /// The demographics line sits on the card fill rather than on white, so it is
  /// a tint of that fill instead of the muted grey the cards on white use.
  static const Color demographicsColor = Color(0xFFD4E5E9);

  static const String _institution = 'FUNDACIÓN SANTA FÉ - PEDIATRÍA';

  static const String _title = 'Percentiles OMS';

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      color: backgroundColorOf(context),
      padding: const EdgeInsets.fromLTRB(
        _horizontalMargin,
        0,
        _horizontalMargin,
        _bottomSpacing,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: _titleAreaHeight, child: _titleArea(context)),
          _PatientCard(header: header),
        ],
      ),
    );
  }

  /// The institution over the title of the screen, with the WHO coverage on the
  /// right.
  ///
  /// The three sit exactly where `CustomAppBar` puts them: the subtitle at `17`,
  /// the title and the badge at `34`, the badge flush to the right margin. The
  /// offsets are measured, not eyeballed, and the ambient [DefaultTextStyle] is
  /// the one an `AppBar` gives its title, because the shared styles inherit the
  /// line `height` from it - without it the same words would be two pixels
  /// taller here than on MEDIR and HISTORIAL.
  Widget _titleArea(BuildContext context) {
    final appBarTextStyle =
        Theme.of(context).appBarTheme.toolbarTextStyle ??
        Theme.of(context).textTheme.titleLarge!;

    return DefaultTextStyle(
      style: appBarTextStyle,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 17,
            child: Text(
              _institution,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CustomAppBar.subtitleStyle,
            ),
          ),

          Positioned(
            left: 0,
            top: 34,
            child: Text(
              _title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CustomAppBar.titleStyle,
            ),
          ),

          Positioned(
            right: 0,
            top: 34,
            child: _CoverageBadge(label: header.referenceLabel),
          ),
        ],
      ),
    );
  }
}

/// The patient card: the name, and under it the sex and the age the round was
/// read at.
class _PatientCard extends StatelessWidget {
  const _PatientCard({required this.header});

  final ResultsPatientHeaderPresentation header;

  static const double height = 50;

  static const double cornerRadius = 10;

  static const double _padding = 12;

  /// The gap between the two lines, which together put the name at 9px from the
  /// top of the card and the demographics line at 30px.
  static const double _gapBelowName = 5;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: CustomAppBar.badgeFillColor,
        borderRadius: BorderRadius.circular(cornerRadius),
      ),
      padding: const EdgeInsets.fromLTRB(_padding, 9, _padding, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            header.patientName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.0,
            ),
          ),

          const SizedBox(height: _gapBelowName),

          Text(
            '${header.sexLabel} · ${header.ageLabel}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ResultsPatientHeader.demographicsColor,
              fontSize: 10,
              fontWeight: FontWeight.w400,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// The WHO coverage the percentiles were read from, in the same chip
/// `CustomAppBar` badges the other screens with.
class _CoverageBadge extends StatelessWidget {
  const _CoverageBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: CustomAppBar.badgePadding,
      decoration: CustomAppBar.badgeDecoration,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: CustomAppBar.badgeTextStyle,
      ),
    );
  }
}
