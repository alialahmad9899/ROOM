import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'theme/app_theme.dart';

/// §356 (4) BGB: the express request for an immediate start and the
/// confirmation that the right of withdrawal ends on full performance.
/// Unticked by default; the pay / start button stays disabled until ticked
/// (owner decision 2026-12-11).
class EarlyStartCheck extends StatelessWidget {
  const EarlyStartCheck({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Material(
      type: MaterialType.transparency,
      child: CheckboxListTile(
      key: const Key('early-start-check'),
      value: value,
      onChanged: (v) => onChanged(v ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(t.earlyStartCheck,
          style: const TextStyle(fontSize: AppText.s, color: AppColors.ink, height: 1.4)),
      ),
    );
  }
}
