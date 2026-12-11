import 'dart:typed_data';

/// A photo or PDF the client sends with a request (letter, referral ...).
/// Only the description is kept in the request; the bytes live in the
/// [AttachmentStore] (today on the device, later server storage).
class Attachment {
  const Attachment({
    required this.id,
    required this.name,
    required this.sizeBytes,
    required this.createdAt,
    this.encrypted = false,
  });

  final String id;
  final String name;
  final int sizeBytes;
  final DateTime createdAt;

  /// Stored encrypted with the wallet key (papers in "أوراقي").
  final bool encrypted;

  Attachment asEncrypted(int clearSize) =>
      Attachment(id: id, name: name, sizeBytes: clearSize, createdAt: createdAt, encrypted: true);

  bool get isPdf => name.toLowerCase().endsWith('.pdf');

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'size': sizeBytes,
        'createdAt': createdAt.toIso8601String(),
        if (encrypted) 'enc': true,
      };

  static Attachment fromJson(Map<String, dynamic> j) => Attachment(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        sizeBytes: j['size'] as int? ?? 0,
        createdAt: DateTime.parse(j['createdAt'] as String),
        encrypted: j['enc'] == true,
      );

  static List<Attachment> listFromJson(Object? raw) => [
        for (final e in (raw as List? ?? const []))
          Attachment.fromJson(e as Map<String, dynamic>),
      ];
}

/// A file picked in a form, not saved yet.
class PickedFile {
  const PickedFile(this.name, this.bytes);

  final String name;
  final Uint8List bytes;
}
