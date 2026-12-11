import '../data/attachment.dart';

/// Attachment rules (pure Dart, the server will check the same).
const maxAttachments = 5;

/// 3 MB per file: phone photos are compressed when picked; the device
/// storage used until the server exists is small.
const maxAttachmentBytes = 3 * 1024 * 1024;

const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp', 'heic', 'pdf'];

enum AttachmentProblem { tooMany, tooBig, wrongType }

AttachmentProblem? checkAttachment(PickedFile f, {required int alreadyPicked}) {
  final dot = f.name.lastIndexOf('.');
  final ext = dot < 0 ? '' : f.name.substring(dot + 1).toLowerCase();
  if (!allowedExtensions.contains(ext)) return AttachmentProblem.wrongType;
  if (f.bytes.length > maxAttachmentBytes) return AttachmentProblem.tooBig;
  if (alreadyPicked >= maxAttachments) return AttachmentProblem.tooMany;
  return null;
}


