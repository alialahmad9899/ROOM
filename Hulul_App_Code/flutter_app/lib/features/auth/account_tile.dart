import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/drafts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/push.dart';
import '../../core/theme/app_theme.dart';
import '../../core/vault.dart';
import '../../l10n/app_localizations.dart';
import '../profile/data/profile_repository.dart';
import '../settings/locale_controller.dart';
import '../profile/domain/profile_rules.dart';
import 'auth_repository.dart';

/// Account row in "حسابي". Shown only when the app has a server; without
/// one nothing is shown (no fake sign-in).
class AccountTile extends ConsumerWidget {
  const AccountTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(authRepositoryProvider);
    if (repo == null) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final email = ref.watch(authEmailProvider).value;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: email == null
            ? ListTile(
                key: const Key('account-signin'),
                leading: const Icon(Icons.login, color: AppColors.primary),
                title: Text(t.authSignIn, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(t.authSignInSub),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/login'),
              )
            : Column(mainAxisSize: MainAxisSize.min, children: [
                // Account without name/phone yet: one tap to finish it.
                if (ref.watch(profileProvider).value case final p?
                    when !signupComplete(p, now: DateTime.now()))
                  ListTile(
                    key: const Key('account-complete'),
                    leading: const Icon(Icons.badge_outlined, color: AppColors.primary),
                    title: Text(t.accountComplete,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(t.accountCompleteSub),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/signup?from=%2Fsettings'),
                  ),
                // Owner round 14: e-mail, password and sign-out folded
                // behind ONE tap (calmer page).
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    key: const Key('account-fold'),
                    leading: const Icon(Icons.verified_user_outlined, color: AppColors.ok),
                    title: Text(t.accountFold, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(email,
                        maxLines: 1, overflow: TextOverflow.ellipsis, textDirection: TextDirection.ltr),
                    childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    children: [
                      Row(children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('account-password'),
                            onPressed: () => _changePassword(context, repo),
                            icon: const Icon(Icons.password_outlined, size: 20),
                            label: Text(t.accountPassword),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('account-email'),
                            onPressed: () => _changeEmail(context, repo),
                            icon: const Icon(Icons.alternate_email, size: 20),
                            label: Text(t.accountEmail),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          key: const Key('account-signout'),
                          // Owner 2026-11-26: phones are personal, no "delete
                          // papers?" question; papers stay on the phone, locked.
                          onPressed: () async {
                            await Push.instance.forget();
                            ref.read(vaultKeyProvider.notifier).close();
                            await LocalProfileRepository(ref.read(sharedPreferencesProvider)).clear();
                            final drafts = ref.read(draftStoreProvider);
                            await repo.signOut();
                            unawaited(drafts.clearAll()); // round 18: no draft left behind
                          },
                          icon: const Icon(Icons.logout, size: 20),
                          label: Text(t.authSignOut),
                        ),
                      ),
                    ],
                  ),
                ),
              ]),
      ),
    );
  }
}

/// New password while signed in: twice, 8+ characters.
Future<void> _changePassword(BuildContext context, AuthRepository repo) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final pw = await showDialog<String>(context: context, builder: (_) => const _PasswordDialog());
  if (pw == null) return;
  try {
    await repo.changePassword(pw);
    messenger.showSnackBar(SnackBar(content: Text(t.accountPasswordDone)));
  } on AuthException catch (e) {
    messenger.showSnackBar(SnackBar(
        content: Text(e.kind == AuthFailure.weakPassword ? t.authWeakPassword : t.accountPasswordFailed)));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(t.accountPasswordFailed)));
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog();

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _a = TextEditingController();
  final _b = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _show = false;

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    InputDecoration deco(String label) => InputDecoration(
          labelText: label,
          suffixIcon: IconButton(
            icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            onPressed: () => setState(() => _show = !_show),
          ),
        );
    return AlertDialog(
      title: Text(t.accountPasswordTitle),
      content: Form(
        key: _form,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(
            key: const Key('pw-new'),
            controller: _a,
            obscureText: !_show,
            textDirection: TextDirection.ltr,
            decoration: deco(t.authPasswordNew),
            validator: (v) => (v ?? '').length < 8 ? t.accountPasswordShort : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            key: const Key('pw-again'),
            controller: _b,
            obscureText: !_show,
            textDirection: TextDirection.ltr,
            decoration: deco(t.accountPasswordAgain),
            validator: (v) => v != _a.text ? t.accountPasswordMismatch : null,
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        FilledButton(
          key: const Key('pw-save'),
          onPressed: () {
            if (_form.currentState!.validate()) Navigator.pop(context, _a.text);
          },
          child: Text(t.save),
        ),
      ],
    );
  }
}

/// "احذف حسابي" (Google Play + Apple rule): says plainly what goes and what
/// stays, then deletes. The word must be typed, so nobody deletes by mistake.
Future<void> _confirmDelete(BuildContext context, WidgetRef ref, AuthRepository repo) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(context: context, builder: (_) => const _DeleteDialog());
  if (ok != true) return;
  try {
    await Push.instance.forget();
    await repo.deleteAccount();
    await LocalProfileRepository(ref.read(sharedPreferencesProvider)).clear();
    unawaited(ref.read(draftStoreProvider).clearAll()); // round 18: no draft left behind
    messenger.showSnackBar(SnackBar(content: Text(t.accountDeleted)));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(t.accountDeleteFailed)));
  }
}

/// The confirm dialog owns its text field (closed and disposed together).
class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog();

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  final _word = TextEditingController();

  @override
  void dispose() {
    _word.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 34),
      title: Text(t.accountDeleteTitle),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(t.accountDeleteText, style: const TextStyle(height: 1.55)),
          const SizedBox(height: 12),
          TextField(
            key: const Key('delete-word'),
            controller: _word,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: t.accountDeleteType),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.cancel)),
        FilledButton(
          key: const Key('delete-yes'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed:
              _word.text.trim() == t.accountDeleteWord ? () => Navigator.pop(context, true) : null,
          child: Text(t.accountDeleteYes),
        ),
      ],
    );
  }
}


/// Owner 2026-12-01: deleting the account is the very last thing on the
/// page, on its own.
class DeleteAccountButton extends ConsumerWidget {
  const DeleteAccountButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(authRepositoryProvider);
    if (repo == null || ref.watch(authEmailProvider).value == null) return const SizedBox.shrink();
    return Center(
      child: TextButton.icon(
        key: const Key('account-delete'),
        style: TextButton.styleFrom(foregroundColor: AppColors.error),
        onPressed: () => _confirmDelete(context, ref, repo),
        icon: const Icon(Icons.delete_forever_outlined, size: 20),
        label: Text(AppLocalizations.of(context).accountDelete),
      ),
    );
  }
}

Future<void> _changeEmail(BuildContext context, AuthRepository repo) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final c = TextEditingController();
  final email = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(t.accountEmail),
      content: TextField(
        key: const Key('account-email-field'),
        controller: c,
        keyboardType: TextInputType.emailAddress,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(labelText: t.accountEmailNew),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: Text(t.cancel)),
        FilledButton(
          onPressed: () {
            final v = c.text.trim();
            if (RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) Navigator.pop(d, v);
          },
          child: Text(t.accountEmailSave),
        ),
      ],
    ),
  );
  // Not disposed here: the dialog still draws the field while it closes
  // (same white-screen cause as the lawyer dialog, round 11).
  if (email == null) return;
  try {
    await repo.changeEmail(email);
    messenger.showSnackBar(SnackBar(content: Text(t.accountEmailSent)));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(t.accountEmailFailed)));
  }
}
