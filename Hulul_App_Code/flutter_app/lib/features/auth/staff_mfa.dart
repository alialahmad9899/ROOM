import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'auth_repository.dart';

/// Second step for staff and admin (owner 2026-11-24, privacy text): a
/// 6-digit code from a free authenticator app (Google Authenticator,
/// Microsoft Authenticator ...). Free in Supabase, no SMS.
class TotpSetup {
  const TotpSetup({required this.factorId, required this.secret, required this.uri});
  final String factorId;
  final String secret;
  final String uri;
}

abstract interface class StaffMfa {
  /// Id of the confirmed authenticator, or null (not set up yet).
  Future<String?> verifiedFactor();

  /// Starts a new authenticator (old unfinished ones are removed first).
  Future<TotpSetup> enroll();

  /// Checks the code; on success the session is aal2. Throws on a wrong code.
  Future<void> verify(String factorId, String code);
}

class SupabaseStaffMfa implements StaffMfa {
  sb.GoTrueMFAApi get _mfa => sb.Supabase.instance.client.auth.mfa;

  @override
  Future<String?> verifiedFactor() async {
    final f = await _mfa.listFactors();
    for (final x in f.totp) {
      if (x.status == sb.FactorStatus.verified) return x.id;
    }
    return null;
  }

  @override
  Future<TotpSetup> enroll() async {
    final f = await _mfa.listFactors();
    for (final x in f.all) {
      if (x.status != sb.FactorStatus.verified) await _mfa.unenroll(x.id);
    }
    final r = await _mfa.enroll(factorType: sb.FactorType.totp, issuer: 'Hulul', friendlyName: 'Hulul');
    return TotpSetup(factorId: r.id, secret: r.totp!.secret, uri: r.totp!.uri);
  }

  @override
  Future<void> verify(String factorId, String code) async {
    await _mfa.challengeAndVerify(factorId: factorId, code: code.trim());
  }
}

final staffMfaProvider = Provider<StaffMfa>((ref) => SupabaseStaffMfa());

/// Shown on the office board while a staff session has no second step.
class StaffMfaPanel extends ConsumerStatefulWidget {
  const StaffMfaPanel({super.key});

  @override
  ConsumerState<StaffMfaPanel> createState() => _StaffMfaPanelState();
}

class _StaffMfaPanelState extends ConsumerState<StaffMfaPanel> {
  final _code = TextEditingController();
  String? _factor;
  TotpSetup? _setup;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      _factor = await ref.read(staffMfaProvider).verifiedFactor();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _start() async {
    final t = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final s = await ref.read(staffMfaProvider).enroll();
      if (mounted) setState(() => _setup = s);
    } catch (_) {
      if (mounted) setState(() => _error = t.authNetwork);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check() async {
    final t = AppLocalizations.of(context);
    final id = _setup?.factorId ?? _factor;
    if (id == null) return;
    if (!codeLooksRight(_code.text)) return setState(() => _error = t.authBadCode);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(staffMfaProvider).verify(id, _code.text);
      ref.invalidate(staffAal2Provider);
    } catch (_) {
      if (mounted) setState(() => _error = t.mfaWrong);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (_loading) return const Center(child: CircularProgressIndicator());
    final setup = _setup;
    final needsSetup = _factor == null;
    final codeField = TextField(
      key: const Key('mfa-code'),
      controller: _code,
      keyboardType: TextInputType.number,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLength: 6,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(fontSize: AppText.xxl, letterSpacing: 10),
      decoration: InputDecoration(labelText: t.mfaCode, counterText: ''),
      onSubmitted: (_) => _check(),
    );
    return ListView(padding: const EdgeInsets.all(AppSpace.l), children: [
      const Icon(Icons.shield_outlined, size: 56, color: AppColors.gold),
      const SizedBox(height: 10),
      Text(needsSetup ? t.mfaSetupTitle : t.mfaTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      Text(needsSetup ? t.mfaSetupIntro : t.mfaIntro,
          textAlign: TextAlign.center, style: const TextStyle(height: 1.55)),
      const SizedBox(height: 18),
      if (needsSetup && setup == null)
        FilledButton(
          key: const Key('mfa-start'),
          onPressed: _busy ? null : _start,
          child: Text(t.mfaStart),
        ),
      if (setup != null) ...[
        Text(t.mfaStep1, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        // Same phone: open the authenticator directly.
        FilledButton.icon(
          key: const Key('mfa-open-app'),
          style: FilledButton.styleFrom(),
          onPressed: () => launchUrl(Uri.parse(setup.uri), mode: LaunchMode.externalApplication),
          icon: const Icon(Icons.open_in_new),
          label: Text(t.mfaOpenApp),
        ),
        const SizedBox(height: 10),
        // Another device: scan this.
        Center(child: QrBox(data: setup.uri, size: 180)),
        const SizedBox(height: 8),
        Text(t.mfaOrKey, textAlign: TextAlign.center, style: const TextStyle(fontSize: AppText.s)),
        SelectableText(setup.secret,
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700)),
        TextButton.icon(
          onPressed: () => Clipboard.setData(ClipboardData(text: setup.secret)),
          icon: const Icon(Icons.copy, size: 18),
          label: Text(t.copy),
        ),
        const SizedBox(height: 10),
        Text(t.mfaStep2, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
      ],
      if (!needsSetup || setup != null) ...[
        codeField,
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('mfa-check'),
          onPressed: _busy ? null : _check,
          child: Text(t.authConfirm),
        ),
      ],
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(_error!,
              textAlign: TextAlign.center, style: const TextStyle(color: AppColors.error)),
        ),
    ]);
  }
}

/// Plain QR code drawn from the `qr` package (BSD-3), no image library.
class QrBox extends StatelessWidget {
  const QrBox({super.key, required this.data, this.size = 180});
  final String data;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        color: Colors.white,
        padding: const EdgeInsets.all(10),
        child: CustomPaint(
          size: Size.square(size),
          painter: _QrPainter(QrImage(QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M))),
        ),
      );
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.qr);
  final QrImage qr;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / qr.moduleCount;
    final p = Paint()..color = Colors.black;
    for (var r = 0; r < qr.moduleCount; r++) {
      for (var c = 0; c < qr.moduleCount; c++) {
        if (qr.isDark(r, c)) canvas.drawRect(Rect.fromLTWH(c * cell, r * cell, cell + 0.3, cell + 0.3), p);
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.qr != qr;
}
