import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Links that open the app (owner 2026-11-23: share a translator's link; who
/// has the app lands on his profile, who hasn't gets the store page).
/// Uses Hulul's own website (no paid link service): Android App Links and
/// iOS Universal Links on https://hulul.de/t/<code>. The files for the
/// website are in C:\HULUL_CONNECT\web_links (upload once).
const appLinkHost = 'hulul.de';

Uri partnerLink(String code) => Uri.https(appLinkHost, '/t/${code.toUpperCase()}');

/// Phone share sheet (WhatsApp, Telegram, SMS, e-mail ... whatever he has).
Future<void> shareText(String text, {String? subject}) =>
    SharePlus.instance.share(ShareParams(text: text, subject: subject));

/// Share a photo or PDF from the app.
Future<void> shareFile(String name, Uint8List bytes) => SharePlus.instance.share(ShareParams(
      files: [
        XFile.fromData(bytes,
            name: name, mimeType: name.toLowerCase().endsWith('.pdf') ? 'application/pdf' : null)
      ],
      fileNameOverrides: [name],
    ));
