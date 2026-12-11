import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/service_request.dart';
import '../domain/request_rules.dart';

String kindLabel(AppLocalizations t, RequestKind k) => switch (k) {
      RequestKind.letter => t.kindLetter,
      RequestKind.application => t.kindApplication,
      RequestKind.other => t.kindOther,
      RequestKind.lawyerCase => t.kindLawyerCase,
    };

/// Kinds a client can start (owner 2026-12-02: no "شي تاني").
const newRequestKinds = [RequestKind.letter, RequestKind.application, RequestKind.lawyerCase];

/// Title made for the client (owner 2026-12-02: no title field):
/// "بوست – Jobcenter". The server needs 1-80 characters.
String autoTitle(AppLocalizations t, RequestKind k, Agency a) {
  final s = '${kindLabel(t, k)} – ${agencyLabel(t, a)}';
  return s.length > 80 ? s.substring(0, 80) : s;
}

IconData kindIcon(RequestKind k) => switch (k) {
      RequestKind.letter => Icons.mark_email_unread_outlined,
      RequestKind.application => Icons.edit_document,
      RequestKind.other => Icons.help_outline,
      RequestKind.lawyerCase => Icons.gavel_outlined,
    };

/// "14:05": time only (chat bubbles, round 18; the day sits in the day label).
String formatTime(BuildContext context, DateTime d) => fmtDate(context, (l) => DateFormat.Hm(l), d);

String formatDate(BuildContext context, DateTime d, {bool time = false}) {
  return fmtDate(context, (l) => time ? numericDate(l).add_Hm() : numericDate(l), d);
}

/// Small coloured pill with the deadline state.
class DeadlineChip extends StatelessWidget {
  const DeadlineChip({super.key, required this.deadline, required this.now});

  final DateTime? deadline;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final level = deadlineLevel(deadline, now);
    if (level == DeadlineLevel.none) return const SizedBox.shrink();
    final (bg, fg) = switch (level) {
      DeadlineLevel.over || DeadlineLevel.critical => (AppColors.errorSoft, AppColors.error),
      DeadlineLevel.soon => (AppColors.goldSoft, AppColors.goldText),
      _ => (AppColors.okSoft, AppColors.ok),
    };
    final text = level == DeadlineLevel.over
        ? t.deadlineOver
        : t.deadlineDays(daysLeft(deadline!, now));
    return Pill(text: text, bg: bg, fg: fg, icon: Icons.schedule);
  }
}

class Pill extends StatelessWidget {
  const Pill({super.key, required this.text, required this.bg, required this.fg, this.icon});

  final String text;
  final Color bg;
  final Color fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
          Text(text, style: TextStyle(color: fg, fontSize: AppText.xs, fontWeight: FontWeight.w600)),
        ]),
      );
}

/// Owner 2026-11-24: instead of 4 steps one small line: open or done.
/// The talk itself is in the chat of the request.
class StatusTracker extends StatelessWidget {
  const StatusTracker({super.key, required this.status});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final done = status == RequestStatus.done;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Pill(
        text: done ? t.reqDoneShort : t.reqOpen,
        icon: done ? Icons.check_circle : Icons.hourglass_top_rounded,
        bg: done ? AppColors.okSoft : AppColors.goldSoft,
        fg: done ? AppColors.ok : AppColors.goldText,
      ),
    );
  }
}

/// Info strip that says this is a local test version.
class LocalNote extends StatelessWidget {
  const LocalNote({super.key});

  // UI/UX phase 5 (2026-11-26): "test version, stays on this phone" was shown
  // in the server builds too, where requests DO reach the office. Only the
  // local build shows it now (same rule as the chat strip).
  @override
  Widget build(BuildContext context) => serverConfigured
      ? const SizedBox.shrink()
      : Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.goldSoft,
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
        child: Row(children: [
          const Icon(Icons.science_outlined, color: AppColors.goldText, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(AppLocalizations.of(context).reqLocalNote,
                style: const TextStyle(fontSize: AppText.s, color: AppColors.goldInk)),
          ),
        ]),
      );
}

String agencyLabel(AppLocalizations t, Agency a) => switch (a) {
      Agency.jobcenter => t.agency_jobcenter,
      Agency.familienkasse => t.agency_familienkasse,
      Agency.kinderzuschlag => t.agency_kinderzuschlag,
      Agency.auslaenderbehoerde => t.agency_auslaenderbehoerde,
      Agency.krankenkasse => t.agency_krankenkasse,
      Agency.finanzamt => t.agency_finanzamt,
      Agency.wohngeld => t.agency_wohngeld,
      Agency.rentenversicherung => t.agency_rentenversicherung,
      Agency.schuleKita => t.agency_schuleKita,
      Agency.sozialamt => t.agency_sozialamt,
      Agency.niederlassung => t.topic_nieder,
      Agency.einbuergerung => t.topic_einb,
      Agency.heirat => t.topic_heirat,
      Agency.scheidung => t.topic_scheidung,
      Agency.unterhalt => t.topic_unterhalt,
      Agency.arbeit => t.topic_arbeit,
      Agency.vertrag => t.topic_vertrag,
      Agency.miete => t.topic_miete,
      Agency.pflege => t.topic_pflege,
      Agency.schulden => t.topic_schulden,
      Agency.other => t.agency_other,
    };

/// Round 18 (owner): the German office word beside the Arabic name, only in
/// the "عندي بوست" agency list and the booking topic list ("دعم الإيجار
/// (Wohngeld)"), so the client recognises the word on his post. German UI:
/// no Arabic, the German label alone.
String agencyPickLabel(AppLocalizations t, Agency a) {
  final de = agencyGermanWord(a);
  final label = agencyLabel(t, a);
  return t.localeName == 'ar' && de != null ? '$label ($de)' : label;
}

String? agencyGermanWord(Agency a) => switch (a) {
      Agency.jobcenter => 'Jobcenter',
      Agency.familienkasse => 'Kindergeld',
      Agency.kinderzuschlag => 'Kinderzuschlag',
      Agency.auslaenderbehoerde => 'Ausländerbehörde',
      Agency.krankenkasse => 'Krankenkasse',
      Agency.finanzamt => 'Finanzamt',
      Agency.wohngeld => 'Wohngeld',
      Agency.rentenversicherung => 'Rentenversicherung',
      Agency.schuleKita => 'Schule / Kita',
      Agency.sozialamt => 'Sozialamt',
      Agency.niederlassung => 'Niederlassungserlaubnis',
      Agency.einbuergerung => 'Einbürgerung',
      Agency.heirat => 'Standesamt',
      Agency.scheidung => 'Scheidung',
      Agency.unterhalt => 'Unterhalt',
      Agency.arbeit => 'Arbeit',
      Agency.vertrag => 'Verträge',
      Agency.miete => 'Miete',
      Agency.pflege => 'Pflege',
      Agency.schulden => 'Schulden / Inkasso',
      Agency.other => null,
    };

IconData agencyIcon(Agency a) => switch (a) {
      Agency.jobcenter => Icons.work_outline,
      Agency.familienkasse => Icons.child_care,
      Agency.kinderzuschlag => Icons.family_restroom,
      Agency.auslaenderbehoerde => Icons.badge_outlined,
      Agency.krankenkasse => Icons.local_hospital_outlined,
      Agency.finanzamt => Icons.receipt_long_outlined,
      Agency.wohngeld => Icons.home_outlined,
      Agency.rentenversicherung => Icons.elderly,
      Agency.schuleKita => Icons.school_outlined,
      Agency.sozialamt => Icons.volunteer_activism_outlined,
      Agency.niederlassung => Icons.verified_user_outlined,
      Agency.einbuergerung => Icons.flag_outlined,
      Agency.heirat => Icons.favorite_border,
      Agency.scheidung => Icons.call_split,
      Agency.unterhalt => Icons.payments_outlined,
      Agency.arbeit => Icons.work_history_outlined,
      Agency.vertrag => Icons.description_outlined,
      Agency.miete => Icons.apartment_outlined,
      Agency.pflege => Icons.accessible,
      Agency.schulden => Icons.money_off,
      Agency.other => Icons.folder_open,
    };

/// Steps of a case with a lawyer (owner 2026-12-01).
String lawStepLabel(AppLocalizations t, RequestStatus s) => switch (s) {
      RequestStatus.received => t.stepReceived,
      RequestStatus.reviewing => t.lawStepSearching,
      RequestStatus.working => t.lawStepFollowing,
      RequestStatus.done => t.stepDone,
    };

String stepLabelFor(AppLocalizations t, ServiceRequest r, RequestStatus s) =>
    r.kind == RequestKind.lawyerCase ? lawStepLabel(t, s) : stepLabel(t, s);

String stepLabel(AppLocalizations t, RequestStatus s) => switch (s) {
      RequestStatus.received => t.stepReceived,
      RequestStatus.reviewing => t.stepReviewing,
      RequestStatus.working => t.stepWorking,
      RequestStatus.done => t.stepDone,
    };
