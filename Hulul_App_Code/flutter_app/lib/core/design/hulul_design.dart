import 'package:material_ui/material_ui.dart';

/// Independent visual language for the HULUL redesign.
///
/// The client and office share typography principles and interaction patterns,
/// while their surfaces and information density remain intentionally distinct.
abstract final class HululDesign {
  // Client — Personal Assistant.
  static const clientCanvas = Color(0xFFF5F1E9);
  static const clientSurface = Color(0xFFFFFDFA);
  static const clientRaised = Color(0xFFECEFE8);
  static const clientInk = Color(0xFF26332D);
  static const clientMuted = Color(0xFF707B73);
  static const clientLine = Color(0xFFDFDED5);
  static const clientPrimary = Color(0xFF2B604F);
  static const clientPrimaryDeep = Color(0xFF1D483A);
  static const clientAccent = Color(0xFFC46B50);
  static const clientWarning = Color(0xFF98613D);
  static const clientWarningBg = Color(0xFFF6E8D9);
  static const clientSuccess = Color(0xFF3D785C);
  static const clientSuccessBg = Color(0xFFE5EFE6);

  // Office — Digital Workspace.
  static const officeCanvas = Color(0xFFEDF1F5);
  static const officeSurface = Color(0xFFFFFFFF);
  static const officeRaised = Color(0xFFF4F7FA);
  static const officeInk = Color(0xFF1D2C3B);
  static const officeMuted = Color(0xFF657588);
  static const officeLine = Color(0xFFDCE3EA);
  static const officePrimary = Color(0xFF315C7A);
  static const officePrimaryDeep = Color(0xFF22445E);
  static const officeAccent = Color(0xFF168077);
  static const officeWarning = Color(0xFFAD7135);
  static const officeWarningBg = Color(0xFFF8EBD9);
  static const officeSuccess = Color(0xFF287453);
  static const officeSuccessBg = Color(0xFFE2F0E9);

  static const radiusSmall = 10.0;
  static const radiusMedium = 16.0;
  static const radiusLarge = 22.0;
}

/// A purposeful surface, not a generic card style.
class HululPanel extends StatelessWidget {
  const HululPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = HululDesign.clientSurface,
    this.borderColor = HululDesign.clientLine,
    this.radius = HululDesign.radiusMedium,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor),
    );
    return Material(
      color: color,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// A heading separates a work area from the content below it.
class HululSectionHeading extends StatelessWidget {
  const HululSectionHeading({
    super.key,
    required this.title,
    this.description,
    this.trailing,
    this.color = HululDesign.clientInk,
    this.mutedColor = HululDesign.clientMuted,
  });

  final String title;
  final String? description;
  final Widget? trailing;
  final Color color;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 2, end: 2, bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  if (description != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      description!,
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      );
}

/// Compact row for a service, task or navigation action.
class HululActionRow extends StatelessWidget {
  const HululActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
    this.accent = HululDesign.clientPrimary,
    this.iconBackground = HululDesign.clientRaised,
    this.titleColor = HululDesign.clientInk,
    this.detailColor = HululDesign.clientMuted,
    this.trailing,
    this.iconSize = 21,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;
  final Color accent;
  final Color iconBackground;
  final Color titleColor;
  final Color detailColor;
  final Widget? trailing;
  final double iconSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final arrow = Directionality.of(context) == TextDirection.rtl
        ? Icons.chevron_left
        : Icons.chevron_right;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: accent, size: iconSize),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: detailColor,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ?? Icon(arrow, color: detailColor, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Label for a real state such as waiting, complete or attention required.
class HululStatusTag extends StatelessWidget {
  const HululStatusTag({
    super.key,
    required this.label,
    this.foreground = HululDesign.clientPrimary,
    this.background = HululDesign.clientRaised,
  });

  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
        ),
      );
}

/// Small operational metric used by the office dashboard.
class HululDashboardMetric extends StatelessWidget {
  const HululDashboardMetric({
    super.key,
    required this.label,
    required this.value,
    this.note,
    this.accent = HululDesign.officePrimary,
  });

  final String label;
  final String value;
  final String? note;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 13, 12, 12),
        decoration: BoxDecoration(
          color: HululDesign.officeSurface,
          border: Border.all(color: HululDesign.officeLine),
          borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: HululDesign.officeMuted,
                fontSize: 11,
                height: 1.25,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                color: accent,
                fontSize: 25,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
            if (note != null) ...[
              const SizedBox(height: 5),
              Text(
                note!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: HululDesign.officeMuted,
                  fontSize: 10,
                ),
              ),
            ],
          ],
        ),
      );
}
