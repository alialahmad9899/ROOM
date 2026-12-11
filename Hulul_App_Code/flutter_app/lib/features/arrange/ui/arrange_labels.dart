import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../data/appointment_request.dart';

String categoryLabel(AppLocalizations t, ArrangeCategory c) => switch (c) {
      ArrangeCategory.doctor => t.catDoctor,
      ArrangeCategory.dentist => t.catDentist,
      ArrangeCategory.psy => t.catPsy,
      ArrangeCategory.lawyer => t.catLawyer,
      ArrangeCategory.tax => t.catTax,
    };

IconData categoryIcon(ArrangeCategory c) => switch (c) {
      ArrangeCategory.doctor => Icons.medical_services_outlined,
      ArrangeCategory.dentist => Icons.sentiment_satisfied_alt_outlined,
      ArrangeCategory.psy => Icons.favorite_border,
      ArrangeCategory.lawyer => Icons.balance_outlined,
      ArrangeCategory.tax => Icons.euro,
    };

String specialtyLabel(AppLocalizations t, String key) => switch (key) {
      'general' => t.spec_general,
      'internal' => t.spec_internal,
      'ortho' => t.spec_ortho,
      'gyn' => t.spec_gyn,
      'kids' => t.spec_kids,
      'psychiatry' => t.spec_psychiatry,
      'eye' => t.spec_eye,
      'ent' => t.spec_ent,
      'skin' => t.spec_skin,
      'uro' => t.spec_uro,
      'surgery' => t.spec_surgery,
      'radio' => t.spec_radio,
      'family' => t.spec_family,
      'criminal' => t.spec_criminal,
      'asylum' => t.spec_asylum,
      'labour' => t.spec_labour,
      'rent' => t.spec_rent,
      'social' => t.spec_social,
      'traffic' => t.spec_traffic,
      'inherit' => t.spec_inherit,
      'business' => t.spec_business,
      _ => t.arrSpecAny,
    };

String arrangeStatusLabel(AppLocalizations t, ArrangeStatus s) => switch (s) {
      ArrangeStatus.searching => t.arrStSearching,
      ArrangeStatus.waitingForDocuments => t.arrStWaitingDocs,
      ArrangeStatus.booked => t.arrStBooked,
      ArrangeStatus.notFound => t.arrStNotFound,
      ArrangeStatus.cancelled => t.arrStCancelled,
    };

String windowLabel(AppLocalizations t, TimeWindow w) => switch (w) {
      TimeWindow.morning => t.winMorning,
      TimeWindow.noon => t.winNoon,
      TimeWindow.afternoon => t.winAfternoon,
      TimeWindow.any => t.winAny,
    };
