import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/server_config.dart' show paymentsLive;
import '../../../l10n/app_localizations.dart';
import '../data/booking.dart';

/// Round 18 (owner): booking topic list with the German word beside it
/// (Arabic UI only), same rule as the "عندي بوست" agency list.
String topicPickLabel(AppLocalizations t, ConsultTopic c) {
  final de = topicGermanWord(c);
  final label = topicLabel(t, c);
  return t.localeName == 'ar' && de != null ? '$label ($de)' : label;
}

String? topicGermanWord(ConsultTopic c) => switch (c) {
      ConsultTopic.sozial => 'Sozialberatung',
      ConsultTopic.jc => 'Jobcenter',
      ConsultTopic.kg => 'Kindergeld / Elterngeld',
      ConsultTopic.aufenthalt => 'Aufenthaltstitel',
      ConsultTopic.nieder => 'Niederlassungserlaubnis',
      ConsultTopic.einb => 'Einbürgerung',
      ConsultTopic.heirat => 'Standesamt',
      ConsultTopic.scheidung => 'Scheidung',
      ConsultTopic.unterhalt => 'Unterhalt',
      ConsultTopic.arbeit => 'Arbeit',
      ConsultTopic.vertrag => 'Verträge',
      ConsultTopic.schule => 'Kita / Schule',
      ConsultTopic.miete => 'Miete',
      ConsultTopic.kk => 'Krankenkasse / Rente',
      ConsultTopic.pflege => 'Pflege',
      ConsultTopic.schulden => 'Schulden / Inkasso',
      ConsultTopic.other => null,
    };

String topicLabel(AppLocalizations t, ConsultTopic c) => switch (c) {
      ConsultTopic.sozial => t.topic_sozial,
      ConsultTopic.jc => t.topic_jc,
      ConsultTopic.kg => t.topic_kg,
      ConsultTopic.aufenthalt => t.topic_aufenthalt,
      ConsultTopic.nieder => t.topic_nieder,
      ConsultTopic.einb => t.topic_einb,
      ConsultTopic.heirat => t.topic_heirat,
      ConsultTopic.scheidung => t.topic_scheidung,
      ConsultTopic.unterhalt => t.topic_unterhalt,
      ConsultTopic.arbeit => t.topic_arbeit,
      ConsultTopic.vertrag => t.topic_vertrag,
      ConsultTopic.schule => t.topic_schule,
      ConsultTopic.miete => t.topic_miete,
      ConsultTopic.kk => t.topic_kk,
      ConsultTopic.pflege => t.topic_pflege,
      ConsultTopic.schulden => t.topic_schulden,
      ConsultTopic.other => t.topic_other,
    };

String modeLabel(AppLocalizations t, ConsultMode m) =>
    m == ConsultMode.office ? t.modeOffice : t.modeCall;

IconData modeIcon(ConsultMode m) =>
    m == ConsultMode.office ? Icons.storefront_outlined : Icons.headset_mic_outlined;

String statusLabel(AppLocalizations t, BookingStatus s) => switch (s) {
      BookingStatus.awaitingPayment => t.statusAwaitingPayment,
      BookingStatus.confirmed => t.statusConfirmed,
      BookingStatus.cancelled => t.statusCancelled,
    };

/// Status line of a booking: "pay at the office" instead of "awaiting
/// payment" when the client chose to pay there.
///
/// A booking in a free slot is confirmed at once (owner 2026-11-25). While
/// online payment is off, an "online" booking therefore reads "confirmed".
String bookingStatusText(AppLocalizations t, Booking b) {
  if (b.status == BookingStatus.cancelled) return statusLabel(t, b.status);
  if (b.paid) return '${t.statusConfirmed} · ${t.statusPaid}';
  if (b.payMethod == PayMethod.office) return '${t.statusConfirmed} · ${t.statusPayAtOffice}';
  if (paymentsLive) return '${t.statusConfirmed} · ${t.statusAwaitingPayment}';
  return t.statusConfirmed;
}

String payMethodLabel(AppLocalizations t, PayMethod p) =>
    p == PayMethod.online ? t.payOnline : t.payAtOffice;

String euro(BuildContext context, int amount) => formatEuroIn(localeTag(context), amount);

String hm(BuildContext context, DateTime d) => fmtDate(context, DateFormat.Hm, d);

String dayLabel(BuildContext context, DateTime d) => fmtDate(context, weekdayDayMonth, d);
