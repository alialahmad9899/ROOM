import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// One calling code. [ar] / [de] = country name, searched together with the
/// digits (owner 2026-11-24: pick the code by searching the countries).
class Dial {
  const Dial(this.code, this.iso, this.ar, this.de);
  final String code;
  final String iso;
  final String ar;
  final String de;
}

/// Germany first, then the countries our clients come from, then Europe and
/// the rest. Kurdish regions use the code of their state (+964, +963 ...).
const dials = <Dial>[
  Dial('49', 'DE', 'ألمانيا', 'Deutschland'),
  Dial('963', 'SY', 'سوريا', 'Syrien'),
  Dial('964', 'IQ', 'العراق', 'Irak'),
  Dial('961', 'LB', 'لبنان', 'Libanon'),
  Dial('962', 'JO', 'الأردن', 'Jordanien'),
  Dial('970', 'PS', 'فلسطين', 'Palästina'),
  Dial('90', 'TR', 'تركيا', 'Türkei'),
  Dial('20', 'EG', 'مصر', 'Ägypten'),
  Dial('966', 'SA', 'السعودية', 'Saudi-Arabien'),
  Dial('971', 'AE', 'الإمارات', 'Vereinigte Arabische Emirate'),
  Dial('974', 'QA', 'قطر', 'Katar'),
  Dial('965', 'KW', 'الكويت', 'Kuwait'),
  Dial('973', 'BH', 'البحرين', 'Bahrain'),
  Dial('968', 'OM', 'عُمان', 'Oman'),
  Dial('967', 'YE', 'اليمن', 'Jemen'),
  Dial('212', 'MA', 'المغرب', 'Marokko'),
  Dial('213', 'DZ', 'الجزائر', 'Algerien'),
  Dial('216', 'TN', 'تونس', 'Tunesien'),
  Dial('218', 'LY', 'ليبيا', 'Libyen'),
  Dial('249', 'SD', 'السودان', 'Sudan'),
  Dial('222', 'MR', 'موريتانيا', 'Mauretanien'),
  Dial('252', 'SO', 'الصومال', 'Somalia'),
  Dial('253', 'DJ', 'جيبوتي', 'Dschibuti'),
  Dial('291', 'ER', 'إريتريا', 'Eritrea'),
  Dial('251', 'ET', 'إثيوبيا', 'Äthiopien'),
  Dial('93', 'AF', 'أفغانستان', 'Afghanistan'),
  Dial('98', 'IR', 'إيران', 'Iran'),
  Dial('92', 'PK', 'باكستان', 'Pakistan'),
  Dial('43', 'AT', 'النمسا', 'Österreich'),
  Dial('41', 'CH', 'سويسرا', 'Schweiz'),
  Dial('31', 'NL', 'هولندا', 'Niederlande'),
  Dial('32', 'BE', 'بلجيكا', 'Belgien'),
  Dial('352', 'LU', 'لوكسمبورغ', 'Luxemburg'),
  Dial('33', 'FR', 'فرنسا', 'Frankreich'),
  Dial('45', 'DK', 'الدنمارك', 'Dänemark'),
  Dial('46', 'SE', 'السويد', 'Schweden'),
  Dial('47', 'NO', 'النرويج', 'Norwegen'),
  Dial('358', 'FI', 'فنلندا', 'Finnland'),
  Dial('44', 'GB', 'بريطانيا', 'Großbritannien'),
  Dial('353', 'IE', 'إيرلندا', 'Irland'),
  Dial('39', 'IT', 'إيطاليا', 'Italien'),
  Dial('34', 'ES', 'إسبانيا', 'Spanien'),
  Dial('351', 'PT', 'البرتغال', 'Portugal'),
  Dial('30', 'GR', 'اليونان', 'Griechenland'),
  Dial('357', 'CY', 'قبرص', 'Zypern'),
  Dial('48', 'PL', 'بولندا', 'Polen'),
  Dial('420', 'CZ', 'التشيك', 'Tschechien'),
  Dial('421', 'SK', 'سلوفاكيا', 'Slowakei'),
  Dial('36', 'HU', 'هنغاريا', 'Ungarn'),
  Dial('40', 'RO', 'رومانيا', 'Rumänien'),
  Dial('359', 'BG', 'بلغاريا', 'Bulgarien'),
  Dial('385', 'HR', 'كرواتيا', 'Kroatien'),
  Dial('381', 'RS', 'صربيا', 'Serbien'),
  Dial('386', 'SI', 'سلوفينيا', 'Slowenien'),
  Dial('387', 'BA', 'البوسنة', 'Bosnien'),
  Dial('383', 'XK', 'كوسوفو', 'Kosovo'),
  Dial('355', 'AL', 'ألبانيا', 'Albanien'),
  Dial('389', 'MK', 'مقدونيا الشمالية', 'Nordmazedonien'),
  Dial('380', 'UA', 'أوكرانيا', 'Ukraine'),
  Dial('7', 'RU', 'روسيا', 'Russland'),
  Dial('995', 'GE', 'جورجيا', 'Georgien'),
  Dial('374', 'AM', 'أرمينيا', 'Armenien'),
  Dial('994', 'AZ', 'أذربيجان', 'Aserbaidschan'),
  Dial('1', 'US', 'أمريكا وكندا', 'USA und Kanada'),
  Dial('234', 'NG', 'نيجيريا', 'Nigeria'),
  Dial('233', 'GH', 'غانا', 'Ghana'),
  Dial('91', 'IN', 'الهند', 'Indien'),
  Dial('880', 'BD', 'بنغلادش', 'Bangladesch'),
  Dial('86', 'CN', 'الصين', 'China'),
  Dial('61', 'AU', 'أستراليا', 'Australien'),
];

/// Splits a stored number "+49 151..." into its code and the rest; no code
/// (old entries like "0151...") = Germany with the leading 0 kept away.
(Dial, String) splitPhone(String stored) {
  final s = stored.trim();
  if (s.startsWith('+') || s.startsWith('00')) {
    final digits = s.startsWith('+') ? s.substring(1) : s.substring(2);
    final compact = digits.replaceAll(' ', '');
    Dial? best;
    for (final d in dials) {
      if (compact.startsWith(d.code) && (best == null || d.code.length > best.code.length)) {
        best = d;
      }
    }
    if (best != null) {
      var rest = digits.trimLeft();
      // Drop the code digits (spaces may sit between them).
      var n = best.code.length;
      var i = 0;
      while (n > 0 && i < rest.length) {
        if (rest[i] != ' ') n--;
        i++;
      }
      return (best, rest.substring(i).trim());
    }
  }
  return (dials.first, s);
}

/// Code + local number -> "+49 1512345678". A leading 0 of the local
/// number falls away (German 0151 -> +49 151).
String joinPhone(Dial d, String local) {
  final l = local.trim().replaceFirst(RegExp(r'^0+'), '');
  return l.isEmpty ? '' : '+${d.code} $l';
}

/// Search: Arabic or German name, ISO letters or the digits of the code.
List<Dial> searchDials(String q) {
  final s = q.trim().toLowerCase().replaceAll('+', '');
  if (s.isEmpty) return dials;
  return [
    for (final d in dials)
      if (d.ar.contains(s) ||
          d.de.toLowerCase().contains(s) ||
          d.iso.toLowerCase() == s ||
          d.code.startsWith(s))
        d,
  ];
}

/// The code button in front of a phone field; opens the search sheet.
class DialButton extends StatelessWidget {
  const DialButton({super.key, required this.dial, required this.onChanged});

  final Dial dial;
  final ValueChanged<Dial> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: const Key('dial-button'),
      borderRadius: BorderRadius.circular(AppRadius.button),
      onTap: () async {
        final d = await showModalBottomSheet<Dial>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => const _DialSheet(),
        );
        if (d != null) onChanged(d);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('+${dial.code}',
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
          const SizedBox(width: 4),
          Text(dial.iso, style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted)),
          const Icon(Icons.arrow_drop_down, color: AppColors.muted),
        ]),
      ),
    );
  }
}

class _DialSheet extends StatefulWidget {
  const _DialSheet();

  @override
  State<_DialSheet> createState() => _DialSheetState();
}

class _DialSheetState extends State<_DialSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final de = Localizations.localeOf(context).languageCode != 'ar';
    final list = searchDials(_q);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            key: const Key('dial-search'),
            autofocus: true,
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: t.dialSearch,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: list.length,
            itemBuilder: (_, i) {
              final d = list[i];
              return ListTile(
                key: ValueKey('dial-${d.iso}'),
                title: Text(de ? d.de : d.ar),
                subtitle: de ? null : Text(d.de, style: const TextStyle(fontSize: AppText.xs)),
                trailing: Text('+${d.code}',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(context, d),
              );
            },
          ),
        ),
      ]),
    );
  }
}
