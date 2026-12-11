import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Legal pages (Impressum, AGB, privacy, Widerruf). Draft 1.0 from the
/// prototype (prototype/legal.js): the German text is binding, the Arabic
/// one is a translation. A lawyer should check them before the launch.
enum LegalDoc { impressum, agb, privacy, widerruf }

/// One heading or paragraph; **bold** parts are marked with two stars.
typedef LegalBlock = ({bool heading, String text});

class LegalTexts {
  const LegalTexts(this.version, this._docs);

  final String version;
  final Map<String, Map<String, List<LegalBlock>>> _docs;

  /// [lang] 'de' or 'ar'; German when the language is missing.
  List<LegalBlock> blocks(LegalDoc doc, String lang) =>
      _docs[doc.name]?[lang] ?? _docs[doc.name]?['de'] ?? const [];

  static LegalTexts parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final docs = <String, Map<String, List<LegalBlock>>>{};
    for (final e in (j['docs'] as Map<String, dynamic>).entries) {
      docs[e.key] = {
        for (final l in (e.value as Map<String, dynamic>).entries)
          l.key: [
            for (final b in l.value as List)
              (heading: b['t'] == 'h', text: b['x'] as String),
          ],
      };
    }
    return LegalTexts(j['version'] as String? ?? '', docs);
  }
}

/// Splits "a **b** c" into (text, bold) parts.
List<(String, bool)> boldParts(String s) {
  final parts = s.split('**');
  return [
    for (var i = 0; i < parts.length; i++)
      if (parts[i].isNotEmpty) (parts[i], i.isOdd),
  ];
}

final legalTextsProvider = FutureProvider<LegalTexts>(
    (ref) async => LegalTexts.parse(await rootBundle.loadString('assets/legal/legal.json')));
