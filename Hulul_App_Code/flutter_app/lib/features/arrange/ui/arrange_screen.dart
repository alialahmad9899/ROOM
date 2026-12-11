import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/pick_field.dart';
import '../../../core/widgets/missing_fields.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/format.dart';
import '../../consult/ui/consult_labels.dart';
import '../../profile/data/profile.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/domain/profile_rules.dart';
import '../../requests/ui/request_widgets.dart';
import '../../documents/data/attachments_repository.dart';
import '../../documents/ui/attachments_widgets.dart';
import '../../directory/data/place.dart';
import '../data/appointment_request.dart';
import '../data/arrange_repository.dart';
import '../../subscription/data/subscription_state.dart';
import '../domain/arrange_rules.dart';
import 'arrange_labels.dart';

class ArrangeScreen extends ConsumerStatefulWidget {
  const ArrangeScreen({super.key, this.place});

  /// Opened from a directory card: category, PLZ and the wished place are
  /// filled in.
  final Place? place;

  @override
  ConsumerState<ArrangeScreen> createState() => _ArrangeScreenState();
}

class _ArrangeScreenState extends ConsumerState<ArrangeScreen> {
  final _form = GlobalKey<FormState>();
  final _profileKey = GlobalKey();
  final _refKey = GlobalKey();
  final _consentKey = GlobalKey();
  late final _d = _draftFor(widget.place);

  static ArrangeDraft _draftFor(Place? p) {
    final d = ArrangeDraft();
    if (p == null) return d;
    d.category = ArrangeCategory.values.asNameMap()[p.category.name] ?? d.category;
    d.plz = p.postcode;
    d.wishedPlace = [p.name, if (p.address.isNotEmpty) p.address].join(', ');
    d.alternative = Alternative.onlyThis;
    return d;
  }
  bool _sending = false;
  bool _showConsentError = false;
  bool _showProfileError = false;
  bool _showRefError = false;

  void _set(VoidCallback f) => setState(f);

  void _toggleWindow(TimeWindow w) => _set(() {
        if (w == TimeWindow.any) {
          _d.windows = {TimeWindow.any};
          return;
        }
        final s = {..._d.windows}..remove(TimeWindow.any);
        s.contains(w) ? s.remove(w) : s.add(w);
        _d.windows = normalizeWindows(s);
      });

  Future<void> _send() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Hulul books in the client's name: basic data must be there first.
    final profile = ref.read(profileProvider).value ?? const Profile();
    if (!readyForBooking(profile, now: DateTime.now())) {
      setState(() => _showProfileError = true);
      showMissing(_profileKey);
      messenger.showSnackBar(SnackBar(
        content: Text(t.arrNeedProfile),
        action: SnackBarAction(label: t.profileFill, onPressed: () => context.push('/profile')),
        // A snack bar with an action stays forever by default (newer Flutter)
        // and followed the client onto every next screen (walk 2026-11-26).
        persist: false,
        duration: const Duration(seconds: 6),
      ));
      return;
    }
    // Fields scrolled out of view are not built, so check the data too.
    final problems = arrangeProblems(_d);
    setState(() => _showRefError = problems.contains(ArrangeProblem.referralFile));
    final fieldsOk = _form.currentState!.validate() &&
        !problems.any((p) => p != ArrangeProblem.consentBook && p != ArrangeProblem.consentFee);
    final consentsOk = _d.consentBook && _d.consentFee;
    setState(() => _showConsentError = !consentsOk);
    if (!fieldsOk || !consentsOk || _sending) {
      // Owner round 9: take the client to the first missing field (red).
      if (!fieldsOk) {
        if (!scrollToFirstInvalid(_form) && problems.contains(ArrangeProblem.referralFile)) {
          showMissing(_refKey);
        }
      } else if (!consentsOk) {
        showMissing(_consentKey);
      }
      messenger.showSnackBar(
          SnackBar(content: Text(fieldsOk ? t.arrConsentsMissing : t.arrFillMissing)));
      return;
    }
    setState(() => _sending = true);
    final AppointmentRequest r;
    try {
      r = await ref.read(arrangeProvider.notifier).send(_d);
    } on StorageFullException {
      setState(() => _sending = false);
      messenger.showSnackBar(SnackBar(content: Text(t.attStorageFull)));
      return;
    }
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(
        content: Text(
            r.status == ArrangeStatus.waitingForDocuments ? t.arrSentRef : t.arrSent)));
    context.pushReplacement('/arranged/${r.id}');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final label = Theme.of(context).textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w800,
      fontSize: AppText.m,
      color: AppColors.ink,
    );
    const note = TextStyle(fontSize: AppText.s, color: AppColors.muted);
    final c = _d.category;
    final specs = specialtiesFor(c);
    final fee = arrangeFee(_d.urgency, subscriber: ref.watch(isSubscriberProvider));
    final tip = tipFor(c);
    final profile = ref.watch(profileProvider).value;

    Widget head(String s) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 9),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(child: Text(s, style: label)),
            ],
          ),
        );
    Widget pills(List<Widget> children) => Wrap(spacing: 8, runSpacing: 8, children: children);

    return Scaffold(
      appBar: AppBar(title: Text(t.arrTitle)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.m),
          children: [
            const LocalNote(),
            const SizedBox(height: 12),
            Container(
                key: _profileKey,
                child: _ProfileBox(profile: profile, error: _showProfileError)),
            const SizedBox(height: 8),
            const _VollmachtHint(),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.softBlue,
                borderRadius: BorderRadius.circular(AppRadius.tile),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.event_available_outlined, color: AppColors.primary, size: 21),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      t.arrIntro,
                      style: const TextStyle(
                        color: AppColors.ink,
                        height: 1.5,
                        fontSize: AppText.s,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_d.wishedPlace.isNotEmpty) ...[
              const SizedBox(height: 12),
              _WishedPlaceCard(
                  text: _d.wishedPlace, onRemove: () => _set(() => _d.wishedPlace = '')),
            ],
            head(t.arrCat),
            pills([
              for (final k in ArrangeCategory.values)
                ChoicePill(
                  key: ValueKey('cat-${k.name}'),
                  icon: categoryIcon(k),
                  label: categoryLabel(t, k),
                  selected: c == k,
                  onTap: () => _set(() {
                    _d.category = k;
                    _d.specialty = null;
                  }),
                ),
            ]),
            if (specs.isNotEmpty) ...[
              head(t.arrSpec),
              PickField<String>(
                key: ValueKey('spec-${c.name}'),
                title: t.arrSpec,
                value: _d.specialty ?? '',
                items: [
                  PickItem('', t.arrSpecAny),
                  for (final s in specs) PickItem(s, specialtyLabel(t, s)),
                ],
                onChanged: (v) => _set(() => _d.specialty = v.isEmpty ? null : v),
              ),
            ],
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  key: const Key('arr-city'),
                  initialValue: _d.city,
                  decoration: InputDecoration(labelText: t.arrCity),
                  onChanged: (v) => _d.city = v,
                  validator: (v) => (v ?? '').trim().isEmpty ? t.required : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TextFormField(
                  key: const Key('arr-plz'),
                  initialValue: _d.plz,
                  keyboardType: TextInputType.number,
                  maxLength: 5,
                  decoration: InputDecoration(
                      labelText: t.arrPlz, hintText: t.arrPlzHint, counterText: ''),
                  onChanged: (v) => _d.plz = v,
                  validator: (v) => arrangeProblems(_d).contains(ArrangeProblem.plz)
                      ? t.arrPlzBad
                      : null,
                ),
              ),
            ]),
            head(t.arrLang),
            pills([
              ChoicePill(
                  label: t.arrLangAr,
                  selected: _d.arabicWish,
                  onTap: () => _set(() => _d.arabicWish = true)),
              ChoicePill(
                  label: t.arrLangAny,
                  selected: !_d.arabicWish,
                  onTap: () => _set(() => _d.arabicWish = false)),
            ]),
            if (asksInsurance(c)) ...[
              head(t.arrIns),
              pills([
                for (final i in Insurance.values)
                  ChoicePill(
                      label: i == Insurance.public ? t.insPublic : t.insPrivate,
                      selected: _d.insurance == i,
                      onTap: () => _set(() => _d.insurance = i)),
              ]),
            ],
            if (asksReferral(c)) ...[
              Container(key: _refKey, child: head(c == ArrangeCategory.doctor ? t.arrRef : t.arrDoc)),
              pills([
                for (final (r, l) in [
                  (Referral.have, t.refHave),
                  (Referral.later, t.refLater),
                  (Referral.no, t.refNo),
                ])
                  ChoicePill(
                      key: ValueKey('ref-${r.name}'),
                      label: l,
                      selected: _d.referral == r,
                      onTap: () => _set(() => _d.referral = r)),
              ]),
              const SizedBox(height: 6),
              Text(c == ArrangeCategory.doctor ? t.refNote : t.docNote, style: note),
              if (_d.referral == Referral.have) ...[
                const SizedBox(height: 10),
                AttachmentsPicker(
                  key: const Key('ref-file'),
                  single: true,
                  buttonLabel: c == ArrangeCategory.doctor ? t.refUpload : t.docUpload,
                  error: _showRefError && _d.referralFile == null,
                  files: [?_d.referralFile],
                  onChanged: (f) => _set(() => _d.referralFile = f.isEmpty ? null : f.first),
                ),
                if (_showRefError && _d.referralFile == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(c == ArrangeCategory.doctor ? t.refFileMissing : t.docFileMissing,
                        style: const TextStyle(color: AppColors.error, fontSize: AppText.s)),
                  ),
              ],
            ],
            head(t.arrWhy),
            TextFormField(
              key: const Key('arr-why'),
              minLines: 3,
              maxLines: 6,
              maxLength: 1000,
              decoration: InputDecoration(hintText: t.arrWhyHint),
              onChanged: (v) => _d.reason = v,
              validator: (v) => (v ?? '').trim().isEmpty ? t.required : null,
            ),
            head(t.arrUrg),
            pills([
              for (final u in ArrangeUrgency.values)
                ChoicePill(
                    key: ValueKey('urg-${u.name}'),
                    label: u == ArrangeUrgency.normal ? t.urgNormal : t.urgUrgent,
                    selected: _d.urgency == u,
                    onTap: () => _set(() => _d.urgency = u)),
            ]),
            head(t.arrWin),
            pills([
              for (final w in TimeWindow.values)
                ChoicePill(
                    label: windowLabel(t, w),
                    selected: _d.windows.contains(w),
                    onTap: () => _toggleWindow(w)),
            ]),
            const SizedBox(height: 10),
            TextFormField(
              decoration: InputDecoration(labelText: t.arrAvoid, hintText: t.arrAvoidHint),
              onChanged: (v) => _d.avoid = v,
            ),
            head(t.arrAlt),
            pills([
              for (final (a, l) in [
                (Alternative.onlyThis, t.altOnlyThis),
                (Alternative.sameNearby, t.altSameNearby),
                (Alternative.earliest, t.altEarliest),
              ])
                ChoicePill(
                    label: l,
                    selected: _d.alternative == a,
                    onTap: () => _set(() => _d.alternative = a)),
            ]),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.softBlue,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(children: [
                const Icon(Icons.payments_outlined, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.arrFeeTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                      fee == 0 ? t.inPlan : t.arrFeeNote,
                      style: const TextStyle(
                        fontSize: AppText.s,
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ]),
                ),
                Text(euro(context, fee),
                    key: const Key('arr-fee'),
                    style: const TextStyle(
                      fontSize: AppText.xl,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryStrong,
                    )),
              ]),
            ),
            if (tip != ArrangeTip.none) ...[
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.lightbulb_outline, size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(tip == ArrangeTip.service116117 ? t.tip116117 : t.tipBeratungshilfe,
                      style: note),
                ),
              ]),
            ],
            const SizedBox(height: 14),
            Container(key: _consentKey),
            _Consent(
              key: const Key('arr-ok1'),
              text: t.arrConsentBook,
              value: _d.consentBook,
              error: _showConsentError && !_d.consentBook,
              onChanged: (v) => _set(() => _d.consentBook = v),
            ),
            const SizedBox(height: 8),
            _Consent(
              key: const Key('arr-ok2'),
              text: t.arrConsentFee,
              value: _d.consentFee,
              error: _showConsentError && !_d.consentFee,
              onChanged: (v) => _set(() => _d.consentFee = v),
            ),
            const SizedBox(height: AppSpace.l),
            FilledButton(
              key: const Key('arr-send'),
              onPressed: _sending ? null : _send,
              child: Text(t.send),
            ),
          ],
        ),
      ),
    );
  }
}

class _Consent extends StatelessWidget {
  const _Consent({
    super.key,
    required this.text,
    required this.value,
    required this.error,
    required this.onChanged,
  });

  final String text;
  final bool value;
  final bool error;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          side: BorderSide(color: error ? AppColors.error : AppColors.line, width: error ? 1.5 : 1),
        ),
        child: CheckboxListTile(
          value: value,
          onChanged: (v) => onChanged(v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: AppColors.primary,
          contentPadding: const EdgeInsetsDirectional.only(start: 4, end: 12),
          title: Text(text, style: const TextStyle(fontSize: AppText.s, height: 1.45)),
        ),
      );
}

/// Whose name Hulul books in: the saved basic data, or a call to fill it in.
class _ProfileBox extends StatelessWidget {
  const _ProfileBox({required this.profile, required this.error});

  final Profile? profile;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = profile ?? const Profile();
    final ready = readyForBooking(p, now: DateTime.now());
    final avatar = CircleAvatar(
      radius: 22,
      backgroundColor: error ? AppColors.errorSoft : AppColors.softBlue,
      child: Icon(
        ready ? Icons.badge_outlined : Icons.person_add_alt,
        color: error ? AppColors.error : AppColors.primary,
      ),
    );
    final info = ready
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.arrWho, style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted)),
            Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(
                [
                  fmtDate(context, numericDate, p.birthDate!),
                  ltrIsolate(p.phone),
                ].join(' · '),
                // Was forced LTR: the Arabic date then ran into the
                // phone number ("1/1/1996 · +49…" read "11512…").
                textAlign: TextAlign.start,
                style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
          ])
        : Text(t.arrNeedProfile,
            style: TextStyle(
                fontSize: AppText.s,
                color: error ? AppColors.error : AppColors.ink,
                fontWeight: error ? FontWeight.w700 : FontWeight.w400));
    // Final check 2026-11-26: on a 360 px phone the long German text was
    // squeezed into a thin column next to the button; the button now sits
    // under the text when the data is still missing.
    return AppCard(
      key: const Key('arr-profile'),
      child: ready
          ? Row(children: [
              avatar,
              const SizedBox(width: 12),
              Expanded(child: info),
              const SizedBox(width: 8),
              TextButton(onPressed: () => context.push('/profile'), child: Text(t.profileEdit)),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [avatar, const SizedBox(width: 12), Expanded(child: info)]),
              const SizedBox(height: 10),
              FilledButton(
                key: const Key('arr-fill-profile'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                onPressed: () => context.push('/profile'),
                child: Text(t.profileFill),
              ),
            ]),
    );
  }
}

/// "بدك موعد عند": the place picked in the directory.
class _WishedPlaceCard extends StatelessWidget {
  const _WishedPlaceCard({required this.text, required this.onRemove});

  final String text;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 4, 10),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(AppRadius.button),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(children: [
        const Icon(Icons.place_outlined, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.arrWishedPlace, style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
            Text(text,
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        ),
        IconButton(
          tooltip: t.attRemove,
          onPressed: onRemove,
          icon: const Icon(Icons.close, color: AppColors.muted),
        ),
      ]),
    );
  }
}

/// Hulul books with the client's own data; a Vollmacht lets the office act
/// for him without asking for every number again (owner round 9).
class _VollmachtHint extends StatelessWidget {
  const _VollmachtHint();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(AppRadius.button),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(children: [
        const Icon(Icons.verified_user_outlined, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(child: Text(t.arrVollmachtHint, style: const TextStyle(fontSize: AppText.s, height: 1.5))),
        TextButton(
          key: const Key('arr-vollmacht'),
          onPressed: () => context.push('/vollmacht'),
          child: Text(t.arrVollmachtBtn),
        ),
      ]),
    );
  }
}
