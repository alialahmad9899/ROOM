import '../../core/biometric_unlock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../core/format.dart';
import '../../core/theme/app_theme.dart';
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
        icon: const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 34),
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
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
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
    final c = ref.watch(consentProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.consentTitle)),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.shield_outlined, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(t.consentSensitive,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: AppText.l)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: c != null ? AppColors.okSoft : AppColors.line,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(c != null ? t.consentOn : t.consentOff,
                    style: TextStyle(
                        fontSize: AppText.s,
                        fontWeight: FontWeight.w700,
                        color: c != null ? AppColors.ok : AppColors.muted)),
              ),
            ]),
            const SizedBox(height: 8),
            Text(t.consentSensitiveText, style: const TextStyle(height: 1.55)),
            if (c != null) ...[
              const SizedBox(height: 8),
              Text(
                  t.consentGivenAt(
                      formatDate(context, c.givenAt, time: true), westernDigits(c.version)),
                  style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
            ],
            const SizedBox(height: 12),
            if (c != null) ...[
              FilledButton.icon(
                key: const Key('consent-export'),
                onPressed: () => _export(context, ref),
                icon: const Icon(Icons.download_outlined),
                label: Text(t.exportButton),
              ),
              const SizedBox(height: 8),
            ],
            if (c != null)
              OutlinedButton.icon(
                key: const Key('consent-withdraw'),
                style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error)),
                onPressed: () => _withdraw(context, ref),
                icon: const Icon(Icons.remove_circle_outline),
                label: Text(t.consentWithdraw),
              )
            else
              FilledButton.icon(
                key: const Key('consent-give'),
                onPressed: () => ref.read(consentProvider.notifier).give(),
                icon: const Icon(Icons.check),
                label: Text(t.consentAgree),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () => context.push('/legal/privacy'),
          icon: const Icon(Icons.privacy_tip_outlined),
          label: Text(t.consentReadPrivacy),
        ),
      ]),
    );
  }
}
