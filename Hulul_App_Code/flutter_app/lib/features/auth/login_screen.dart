import '../../core/widgets/hulul_mark.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/hulul_design.dart';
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

  InputDecoration _authDecoration(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: HululDesign.clientMuted,
          fontSize: 13,
        ),
        filled: true,
        fillColor: HululDesign.clientSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: HululDesign.clientLine),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: HululDesign.clientLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: HululDesign.clientPrimary,
            width: 1.5,
          ),
        ),
      );

  Widget _passwordField(AppLocalizations t, {required bool isNew}) => TextField(
        key: const Key('auth-password'),
        controller: _password,
        obscureText: !_show,
        textDirection: TextDirection.ltr,
        autofillHints: [isNew ? AutofillHints.newPassword : AutofillHints.password],
        onSubmitted: (_) => _submit(),
        decoration: _authDecoration(
          isNew ? t.authPasswordNew : t.authPassword,
        ).copyWith(
          suffixIcon: IconButton(
            color: HululDesign.clientMuted,
            icon: Icon(
              _show
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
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
        style: const TextStyle(
          color: HululDesign.clientInk,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: 10,
        ),
        decoration: _authDecoration(t.authCode).copyWith(counterText: ''),
      );
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final step = _step;
    final codeStep = step == _Step.signUpCode || step == _Step.resetCode;
    final intro = switch (step) {
      _Step.signIn => t.authIntroSignIn,
      _Step.signUp => t.authIntroSignUp,
      _Step.forgot => t.authForgotIntro,
      _Step.signUpCode || _Step.resetCode => t.authCodeSent(_email.text.trim()),
    };
    final button = switch (step) {
      _Step.signIn => t.authSignInGo,
      _Step.signUp => t.authSignUpGo,
      _Step.signUpCode => t.authConfirm,
      _Step.forgot => t.authSendCode,
      _Step.resetCode => t.authResetGo,
    };

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          t.authTitle,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w800,
          ),
        ),
        leading: context.canPop()
            ? null
            : IconButton(
                key: const Key('auth-close'),
                icon: const Icon(
                  Icons.close,
                  color: HululDesign.clientInk,
                ),
                tooltip: t.cancel,
                onPressed: () => context.go('/'),
              ),
      ),
      body: AutofillGroup(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(18, 13, 18, 30),
          children: [
            const Center(
              child: HululMark(key: Key('login-logo'), height: 62),
            ),
            const SizedBox(height: 17),
            if (widget.from != null &&
                (step == _Step.signIn || step == _Step.signUp)) ...[
              HululPanel(
                key: const Key('auth-gate'),
                color: HululDesign.clientRaised,
                borderColor: HululDesign.clientRaised,
                child: Text(
                  t.authGateTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: HululDesign.clientPrimaryDeep,
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (step == _Step.signIn || step == _Step.signUp)
              Row(
                children: [
                  Expanded(
                    child: _AuthTabButton(
                      key: const Key('auth-tab-in'),
                      label: t.authTabSignIn,
                      selected: step == _Step.signIn,
                      onTap: () => _go(_Step.signIn),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _AuthTabButton(
                      key: const Key('auth-tab-up'),
                      label: t.authTabSignUp,
                      selected: step == _Step.signUp,
                      onTap: () => _go(_Step.signUp),
                    ),
                  ),
                ],
              )
            else
              HululPanel(
                color: HululDesign.clientRaised,
                borderColor: HululDesign.clientRaised,
                radius: 15,
                padding: const EdgeInsets.all(15),
                child: Row(
                  children: [
                    const Icon(
                      Icons.mark_email_read_outlined,
                      size: 24,
                      color: HululDesign.clientPrimary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        codeStep ? t.authCode : t.authForgot,
                        style: const TextStyle(
                          color: HululDesign.clientInk,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 15),
            HululPanel(
              color: HululDesign.clientPrimaryDeep,
              borderColor: HululDesign.clientPrimaryDeep,
              padding: const EdgeInsets.all(15),
              child: Text(
                intro,
                textAlign: TextAlign.start,
                style: const TextStyle(
                  height: 1.55,
                  color: Colors.white,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 18),
            HululPanel(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!codeStep)
                    TextField(
                      key: const Key('auth-email'),
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                      autofillHints: const [AutofillHints.email],
                      decoration: _authDecoration(t.cardEmail),
                    ),
                  if (codeStep) _codeField(t),
                  if (step == _Step.signIn ||
                      step == _Step.signUp ||
                      step == _Step.resetCode) ...[
                    const SizedBox(height: 11),
                    _passwordField(t, isNew: step != _Step.signIn),
                  ],
                  if (step == _Step.signIn)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        key: const Key('auth-forgot'),
                        style: TextButton.styleFrom(
                          foregroundColor: HululDesign.clientPrimary,
                        ),
                        onPressed: () => _go(_Step.forgot),
                        child: Text(t.authForgot),
                      ),
                    ),
                  if (step == _Step.signUp) ...[
                    const SizedBox(height: 9),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _terms
                            ? HululDesign.clientRaised
                            : HululDesign.clientSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Material(
                        color: _terms
                            ? HululDesign.clientRaised
                            : HululDesign.clientSurface,
                        borderRadius: BorderRadius.circular(12),
                        child: CheckboxListTile(
                          key: const Key('auth-terms'),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 5),
                          controlAffinity: ListTileControlAffinity.leading,
                          activeColor: HululDesign.clientPrimary,
                          value: _terms,
                          onChanged: (value) =>
                              setState(() => _terms = value ?? false),
                          title: Text(
                            t.authTerms,
                            style: const TextStyle(
                              fontSize: 12,
                              color: HululDesign.clientInk,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: HululDesign.clientPrimary,
                          ),
                          onPressed: () => context.push('/legal/agb'),
                          child: Text(t.legalAgb),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: HululDesign.clientPrimary,
                          ),
                          onPressed: () => context.push('/legal/privacy'),
                          child: Text(t.legalPrivacy),
                        ),
                      ],
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 9),
                    HululPanel(
                      color: HululDesign.clientWarningBg,
                      borderColor: HululDesign.clientWarningBg,
                      radius: 11,
                      padding: const EdgeInsets.all(11),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: HululDesign.clientWarning,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 15),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('auth-go'),
                      style: FilledButton.styleFrom(
                        backgroundColor: HululDesign.clientPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              button,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ),
                  if (step == _Step.signUpCode) ...[
                    const SizedBox(height: 10),
                    Text(
                      t.authSignUpCodeHint,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: HululDesign.clientMuted,
                        height: 1.4,
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: HululDesign.clientPrimary,
                      ),
                      onPressed: _busy
                          ? null
                          : () => _run(
                                () => _repo.resendSignUp(_email.text),
                              ),
                      child: Text(t.authResend),
                    ),
                  ],
                  if (step != _Step.signIn && step != _Step.signUp)
                    TextButton(
                      key: const Key('auth-back'),
                      style: TextButton.styleFrom(
                        foregroundColor: HululDesign.clientPrimary,
                      ),
                      onPressed: _busy ? null : () => _go(_Step.signIn),
                      child: Text(t.authBack),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _AuthTabButton extends StatelessWidget {
  const _AuthTabButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected
            ? HululDesign.clientPrimaryDeep
            : HululDesign.clientSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(
            color: selected
                ? HululDesign.clientPrimaryDeep
                : HululDesign.clientLine,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 9),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? Colors.white : HululDesign.clientInk,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ),
      );
}
