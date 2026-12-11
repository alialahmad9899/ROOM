import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:hulul/features/documents/data/attachments_repository.dart';
import 'package:hulul/features/documents/domain/attachment_rules.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:shared_preferences/shared_preferences.dart';

PickedFile _f(String name, int size) => PickedFile(name, Uint8List(size));

void main() {
  test('rules: photos and PDF, 3 MB, 5 files', () {
    expect(checkAttachment(_f('brief.JPG', 100), alreadyPicked: 0), isNull);
    expect(checkAttachment(_f('brief.pdf', 100), alreadyPicked: 4), isNull);
    expect(checkAttachment(_f('brief.docx', 100), alreadyPicked: 0), AttachmentProblem.wrongType);
    expect(checkAttachment(_f('noext', 100), alreadyPicked: 0), AttachmentProblem.wrongType);
    expect(checkAttachment(_f('big.png', maxAttachmentBytes + 1), alreadyPicked: 0),
        AttachmentProblem.tooBig);
    expect(checkAttachment(_f('a.png', 10), alreadyPicked: maxAttachments),
        AttachmentProblem.tooMany);
  });

  test('device store keeps the bytes; request keeps the list', () async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalAttachmentStore(await SharedPreferences.getInstance());
    final a = await store.save(PickedFile('brief.png', Uint8List.fromList([1, 2, 3])));
    expect(a.sizeBytes, 3);
    expect(a.isPdf, isFalse);
    expect(await store.read(a.id), [1, 2, 3]);
    expect(await store.read('missing'), isNull);

    final r = ServiceRequest(
        id: 'r', kind: RequestKind.letter, title: 't', details: 'd', urgent: false,
        createdAt: DateTime(2026), attachments: [a]);
    final back = ServiceRequest.fromJson(r.toJson());
    expect(back.attachments.single.name, 'brief.png');
    // Old saved requests without the field still load.
    expect(ServiceRequest.fromJson(r.toJson()..remove('attachments')).attachments, isEmpty);
  });
}
