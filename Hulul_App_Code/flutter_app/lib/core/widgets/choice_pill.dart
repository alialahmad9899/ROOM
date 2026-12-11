import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Shared selectable pill for the Ice design system. Selected items use a
/// light blue surface and clear blue border, with dark readable text.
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
    final fg = selected ? AppColors.primaryStrong : AppColors.ink;
    return Material(
      color: selected ? AppColors.softBlue : AppColors.card,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.line,
          width: selected ? 1.4 : 1,
        ),
      ),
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
                Icon(
                  icon,
                  size: 18,
                  color: selected ? AppColors.primary : AppColors.muted,
                ),
                const SizedBox(width: 6),
              ],
              if (expand)
                Flexible(child: _text(fg, center: true))
              else
                _text(fg),
              if (selected && icon == null) ...[
                const SizedBox(width: 6),
                const Icon(Icons.check, size: 16, color: AppColors.primary),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _text(Color fg, {bool center = false}) => Text(label,
      textAlign: center ? TextAlign.center : null,
      style: TextStyle(fontFamily: appFont, fontWeight: FontWeight.w600, fontSize: AppText.m, color: fg));
}
