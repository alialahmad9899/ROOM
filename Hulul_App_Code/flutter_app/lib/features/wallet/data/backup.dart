import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../../../core/vault.dart';
import '../domain/card_fields.dart';
import 'family.dart';
import 'wallet_doc.dart';

/// Owner 2026-11-24: a locked backup of "أوراقي" that the CLIENT keeps
/// himself (Google Drive, WhatsApp to himself, e-mail ...). Nothing goes to
/// Hulul's server. Locked with a backup password only he knows (AES-256-GCM,
/// key from PBKDF2-SHA256). File: "HULULBK1" + salt (16) + encrypted JSON.
const backupMagic = 'HULULBK1';
const backupIterations = 120000;

class BackupData {
  const BackupData({
    required this.docs,
    required this.family,
    required this.cards,
    required this.files,
  });

  final List<WalletDoc> docs;
  final List<FamilyMember> family;

  /// Person id ('' = me) -> numbers.
  final Map<String, Map<CardField, String>> cards;

  /// Attachment id -> clear bytes.
  final Map<String, Uint8List> files;
}

class WrongBackupPassword implements Exception {}

class NotABackup implements Exception {}

Future<Uint8List> _key(String password, List<int> salt) async {
  final k = await Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: backupIterations, bits: 256)
      .deriveKeyFromPassword(password: password, nonce: salt);
  return Uint8List.fromList(await k.extractBytes());
}

/// The backup file, ready to share.
Future<Uint8List> makeBackup(BackupData d, String password) async {
  final json = jsonEncode({
    'v': 1,
    'made': DateTime.now().toUtc().toIso8601String(),
    'docs': [for (final x in d.docs) x.toJson()],
    'family': [for (final m in d.family) m.toJson()],
    'cards': {
      for (final e in d.cards.entries)
        e.key: {for (final f in e.value.entries) f.key.name: f.value},
    },
    'files': {for (final e in d.files.entries) e.key: base64Encode(e.value)},
  });
  final rnd = Random.secure();
  final salt = List<int>.generate(16, (_) => rnd.nextInt(256));
  final box = await encryptBytes(utf8.encode(json), await _key(password, salt));
  return Uint8List.fromList([...ascii.encode(backupMagic), ...salt, ...box]);
}

/// Opens a backup file; throws [NotABackup] or [WrongBackupPassword].
Future<BackupData> openBackup(Uint8List bytes, String password) async {
  final m = ascii.encode(backupMagic);
  if (bytes.length < m.length + 16 + 28 ||
      !const ListEquality().equals(bytes.sublist(0, m.length), m)) {
    throw NotABackup();
  }
  final salt = bytes.sublist(m.length, m.length + 16);
  final Uint8List clear;
  try {
    clear = await decryptBytes(bytes.sublist(m.length + 16), await _key(password, salt));
  } catch (_) {
    throw WrongBackupPassword();
  }
  final j = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
  return BackupData(
    docs: [for (final x in j['docs'] as List) WalletDoc.fromJson(x as Map<String, dynamic>)],
    family: [
      for (final x in j['family'] as List) FamilyMember.fromJson(x as Map<String, dynamic>),
    ],
    cards: {
      for (final e in (j['cards'] as Map<String, dynamic>).entries)
        e.key: {
          for (final f in (e.value as Map<String, dynamic>).entries)
            ?CardField.values.asNameMap()[f.key]: f.value as String,
        },
    },
    files: {
      for (final e in (j['files'] as Map<String, dynamic>).entries)
        e.key: base64Decode(e.value as String),
    },
  );
}

/// Small list compare without an extra package.
class ListEquality {
  const ListEquality();
  bool equals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
