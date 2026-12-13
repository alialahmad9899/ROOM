import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/pick_field.dart';
import '../../../core/widgets/missing_fields.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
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
    const label = TextStyle(
      fontWeight: FontWeight.w800,
      fontSize: 15,
      color: HululDesign.clientInk,
    );
    const note = TextStyle(
      fontSize: 12,
      color: HululDesign.clientMuted,
      height: 1.5,
    );
    final c = _d.category;
    final specs = specialtiesFor(c);
    final fee = arrangeFee(_d.urgency, subscriber: ref.watch(isSubscriberProvider));
    final tip = tipFor(c);
    final profile = ref.watch(profileProvider).value;

    Widget head(String s) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 10),
          child: HululSectionHeading(title: s, color: HululDesign.clientInk),
        );
    Widget pills(List<Widget> children) => Wrap(spacing: 8, runSpacing: 8, children: children);

    final screenTheme = Theme.of(context).copyWith(
      scaffoldBackgroundColor: HululDesign.clientCanvas,
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: HululDesign.clientSurface,
        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(13)),
          borderSide: BorderSide(color: HululDesign.clientLine),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(13)),
          borderSide: BorderSide(color: HululDesign.clientLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(13)),
          borderSide: BorderSide(color: HululDesign.clientPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(13)),
          borderSide: BorderSide(color: Color(0xFFB54745)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(13)),
          borderSide: BorderSide(color: Color(0xFFB54745), width: 1.5),
        ),
      ),
    );

    return Theme(
      data: screenTheme,
      child: Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(t.arrTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 30),
          children: [
            const LocalNote(),
            const SizedBox(height: 12),
            Container(
                key: _profileKey,
                child: _ProfileBox(profile: profile, error: _showProfileError)),
            const SizedBox(height: 8),
            const _VollmachtHint(),
            const SizedBox(height: 12),
            HululPanel(
              color: HululDesign.clientRaised,
              borderColor: HululDesign.clientRaised,
              radius: HululDesign.radiusMedium,
              padding: const EdgeInsetsDirectional.fromSTEB(15, 14, 15, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.event_available_outlined,
                      color: HululDesign.clientPrimary, size: 22),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      t.arrIntro,
                      style: const TextStyle(
                        color: HululDesign.clientInk,
                        height: 1.55,
                        fontSize: 13,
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
                _ArrangeChoice(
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
              _ArrangeChoice(
                  label: t.arrLangAr,
                  selected: _d.arabicWish,
                  onTap: () => _set(() => _d.arabicWish = true)),
              _ArrangeChoice(
                  label: t.arrLangAny,
                  selected: !_d.arabicWish,
                  onTap: () => _set(() => _d.arabicWish = false)),
            ]),
            if (asksInsurance(c)) ...[
              head(t.arrIns),
              pills([
                for (final i in Insurance.values)
                  _ArrangeChoice(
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
                  _ArrangeChoice(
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
                        style: const TextStyle(color: const Color(0xFFB54745), fontSize: 12)),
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
                _ArrangeChoice(
                    key: ValueKey('urg-${u.name}'),
                    label: u == ArrangeUrgency.normal ? t.urgNormal : t.urgUrgent,
                    selected: _d.urgency == u,
                    onTap: () => _set(() => _d.urgency = u)),
            ]),
            head(t.arrWin),
            pills([
              for (final w in TimeWindow.values)
                _ArrangeChoice(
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
                _ArrangeChoice(
                    label: l,
                    selected: _d.alternative == a,
                    onTap: () => _set(() => _d.alternative = a)),
            ]),
            const SizedBox(height: 18),
            HululPanel(
              padding: const EdgeInsetsDirectional.fromSTEB(15, 14, 15, 14),
              color: HululDesign.clientSurface,
              borderColor: HululDesign.clientLine,
              child: Row(children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: HululDesign.clientRaised,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.payments_outlined,
                      color: HululDesign.clientPrimary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.arrFeeTitle,
                        style: const TextStyle(
                            color: HululDesign.clientInk, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(
                      fee == 0 ? t.inPlan : t.arrFeeNote,
                      style: const TextStyle(
                        fontSize: 12,
                        color: HululDesign.clientMuted,
                        height: 1.4,
                      ),
                    ),
                  ]),
                ),
                Text(euro(context, fee),
                    key: const Key('arr-fee'),
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: HululDesign.clientPrimary,
                    )),
              ]),
            ),
            if (tip != ArrangeTip.none) ...[
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.lightbulb_outline, size: 18, color: HululDesign.clientPrimary),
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
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('arr-send'),
              onPressed: _sending ? null : _send,
              child: Text(t.send),
            ),
          ],
        ),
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
        color: HululDesign.clientSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: error ? const Color(0xFFB54745) : HululDesign.clientLine,
            width: error ? 1.5 : 1,
          ),
        ),
        child: CheckboxListTile(
          value: value,
          onChanged: (v) => onChanged(v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: HululDesign.clientPrimary,
          contentPadding: const EdgeInsetsDirectional.only(start: 4, end: 12),
          title: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              height: 1.45,
              color: HululDesign.clientInk,
            ),
          ),
        ),
      );
}

/// Who Hulul books in: the saved basic data, or a call to complete it.
class _ProfileBox extends StatelessWidget {
  const _ProfileBox({required this.profile, required this.error});

  final Profile? profile;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = profile ?? const Profile();
    final ready = readyForBooking(p, now: DateTime.now());
    final avatar = Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: error ? const Color(0xFFF9E8E6) : HululDesign.clientRaised,
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Icon(
        ready ? Icons.badge_outlined : Icons.person_add_alt,
        color: error ? const Color(0xFFB54745) : HululDesign.clientPrimary,
      ),
    );
    final info = ready
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.arrWho,
                style: const TextStyle(fontSize: 11, color: HululDesign.clientMuted)),
            const SizedBox(height: 3),
            Text(p.name,
                style: const TextStyle(
                    color: HululDesign.clientInk, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Text(
              [fmtDate(context, numericDate, p.birthDate!), ltrIsolate(p.phone)].join(' · '),
              textAlign: TextAlign.start,
              style: const TextStyle(fontSize: 12, color: HululDesign.clientMuted),
            ),
          ])
        : Text(
            t.arrNeedProfile,
            style: TextStyle(
              fontSize: 13,
              color: error ? const Color(0xFFB54745) : HululDesign.clientInk,
              fontWeight: error ? FontWeight.w700 : FontWeight.w400,
            ),
          );
    return HululPanel(
      key: const Key('arr-profile'),
      color: HululDesign.clientSurface,
      borderColor: error ? const Color(0xFFB54745) : HululDesign.clientLine,
      padding: const EdgeInsets.all(14),
      child: ready
          ? Row(children: [
              avatar,
              const SizedBox(width: 12),
              Expanded(child: info),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => context.push('/profile'),
                child: Text(t.profileEdit),
              ),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                avatar,
                const SizedBox(width: 12),
                Expanded(child: info),
              ]),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('arr-fill-profile'),
                style: FilledButton.styleFrom(
                  backgroundColor: HululDesign.clientPrimary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => context.push('/profile'),
                child: Text(t.profileFill),
              ),
            ]),
    );
  }
}

/// The place selected from the service directory.
class _WishedPlaceCard extends StatelessWidget {
  const _WishedPlaceCard({required this.text, required this.onRemove});

  final String text;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return HululPanel(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 4, 10),
      color: HululDesign.clientRaised,
      borderColor: HululDesign.clientLine,
      child: Row(children: [
        const Icon(Icons.place_outlined, color: HululDesign.clientPrimary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.arrWishedPlace,
                style: const TextStyle(fontSize: 11, color: HululDesign.clientMuted)),
            Text(
              text,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                  color: HululDesign.clientInk, fontWeight: FontWeight.w700),
            ),
          ]),
        ),
        IconButton(
          tooltip: t.attRemove,
          onPressed: onRemove,
          icon: const Icon(Icons.close, color: HululDesign.clientMuted),
        ),
      ]),
    );
  }
}

/// Explains when the office may act on the client's behalf.
class _VollmachtHint extends StatelessWidget {
  const _VollmachtHint();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return HululPanel(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 6, 10),
      color: HululDesign.clientRaised,
      borderColor: HululDesign.clientRaised,
      child: Row(children: [
        const Icon(Icons.verified_user_outlined, color: HululDesign.clientPrimary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            t.arrVollmachtHint,
            style: const TextStyle(fontSize: 12, height: 1.5, color: HululDesign.clientInk),
          ),
        ),
        TextButton(
          key: const Key('arr-vollmacht'),
          onPressed: () => context.push('/vollmacht'),
          child: Text(t.arrVollmachtBtn),
        ),
      ]),
    );
  }
}

/// Selectable option used by the appointment-arrangement flow.
class _ArrangeChoice extends StatelessWidget {
  const _ArrangeChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.expand = false,
  });

  final bool expand;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? HululDesign.clientPrimaryDeep : HululDesign.clientInk;
    return Material(
      color: selected ? HululDesign.clientRaised : HululDesign.clientSurface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? HululDesign.clientPrimary : HululDesign.clientLine,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18,
                    color: selected ? HululDesign.clientPrimary : HululDesign.clientMuted),
                const SizedBox(width: 6),
              ],
              if (expand)
                Flexible(child: Text(label, textAlign: TextAlign.center, style: TextStyle(
                  color: fg, fontWeight: FontWeight.w700, fontSize: 13,
                )))
              else
                Text(label, style: TextStyle(
                  color: fg, fontWeight: FontWeight.w700, fontSize: 13,
                )),
              if (selected && icon == null) ...[
                const SizedBox(width: 6),
                const Icon(Icons.check, size: 16, color: HululDesign.clientPrimary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
