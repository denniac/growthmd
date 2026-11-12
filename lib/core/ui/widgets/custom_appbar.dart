import 'package:material_ui/material_ui.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String subtitle;
  final String title;
  final String badgeText;
  final VoidCallback? onBadgePressed;

  const CustomAppBar({
    super.key,
    required this.subtitle,
    required this.title,
    required this.badgeText,
    this.onBadgePressed,
  });

  /// The subtitle over the title, shared with the results band
  /// (`ResultsPatientHeader`) so both headers state the institution identically.
  static final TextStyle subtitleStyle = TextStyle(
    color: Colors.white.withValues(alpha: 0.7),
    fontSize: 9.0,
    letterSpacing: 1.2,
    fontWeight: FontWeight.w400,
  );

  /// The screen title, shared with the results band.
  static const TextStyle titleStyle = TextStyle(
    color: Colors.white,
    fontSize: 20.0,
    fontWeight: FontWeight.w400,
  );

  /// The coverage chip's box: a translucent white wash, not an opaque tint, so
  /// it reads the same over any header background.
  static const EdgeInsets badgePadding = EdgeInsets.symmetric(
    horizontal: 10.0,
    vertical: 6.0,
  );

  /// The coverage chip's fill: a translucent white wash, not an opaque tint, so
  /// it reads the same over any header background. Shared with the results
  /// band's patient card, which wears the same fill.
  static final Color badgeFillColor = Colors.white.withValues(alpha: 0.14);

  static final BoxDecoration badgeDecoration = BoxDecoration(
    color: badgeFillColor,
    borderRadius: BorderRadius.circular(8.0),
  );

  static final TextStyle badgeTextStyle = TextStyle(
    color: Colors.white.withValues(alpha: 0.7),
    fontSize: 10.0,
    letterSpacing: 0.8,
  );

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return AppBar(
      backgroundColor: primaryColor,
      elevation: 0,
      toolbarHeight: 90.0,
      titleSpacing: 0,
      automaticallyImplyLeading:
          false, // Prevents default back button formatting issues
      title: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Left Content Panel
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    subtitle.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: subtitleStyle,
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                ],
              ),
            ),

            // Right Action Badge
            GestureDetector(
              onTap: onBadgePressed,
              child: Container(
                padding: badgePadding,
                decoration: badgeDecoration,
                child: Text(badgeText, style: badgeTextStyle),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Mandatory override for PreferredSizeWidget
  @override
  Size get preferredSize => const Size.fromHeight(76.0);
}
