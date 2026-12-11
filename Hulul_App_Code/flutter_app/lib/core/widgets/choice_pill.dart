import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Selectable pill with fixed, readable colours (navy + white when selected,
/// white + navy otherwise). Used instead of ChoiceChip, whose label colour
/// came out unreadable with our theme on web.
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.expand = false,
  });

  /// True when the pill sits inside Expanded (fixed width): the label may
  /// then wrap to 2 lines instead of running out of the pill on small
  /// phones (full check 2026-11-26, login at 320-393 px). Must stay false
  /// in horizontal lists (unbounded width).
  final bool expand;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.navy;
    return Material(
      color: selected ? AppColors.navy : Colors.white,
      shape: StadiumBorder(
          side: BorderSide(color: selected ? AppColors.navy : AppColors.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: selected ? AppColors.gold : AppColors.navy),
              const SizedBox(width: 6),
            ],
            if (expand)
              Flexible(child: _text(fg, center: true))
            else
              _text(fg),
            if (selected && icon == null) ...[
              const SizedBox(width: 6),
              const Icon(Icons.check, size: 16, color: AppColors.gold),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _text(Color fg, {bool center = false}) => Text(label,
      textAlign: center ? TextAlign.center : null,
      style: TextStyle(fontFamily: appFont, fontWeight: FontWeight.w600, fontSize: AppText.m, color: fg));
}
