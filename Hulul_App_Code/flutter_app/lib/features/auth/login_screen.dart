import '../../core/widgets/hulul_mark.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/choice_pill.dart';
import '../../l10n/app_localizations.dart';
import '../consents/consent_store.dart';
import '../profile/data/profile_repository.dart';
import '../profile/domain/profile_rules.dart';
import '../settings/locale_controller.dart';
import 'auth_repository.dart';

/// What the screen shows right now.
enum _Step { signIn, signUp, signUpCode, forgot, resetCode }

/// Account = e-mail + password (owner 2026-11-24). New account: e-mail +
/// password + terms -> 6-digit code from the e-mail -> name + phone
/// (/signup) -> where the person wanted to go ([from], account gate).
/// Forgotten password: e-mail -> code + new password.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.from});

  final String? from;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  _Step _step = _Step.signIn;
  bool _terms = false;
  bool _busy = false;
  bool _show = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider)!;

  String _failText(AppLocalizations t, AuthFailure f) => switch (f) {
        AuthFailure.wrongCode => t.authWrongCode,
        AuthFailure.tooMany => t.authTooMany,
        AuthFailure.network => t.authNetwork,
        AuthFailure.sendFailed => t.authSendFailed,
        AuthFailure.wrongPassword => t.authWrongPassword,
        AuthFailure.notConfirmed => t.authNotConfirmed,
        AuthFailure.weakPassword => t.authWeakPassword,
      };

  void _go(_Step s) => setState(() {
        _step = s;
        _error = null;
        _code.clear();
        if (s == _Step.signIn || s == _Step.signUp || s == _Step.resetCode) _password.clear();
      });

  Future<void> _run(Future<void> Function() f) async {
    final t = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await f();
    } on AuthException catch (e) {
      if (!mounted) return;
      if (e.kind == AuthFailure.notConfirmed) {
        // Account made but never confirmed: new code, then the code step.
        try {
          await _repo.resendSignUp(_email.text);
        } on AuthException catch (_) {}
        _go(_Step.signUpCode);
      }
      setState(() => _error = _failText(t, e.kind));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Checks before asking the server; null = all fine.
  String? _check(AppLocalizations t, {bool email = true, bool password = false, bool code = false}) {
    if (email && !emailLooksRight(_email.text)) return t.authBadEmail;
    if (code && !codeLooksRight(_code.text)) return t.authBadCode;
    if (password && !passwordLooksRight(_password.text)) return t.authBadPassword;
    return null;
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    switch (_step) {
      case _Step.signIn:
        if (_check(t) case final e?) return setState(() => _error = e);
        if (_password.text.isEmpty) return setState(() => _error = t.authWrongPassword);
        await _run(() async {
          await _repo.signInWithPassword(_email.text, _password.text);
          await _afterSignIn(messenger, t);
        });
      case _Step.signUp:
        if (_check(t, password: true) case final e?) return setState(() => _error = e);
        if (!_terms) return setState(() => _error = t.authTermsNeeded);
        await _run(() async {
          if (await _repo.signUp(_email.text, _password.text)) {
            _go(_Step.signUpCode);
          } else {
            await ref.read(termsConsentProvider.notifier).give();
            await _afterSignIn(messenger, t);
          }
        });
      case _Step.signUpCode:
        if (_check(t, email: false, code: true) case final e?) return setState(() => _error = e);
        await _run(() async {
          await _repo.verifySignUp(_email.text, _code.text);
          await ref.read(termsConsentProvider.notifier).give();
          await _afterSignIn(messenger, t);
        });
      case _Step.forgot:
        if (_check(t) case final e?) return setState(() => _error = e);
        await _run(() async {
          await _repo.sendReset(_email.text);
          _go(_Step.resetCode);
        });
      case _Step.resetCode:
        if (_check(t, email: false, code: true, password: true) case final e?) {
          return setState(() => _error = e);
        }
        await _run(() async {
          await _repo.resetPassword(_email.text, _code.text, _password.text);
          await _afterSignIn(messenger, t);
        });
    }
  }

  Future<void> _afterSignIn(ScaffoldMessengerState messenger, AppLocalizations t) async {
    messenger.showSnackBar(SnackBar(content: Text(t.authDone)));
    // New account (no name/phone yet) -> one short step first.
    var complete = true;
    try {
      final p = await SupabaseProfileRepository(
              LocalProfileRepository(ref.read(sharedPreferencesProvider)))
          .load();
      complete = signupComplete(p, now: DateTime.now());
    } catch (_) {}
    // The gate may already have moved on to the dashboard (admin app).
    if (!mounted) return;
    ref.invalidate(profileProvider);
    // Owner 2026-12-06: after sign-in ALWAYS the home screen (it opened "عندي بوست").
    const to = '/';
    context.go(complete ? to : '/signup?from=${Uri.encodeComponent(to)}');
  }

  Widget _passwordField(AppLocalizations t, {required bool isNew}) => TextField(
        key: const Key('auth-password'),
        controller: _password,
        obscureText: !_show,
        textDirection: TextDirection.ltr,
        autofillHints: [isNew ? AutofillHints.newPassword : AutofillHints.password],
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: isNew ? t.authPasswordNew : t.authPassword,
          suffixIcon: IconButton(
            icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            onPressed: () => setState(() => _show = !_show),
          ),
        ),
      );

  Widget _codeField(AppLocalizations t) => TextField(
        key: const Key('auth-code'),
        controller: _code,
        keyboardType: TextInputType.number,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        maxLength: 6,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        autofillHints: const [AutofillHints.oneTimeCode],
        style: const TextStyle(fontSize: AppText.xxl, letterSpacing: 10),
        decoration: InputDecoration(labelText: t.authCode, counterText: ''),
      );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final s = _step;
    final codeStep = s == _Step.signUpCode || s == _Step.resetCode;
    final intro = switch (s) {
      _Step.signIn => t.authIntroSignIn,
      _Step.signUp => t.authIntroSignUp,
      _Step.forgot => t.authForgotIntro,
      _Step.signUpCode || _Step.resetCode => t.authCodeSent(_email.text.trim()),
    };
    final button = switch (s) {
      _Step.signIn => t.authSignInGo,
      _Step.signUp => t.authSignUpGo,
      _Step.signUpCode => t.authConfirm,
      _Step.forgot => t.authSendCode,
      _Step.resetCode => t.authResetGo,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(t.authTitle),
        // Reached from a tab (no page below): a way back to home.
        leading: context.canPop()
            ? null
            : IconButton(
                key: const Key('auth-close'),
                icon: const Icon(Icons.close),
                tooltip: t.cancel,
                onPressed: () => context.go('/'),
              ),
      ),
      body: AutofillGroup(
        child: ListView(padding: const EdgeInsets.all(AppSpace.l), children: [
          // Round 20: the logo on top of the sign-in.
          const Center(child: HululMark(key: Key('login-logo'), height: 64)),
          const SizedBox(height: 14),
          if (widget.from != null && (s == _Step.signIn || s == _Step.signUp)) ...[
            Text(t.authGateTitle,
                key: const Key('auth-gate'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: AppText.l,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryStrong,
                )),
            const SizedBox(height: 14),
          ],
          if (s == _Step.signIn || s == _Step.signUp)
            Row(children: [
              Expanded(
                child: ChoicePill(
                  key: const Key('auth-tab-in'),
                  expand: true,
                  label: t.authTabSignIn,
                  selected: s == _Step.signIn,
                  onTap: () => _go(_Step.signIn),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoicePill(
                  key: const Key('auth-tab-up'),
                  expand: true,
                  label: t.authTabSignUp,
                  selected: s == _Step.signUp,
                  onTap: () => _go(_Step.signUp),
                ),
              ),
            ])
          else
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.softBlue,
                borderRadius: BorderRadius.circular(AppRadius.tile),
                border: Border.all(color: AppColors.line),
              ),
              child: const Icon(
                Icons.mark_email_read_outlined,
                size: 28,
                color: AppColors.primary,
              ),
            ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.circular(AppRadius.tile),
              border: Border.all(color: AppColors.line),
            ),
            child: Text(
              intro,
              textAlign: TextAlign.center,
              style: const TextStyle(
                height: 1.55,
                color: AppColors.ink,
                fontSize: AppText.s,
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (!codeStep)
            TextField(
              key: const Key('auth-email'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(labelText: t.cardEmail),
            ),
          if (codeStep) _codeField(t),
          if (s == _Step.signIn || s == _Step.signUp || s == _Step.resetCode) ...[
            const SizedBox(height: 10),
            _passwordField(t, isNew: s != _Step.signIn),
          ],
          if (s == _Step.signIn)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('auth-forgot'),
                onPressed: () => _go(_Step.forgot),
                child: Text(t.authForgot),
              ),
            ),
          if (s == _Step.signUp) ...[
            const SizedBox(height: 8),
            CheckboxListTile(
              key: const Key('auth-terms'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _terms,
              tileColor: _terms ? AppColors.softBlue : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              onChanged: (v) => setState(() => _terms = v ?? false),
              title: Text(t.authTerms, style: const TextStyle(fontSize: AppText.s)),
            ),
            Wrap(spacing: 8, children: [
              TextButton(onPressed: () => context.push('/legal/agb'), child: Text(t.legalAgb)),
              TextButton(
                  onPressed: () => context.push('/legal/privacy'), child: Text(t.legalPrivacy)),
            ]),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_error!, style: const TextStyle(color: AppColors.error)),
            ),
          const SizedBox(height: 18),
          FilledButton(
            key: const Key('auth-go'),
            onPressed: _busy ? null : _submit,
            child: Text(button),
          ),
          if (s == _Step.signUpCode) ...[
            const SizedBox(height: 8),
            Text(t.authSignUpCodeHint,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
            TextButton(
              onPressed: _busy ? null : () => _run(() => _repo.resendSignUp(_email.text)),
              child: Text(t.authResend),
            ),
          ],
          if (s != _Step.signIn && s != _Step.signUp)
            TextButton(
              key: const Key('auth-back'),
              onPressed: _busy ? null : () => _go(_Step.signIn),
              child: Text(t.authBack),
            ),
        ]),
      ),
    );
  }
}
