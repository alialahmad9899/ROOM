import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/profile_share.dart';

/// "خلّي مكتب حلول يشوف ملفي" in أوراقي (owner 2026-12-06): one switch, a
/// clear yes before anything leaves the phone, and "مين فتح ملفي".
class ProfileShareCard extends ConsumerStatefulWidget {
  const ProfileShareCard({super.key});

  @override
  ConsumerState<ProfileShareCard> createState() => _ProfileShareCardState();
}

class _ProfileShareCardState extends ConsumerState<ProfileShareCard> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Opening the wallet brings the copy up to date (cheap when unchanged).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(profileShareProvider.notifier).refresh(AppLocalizations.of(context));
    });
  }

  Future<void> _toggle(bool on) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(on ? t.pshareOnTitle : t.pshareOffTitle),
        content: Text(on ? t.pshareOnText : t.pshareOffText, style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            key: const Key('pshare-confirm'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(on ? t.pshareOnYes : t.pshareOffYes),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final c = ref.read(profileShareProvider.notifier);
      on ? await c.enable(t) : await c.disable();
      messenger.showSnackBar(SnackBar(content: Text(on ? t.pshareOnDone : t.pshareOffDone)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.pshareFailed)));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final on = ref.watch(profileShareProvider);
    return Container(
      key: const Key('pshare-card'),
      decoration: BoxDecoration(
        color: on ? AppColors.softBlue : AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(
          color: on ? AppColors.primary.withValues(alpha: .4) : AppColors.line,
          width: on ? 1.3 : 1,
        ),
        boxShadow: appShadow,
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.button),
                  border: Border.all(color: AppColors.line),
                ),
                child: const Icon(
                  Icons.folder_shared_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(t.pshareTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
                )
              else
                Switch(key: const Key('pshare-switch'), value: on, onChanged: _toggle),
            ],
          ),
          Text(
            on ? t.pshareOnNote : t.pshareOffNote,
            style: const TextStyle(color: AppColors.ink, fontSize: AppText.s, height: 1.45),
          ),
          // Owner 2026-12-07: no "مين فتح ملفي" on screen. The server keeps
          // the access log (GDPR Art. 15: he may still ask who opened it).
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
