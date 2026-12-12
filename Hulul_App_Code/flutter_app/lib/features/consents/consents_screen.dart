import '../../core/biometric_unlock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../core/format.dart';
import '../../core/design/hulul_design.dart';
import '../../l10n/app_localizations.dart';
import '../arrange/data/arrange_repository.dart';
import '../chat/data/chat_repository.dart';
import '../documents/data/attachments_repository.dart';
import '../profile/data/profile_repository.dart';
import '../requests/data/requests_repository.dart';
import '../requests/ui/request_widgets.dart';
import '../settings/locale_controller.dart';
import '../wallet/data/family.dart';
import '../wallet/data/my_card_repository.dart';
import '../wallet/data/reminder_scheduler.dart';
import '../wallet/data/wallet_repository.dart';
import '../../core/vault.dart';
import 'consent_store.dart';
import 'export_pdf.dart';
import 'withdraw.dart';

/// "موافقاتي": shows the sensitive-data consent and lets the client
/// withdraw it (with a clear warning what gets deleted).
class ConsentsScreen extends ConsumerWidget {
  const ConsentsScreen({super.key});

  /// "نسخة من أوراقي": one PDF with papers, family, numbers and photos.
  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final key = ref.read(vaultKeyProvider);
    if (key == null && ref.read(pinStoreProvider).hasPin) {
      messenger.showSnackBar(SnackBar(content: Text(t.exportOpenWallet)));
      context.go('/wallet');
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(t.exportWorking)));
    final store = ref.read(attachmentStoreProvider);
    final pdf = await buildPapersPdf(
      t: t,
      fontRegular: (await rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'))
          .buffer
          .asUint8List(),
      fontBold:
          (await rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf')).buffer.asUint8List(),
      profile: await ref.read(profileProvider.future),
      card: await ref.read(myCardProvider.future),
      family: await ref.read(familyProvider.future),
      docs: await ref.read(walletProvider.future),
      readFile: (id) async {
        final b = await store.read(id);
        if (b == null || key == null) return b;
        // Wallet photos are encrypted; other files are not.
        try {
          return await decryptBytes(b, key);
        } catch (_) {
          return b;
        }
      },
    );
    await Printing.sharePdf(bytes: pdf, filename: 'awraqi-hulul.pdf');
  }

  Future<void> _withdraw(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: HululDesign.clientWarning, size: 34),
        title: Text(t.consentWithdrawQ),
        content: Text(t.consentWithdrawText, style: const TextStyle(height: 1.6)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(c, false);
              _export(context, ref);
            },
            child: Text(t.exportFirst),
          ),
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            key: const Key('consent-withdraw-yes'),
            style: FilledButton.styleFrom(backgroundColor: HululDesign.clientWarning, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(c, true),
            child: Text(t.consentWithdrawYes),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await deleteSensitiveData(ref.read(sharedPreferencesProvider));
    await ref.read(biometricUnlockProvider).disable();
    await ref.read(consentProvider.notifier).withdraw();
    await ref.read(remindersOnProvider.notifier).set(false);
    await ref.read(reminderSchedulerProvider).clear();
    ref
      ..invalidate(walletProvider)
      ..invalidate(familyProvider)
      ..invalidate(myCardProvider)
      ..invalidate(chatProvider)
      ..invalidate(requestsProvider)
      ..invalidate(arrangeProvider);
    messenger.showSnackBar(SnackBar(content: Text(t.consentWithdrawn)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final consent = ref.watch(consentProvider);
    final active = consent != null;

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          t.consentTitle,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(17, 10, 17, 28),
        children: [
          HululPanel(
            color: HululDesign.clientPrimaryDeep,
            borderColor: HululDesign.clientPrimaryDeep,
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0x26FFFFFF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.shield_outlined,
                    color: Color(0xFFE3EEE6),
                    size: 25,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.consentTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        t.consentSensitiveText,
                        style: const TextStyle(
                          color: Color(0xFFE3EEE6),
                          fontSize: 12,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          HululSectionHeading(
            title: t.consentSensitive,
            color: HululDesign.clientInk,
          ),
          HululPanel(
            color: HululDesign.clientSurface,
            borderColor: HululDesign.clientLine,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      color: HululDesign.clientPrimary,
                      size: 21,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        t.consentSensitive,
                        style: const TextStyle(
                          color: HululDesign.clientInk,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    HululStatusTag(
                      label: active ? t.consentOn : t.consentOff,
                      foreground: active
                          ? HululDesign.clientSuccess
                          : HululDesign.clientMuted,
                      background: active
                          ? HululDesign.clientSuccessBg
                          : HululDesign.clientRaised,
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Text(
                  t.consentSensitiveText,
                  style: const TextStyle(
                    color: HululDesign.clientInk,
                    fontSize: 13,
                    height: 1.65,
                  ),
                ),
                if (consent != null) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 13),
                    child: Divider(
                      height: 1,
                      color: HululDesign.clientLine,
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.history,
                        color: HululDesign.clientMuted,
                        size: 17,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.consentGivenAt(
                            formatDate(context, consent.givenAt, time: true),
                            westernDigits(consent.version),
                          ),
                          style: const TextStyle(
                            fontSize: 11,
                            color: HululDesign.clientMuted,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          HululSectionHeading(
            title: t.consentTitle,
            description: t.consentSensitiveText,
            color: HululDesign.clientInk,
          ),
          if (active) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('consent-export'),
                style: FilledButton.styleFrom(
                  backgroundColor: HululDesign.clientPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: () => _export(context, ref),
                icon: const Icon(Icons.download_outlined),
                label: Text(
                  t.exportButton,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 9),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('consent-withdraw'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: HululDesign.clientWarning,
                  side: const BorderSide(color: HululDesign.clientWarning),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: () => _withdraw(context, ref),
                icon: const Icon(Icons.remove_circle_outline),
                label: Text(
                  t.consentWithdraw,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ] else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('consent-give'),
                style: FilledButton.styleFrom(
                  backgroundColor: HululDesign.clientPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: () => ref.read(consentProvider.notifier).give(),
                icon: const Icon(Icons.check),
                label: Text(
                  t.consentAgree,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          const SizedBox(height: 15),
          HululPanel(
            color: HululDesign.clientRaised,
            borderColor: HululDesign.clientRaised,
            child: Row(
              children: [
                const Icon(
                  Icons.menu_book_outlined,
                  color: HululDesign.clientPrimary,
                  size: 20,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: HululDesign.clientPrimaryDeep,
                      alignment: AlignmentDirectional.centerStart,
                    ),
                    onPressed: () => context.push('/legal/privacy'),
                    child: Text(
                      t.consentReadPrivacy,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.chevron_left
                      : Icons.chevron_right,
                  color: HululDesign.clientMuted,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
