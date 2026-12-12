import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/hulul_design.dart';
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
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          on ? t.pshareOnTitle : t.pshareOffTitle,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: HululDesign.clientRaised,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            on ? t.pshareOnText : t.pshareOffText,
            style: const TextStyle(
              color: HululDesign.clientInk,
              height: 1.55,
              fontSize: 13,
            ),
          ),
        ),
        actionsPadding: const EdgeInsetsDirectional.fromSTEB(18, 0, 18, 16),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: HululDesign.clientMuted),
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t.cancel),
          ),
          FilledButton(
            key: const Key('pshare-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: on ? HululDesign.clientPrimary : const Color(0xFFB64F50),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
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
    final enabled = ref.watch(profileShareProvider);

    return HululPanel(
      key: const Key('pshare-card'),
      color: enabled ? HululDesign.clientRaised : HululDesign.clientSurface,
      borderColor: enabled ? HululDesign.clientPrimary : HululDesign.clientLine,
      radius: HululDesign.radiusLarge,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: enabled ? HululDesign.clientSurface : HululDesign.clientRaised,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.folder_shared_outlined,
                  color: enabled ? HululDesign.clientPrimary : HululDesign.clientMuted,
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  t.pshareTitle,
                  style: const TextStyle(
                    color: HululDesign.clientInk,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.all(10),
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: HululDesign.clientPrimary,
                    ),
                  ),
                )
              else
                Switch(
                  key: const Key('pshare-switch'),
                  value: enabled,
                  activeTrackColor: HululDesign.clientPrimary,
                  onChanged: _toggle,
                ),
            ],
          ),
          const SizedBox(height: 11),
          HululStatusTag(
            label: enabled ? t.pshareOnTitle : t.pshareOffTitle,
            foreground: enabled ? HululDesign.clientSuccess : HululDesign.clientMuted,
            background: enabled ? HululDesign.clientSuccessBg : HululDesign.clientRaised,
          ),
          const SizedBox(height: 9),
          Text(
            enabled ? t.pshareOnNote : t.pshareOffNote,
            style: const TextStyle(
              color: HululDesign.clientMuted,
              fontSize: 12,
              height: 1.55,
            ),
          ),
          // The server retains the access log; it is not shown inside the wallet.
        ],
      ),
    );
  }}
