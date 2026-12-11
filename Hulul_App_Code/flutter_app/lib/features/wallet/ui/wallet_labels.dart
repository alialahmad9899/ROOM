import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../data/wallet_doc.dart';

String docTypeLabel(AppLocalizations t, WalletDocType d) => switch (d) {
      WalletDocType.residence => t.wdResidence,
      WalletDocType.passport => t.wdPassport,
      WalletDocType.idCard => t.wdIdCard,
      WalletDocType.healthCard => t.wdHealthCard,
      WalletDocType.birth => t.wdBirth,
      WalletDocType.marriage => t.wdMarriage,
      WalletDocType.school => t.wdSchool,
      WalletDocType.other => t.wdOther,
      WalletDocType.drivingLicence => t.wdDriving,
      WalletDocType.anmeldung => t.wdAnmeldung,
      WalletDocType.socialInsurance => t.wdSocial,
      WalletDocType.workContract => t.wdWork,
      WalletDocType.rentContract => t.wdRent,
      WalletDocType.languageCert => t.wdLanguage,
      WalletDocType.degree => t.wdDegree,
      WalletDocType.bescheid => t.wdBescheid,
      WalletDocType.vaccination => t.wdVaccination,
      WalletDocType.vollmacht => t.wdVollmacht,
    };

/// Name of a saved paper: its own name for "other".
String docLabel(AppLocalizations t, WalletDoc d) =>
    d.type == WalletDocType.other && d.title.isNotEmpty ? d.title : docTypeLabel(t, d.type);

/// German name under the Arabic one (as printed on the paper).
String? docTypeGerman(WalletDocType d) => switch (d) {
      WalletDocType.residence => 'Aufenthaltstitel',
      WalletDocType.passport => 'Reisepass',
      WalletDocType.idCard => 'Personalausweis',
      WalletDocType.healthCard => 'Gesundheitskarte',
      WalletDocType.birth => 'Geburtsurkunde',
      WalletDocType.marriage => 'Heiratsurkunde',
      WalletDocType.school => 'Schulzeugnis',
      WalletDocType.drivingLicence => 'Führerschein',
      WalletDocType.anmeldung => 'Meldebescheinigung',
      WalletDocType.socialInsurance => 'Sozialversicherungsausweis',
      WalletDocType.workContract => 'Arbeitsvertrag',
      WalletDocType.rentContract => 'Mietvertrag',
      WalletDocType.languageCert => 'Sprachzertifikat',
      WalletDocType.degree => 'Abschluss / Anerkennung',
      WalletDocType.bescheid => 'Bescheid',
      WalletDocType.vaccination => 'Impfpass',
      WalletDocType.vollmacht => 'Vollmacht',
      WalletDocType.other => null,
    };

IconData docTypeIcon(WalletDocType d) => switch (d) {
      WalletDocType.residence => Icons.badge_outlined,
      WalletDocType.passport => Icons.menu_book_outlined,
      WalletDocType.idCard => Icons.credit_card,
      WalletDocType.healthCard => Icons.health_and_safety_outlined,
      WalletDocType.birth => Icons.child_care,
      WalletDocType.marriage => Icons.favorite_border,
      WalletDocType.school => Icons.school_outlined,
      WalletDocType.other => Icons.description_outlined,
      WalletDocType.drivingLicence => Icons.directions_car_outlined,
      WalletDocType.anmeldung => Icons.home_work_outlined,
      WalletDocType.socialInsurance => Icons.shield_outlined,
      WalletDocType.workContract => Icons.work_outline,
      WalletDocType.rentContract => Icons.key_outlined,
      WalletDocType.languageCert => Icons.translate,
      WalletDocType.degree => Icons.workspace_premium_outlined,
      WalletDocType.bescheid => Icons.mark_email_read_outlined,
      WalletDocType.vaccination => Icons.vaccines_outlined,
      WalletDocType.vollmacht => Icons.draw_outlined,
    };

/// Name of the number field for this paper, or null = the paper has none.
String? docNumberLabel(AppLocalizations t, WalletDocType d) => switch (d) {
      WalletDocType.passport => t.wnPassport,
      WalletDocType.residence => t.wnResidence,
      WalletDocType.idCard => t.wnIdCard,
      WalletDocType.healthCard => t.wnHealth,
      WalletDocType.drivingLicence => t.wnDriving,
      WalletDocType.socialInsurance => t.wnSocial,
      WalletDocType.birth || WalletDocType.marriage => t.wnCertificate,
      WalletDocType.languageCert => t.wnLevel,
      WalletDocType.bescheid => t.wnFile,
      WalletDocType.other => t.wnOther,
      _ => null,
    };

String? docNumberHint(WalletDocType d) => switch (d) {
      WalletDocType.passport => 'N12345678',
      WalletDocType.residence => 'Y01234567',
      WalletDocType.healthCard => 'A123456789',
      WalletDocType.socialInsurance => '12345678A123',
      WalletDocType.languageCert => 'B1',
      _ => null,
    };

/// Name of the date field ("valid until"), or null = the paper has none.
String? docExpiryLabel(AppLocalizations t, WalletDocType d) => switch (d) {
      WalletDocType.passport ||
      WalletDocType.residence ||
      WalletDocType.idCard ||
      WalletDocType.healthCard ||
      WalletDocType.drivingLicence =>
        t.weValid,
      WalletDocType.workContract => t.weContractEnd,
      WalletDocType.bescheid || WalletDocType.other => t.weValidOptional,
      _ => null,
    };
