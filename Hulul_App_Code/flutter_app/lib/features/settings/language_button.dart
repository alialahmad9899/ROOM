import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'locale_controller.dart';

const languageNames = {'ar': 'العربية', 'de': 'Deutsch', 'en': 'English'};

/// Rounded pill in the top bar that opens a quick language picker.
class LanguageButton extends ConsumerWidget {
  /// Colour override for dark backgrounds (welcome screen, owner 2026-12-06).
  final Color? color;
  const LanguageButton({super.key, this.color});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = Localizations.localeOf(context).languageCode;
    final fg = color ?? IconTheme.of(context).color ?? Colors.white;
    final compact = MediaQuery.sizeOf(context).width < 400 ||
        MediaQuery.textScalerOf(context).scale(16) > 18;
    if (compact) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 2),
        child: IconButton(
          key: const Key('language-button'),
          tooltip: AppLocalizations.of(context).language,
          visualDensity: VisualDensity.compact,
          color: fg,
          onPressed: () => _pick(context, ref, code),
          icon: const Icon(Icons.translate, size: 22),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 12),
      child: OutlinedButton.icon(
        key: const Key('language-button'),
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          backgroundColor: Colors.transparent,
          side: BorderSide(color: fg.withValues(alpha: color != null ? 0.9 : 0.4), width: color != null ? 1.5 : 1),
          shape: const StadiumBorder(),
          visualDensity: VisualDensity.compact,
        ),
        onPressed: () => _pick(context, ref, code),
        icon: const Icon(Icons.translate, size: 18),
        label: Text(languageNames[code] ?? code),
      ),
    );
  }

  Future<void> _pick(BuildContext context, WidgetRef ref, String current) async {
    final t = AppLocalizations.of(context);
    final chosen = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true, // above the bottom bar
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t.language, style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final e in languageNames.entries)
              ListTile(
                title: Text(e.value),
                trailing: e.key == current
                    ? const Icon(Icons.check_circle, color: AppColors.gold)
                    : null,
                onTap: () => Navigator.pop(context, e.key),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (chosen != null) await ref.read(localeProvider.notifier).set(Locale(chosen));
  }
}
