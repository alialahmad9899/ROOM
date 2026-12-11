import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../core/app_flavor.dart';
import '../../core/server_config.dart';

/// Account = e-mail + password; a new account (and a forgotten password)
/// is confirmed with a 6-digit code from the e-mail (owner 2026-11-24:
/// against fake accounts). No paid SMS, no links.
abstract interface class AuthRepository {
  /// E-mail of the signed-in person, or null.
  String? get currentEmail;

  /// New account: sends the code to [email]. true = a code is on its way;
  /// false = the server signed the person in at once (no confirmation set).
  Future<bool> signUp(String email, String password);
  Future<void> verifySignUp(String email, String code);

  /// Sends the sign-up code again (account made but not confirmed).
  Future<void> resendSignUp(String email);

  /// Forgotten password: code by e-mail, then a new password.
  Future<void> sendReset(String email);
  Future<void> resetPassword(String email, String code, String newPassword);

  Future<void> signOut();

  /// Signed in: a new password (owner 2026-11-24 "تغيير كلمة السر").
  Future<void> changePassword(String newPassword);

  /// Signed in: a new e-mail (owner 2026-12-01); confirmed by a link the
  /// server sends to the new address.
  Future<void> changeEmail(String newEmail);

  /// Deletes the account and everything on the server (store rule).
  Future<void> deleteAccount();

  /// Normal sign-in (also the store reviewer's account).
  Future<void> signInWithPassword(String email, String password);

  /// Signed-in e-mail now and after every change (null = signed out).
  Stream<String?> emailChanges();
}

/// Thrown with a reason the screen can show.
class AuthException implements Exception {
  const AuthException(this.kind);
  final AuthFailure kind;
}

enum AuthFailure { wrongCode, tooMany, network, sendFailed, wrongPassword, notConfirmed, weakPassword }

class SupabaseAuthRepository implements AuthRepository {
  sb.GoTrueClient get _auth => sb.Supabase.instance.client.auth;

  @override
  String? get currentEmail => _auth.currentUser?.email;

  String _e(String email) => email.trim().toLowerCase();

  @override
  Future<bool> signUp(String email, String password) async {
    var needsCode = true;
    await _guard(() async {
      final r = await _auth.signUp(email: _e(email), password: password);
      needsCode = r.session == null;
      return r;
    }, sending: true);
    return needsCode;
  }

  @override
  Future<void> verifySignUp(String email, String code) => _guard(() =>
      _auth.verifyOTP(email: _e(email), token: code.trim(), type: sb.OtpType.signup));

  @override
  Future<void> resendSignUp(String email) =>
      _guard(() => _auth.resend(type: sb.OtpType.signup, email: _e(email)), sending: true);

  @override
  Future<void> sendReset(String email) =>
      _guard(() => _auth.resetPasswordForEmail(_e(email)), sending: true);

  @override
  Future<void> resetPassword(String email, String code, String newPassword) => _guard(() async {
        await _auth.verifyOTP(email: _e(email), token: code.trim(), type: sb.OtpType.recovery);
        return _auth.updateUser(sb.UserAttributes(password: newPassword));
      });

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> changePassword(String newPassword) =>
      _guard(() => _auth.updateUser(sb.UserAttributes(password: newPassword)), sending: true);

  @override
  Future<void> changeEmail(String newEmail) =>
      _guard(() => _auth.updateUser(sb.UserAttributes(email: _e(newEmail))), sending: true);

  @override
  Future<void> signInWithPassword(String email, String password) => _guard(() =>
      _auth.signInWithPassword(email: _e(email), password: password));

  @override
  Future<void> deleteAccount() async {
    final r = await sb.Supabase.instance.client.functions.invoke('delete-account');
    if (r.status != 200) throw const AuthException(AuthFailure.network);
    await _auth.signOut();
  }

  @override
  Stream<String?> emailChanges() async* {
    yield currentEmail;
    yield* _auth.onAuthStateChange.map((e) => e.session?.user.email);
  }

  Future<void> _guard(Future<Object?> Function() f, {bool sending = false}) async {
    try {
      await f();
    } on sb.AuthException catch (e) {
      throw AuthException(authFailureFor('${e.statusCode} ${e.message}', sending: sending));
    } catch (_) {
      throw const AuthException(AuthFailure.network);
    }
  }
}

/// Server error -> what the person sees. While SENDING a code there is no
/// code yet, so a failure there (e.g. the mail service is down) must never
/// say "wrong code" (owner test 2026-11-24 saw exactly that).
AuthFailure authFailureFor(String status, {required bool sending}) {
  final s = status.toLowerCase();
  if (s.contains('429') || s.contains('rate')) return AuthFailure.tooMany;
  if (s.contains('invalid login credentials')) return AuthFailure.wrongPassword;
  if (s.contains('not confirmed')) return AuthFailure.notConfirmed;
  if (s.contains('password') && (s.contains('weak') || s.contains('at least') || s.contains('characters'))) {
    return AuthFailure.weakPassword;
  }
  return sending ? AuthFailure.sendFailed : AuthFailure.wrongCode;
}

/// Null while there is no server: the app then works on the device only and
/// shows no sign-in (no fake buttons).
final authRepositoryProvider =
    Provider<AuthRepository?>((ref) => serverConfigured ? SupabaseAuthRepository() : null);

/// E-mail format check before asking the server.
bool emailLooksRight(String v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(v.trim());

/// Password: at least 8 signs (simple for the client, still not "1234").
bool passwordLooksRight(String v) => v.length >= 8;

/// The code from the e-mail: exactly 6 digits.
bool codeLooksRight(String v) => RegExp(r'^\d{6}$').hasMatch(v.trim());

/// Who is signed in (null = nobody or no server).
final authEmailProvider = StreamProvider<String?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo == null ? Stream.value(null) : repo.emailChanges();
});

/// A server exists and someone is signed in: data goes to the server.
final serverSignedInProvider = Provider<bool>((ref) =>
    ref.watch(authRepositoryProvider) != null && ref.watch(authEmailProvider).value != null);

/// Role from the account row: client / staff / admin (server only).
final myRoleProvider = FutureProvider<String>((ref) async {
  if (!ref.watch(serverSignedInProvider)) return 'client';
  final db = sb.Supabase.instance.client;
  final uid = db.auth.currentUser?.id;
  if (uid == null) return 'client';
  final row = await db.from('profiles').select('role').eq('id', uid).maybeSingle();
  return row?['role'] as String? ?? 'client';
});

/// Account has the staff or admin role (shows the office tile). Office
/// rights need the second step too, see [isStaffProvider].
/// Since 2026-11-26 only inside the admin app: the client app never shows
/// office screens, whoever signs in (see core/app_flavor.dart).
final isStaffRoleProvider = Provider<bool>((ref) =>
    isAdminApp && const {'staff', 'admin'}.contains(ref.watch(myRoleProvider).value));

/// This session passed the second step (authenticator code), aal2.
final staffAal2Provider = FutureProvider<bool>((ref) async {
  ref.watch(authEmailProvider);
  if (!ref.watch(serverSignedInProvider)) return false;
  return sb.Supabase.instance.client.auth.mfa.getAuthenticatorAssuranceLevel().currentLevel ==
      sb.AuthenticatorAssuranceLevels.aal2;
});

/// Staff or admin on the server AND signed in with the second step
/// (0017_staff_mfa.sql enforces the same in the database).
/// Owner 2026-11-24: the second step is OFF (he is the only admin, only he
/// gives staff rights). Role alone counts; server 0018 matches.
final isStaffProvider = Provider<bool>((ref) => ref.watch(isStaffRoleProvider));
