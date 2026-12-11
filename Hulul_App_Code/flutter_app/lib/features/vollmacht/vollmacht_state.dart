import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../settings/locale_controller.dart';

/// Owner 2026-11-25: the Vollmacht must be easy to find, and the client is
/// reminded once he really needs it (after sending a request). Kept on the
/// device: set when the signed PDF went to the office.
const _signedKey = 'vm_signed_v1';
const _laterKey = 'vm_later_v1';

/// Do not remind again within this time after "بعدين".
const vmRemindPause = Duration(days: 7);

final vmSignedProvider = NotifierProvider<VmSigned, bool>(VmSigned.new);

class VmSigned extends Notifier<bool> {
  @override
  bool build() => ref.watch(sharedPreferencesProvider).getString(_signedKey) != null;

  Future<void> markSigned() async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(_signedKey, DateTime.now().toIso8601String());
    state = true;
  }
}

/// True when the reminder may show now: not signed, no "later" in the last
/// [vmRemindPause].
bool vmShouldAsk(WidgetRef ref, DateTime now) {
  if (ref.read(vmSignedProvider)) return false;
  final later = DateTime.tryParse(ref.read(sharedPreferencesProvider).getString(_laterKey) ?? '');
  return later == null || now.difference(later) >= vmRemindPause;
}

/// Bottom sheet "وقّع الوكالة مرة وحدة". Returns true when the client wants
/// to sign now; "بعدين" pauses the reminder for a week.
Future<bool> maybeAskVollmacht(BuildContext context, WidgetRef ref) async {
  if (!vmShouldAsk(ref, DateTime.now())) return false;
  final t = AppLocalizations.of(context);
  final yes = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(color: AppColors.goldSoft, shape: BoxShape.circle),
                child: const Icon(Icons.draw_outlined, color: AppColors.goldText, size: 32),
              ),
              const SizedBox(height: 12),
              Text(
                t.vmAskTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: AppText.xl, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                t.vmAskBody,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: AppText.m, height: 1.5),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('vm-ask-yes'),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(t.vmAskYes),
                ),
              ),
              TextButton(
                key: const Key('vm-ask-later'),
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(t.vmAskLater),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (yes != true) {
    await ref
        .read(sharedPreferencesProvider)
        .setString(_laterKey, DateTime.now().toIso8601String());
  }
  return yes == true;
}
