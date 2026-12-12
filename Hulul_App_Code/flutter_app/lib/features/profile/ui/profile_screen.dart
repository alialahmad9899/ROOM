import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/missing_fields.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/phone_field.dart';

import '../../../core/drafts.dart';
import '../../../core/form_draft.dart';
import '../../../core/account_gate.dart';
import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/auth_repository.dart';
import '../../requests/ui/request_widgets.dart';
import '../data/profile.dart';
import '../data/profile_repository.dart';
import '../domain/profile_rules.dart';

/// "معلوماتي": name, birth date, phone, insurer (+ optional insurance number).
/// [signup]: the first step of a new account (owner 2026-11-24): only name +
/// phone are a must, then on to [from].
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.signup = false, this.from});

  final bool signup;
  final String? from;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          signup ? t.signupTitle : t.profileTitle,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w800,
          ),
        ),
        automaticallyImplyLeading: !signup,
      ),
      body: ref.watch(profileProvider).when(
            loading: () => const LoadingView(),
            error: (_, _) => ErrorView(onRetry: () => ref.invalidate(profileProvider)),
            data: (p) => _ProfileForm(initial: p, signup: signup, from: from),
          ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.initial, this.signup = false, this.from});

  final Profile initial;
  final bool signup;
  final String? from;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial.name);
  late final (Dial, String) _split = splitPhone(widget.initial.phone);
  late Dial _dial = _split.$1;
  late final _phone = TextEditingController(text: _split.$2);
  late final _insurer = TextEditingController(text: widget.initial.insurer);
  late final _insNo = TextEditingController(text: widget.initial.insuranceNo);
  late final _city = TextEditingController(text: widget.initial.city);
  late DateTime? _birth = widget.initial.birthDate;
  bool _birthError = false;
  bool _saving = false;

  // Round 19: leaving "معلوماتي" keeps what was typed.
  late final FormDraft _draft = FormDraft(
    store: ref.read(draftStoreProvider),
    name: widget.signup ? 'signup' : 'profile',
    fields: {'name': _name, 'phone': _phone, 'insurer': _insurer, 'insNo': _insNo, 'city': _city},
    extra: () => {if (_birth != null) 'birth': _birth!.toIso8601String(), 'dial': _dial.code},
    applyExtra: (x) {
      if (!mounted) return;
      setState(() {
        _birth = DateTime.tryParse('${x['birth'] ?? ''}') ?? _birth;
        _dial = dials.where((d) => d.code == x['dial']).firstOrNull ?? _dial;
      });
    },
  );

  @override
  void initState() {
    super.initState();
    _draft.start(onRestored: () => showDraftRestored(context, _draft));
  }

  @override
  void dispose() {
    _draft.dispose();
    for (final c in [_name, _phone, _insurer, _insNo, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  Profile get _current => Profile(
        name: _name.text,
        birthDate: _birth,
        phone: joinPhone(_dial, _phone.text),
        insurer: _insurer.text,
        insuranceNo: _insNo.text,
        city: _city.text,
      );

  List<ProfileProblem> get _problems => widget.signup
      ? signupProblems(_current,
          now: DateTime.now(),
          needPhone: needsPhone(Uri.tryParse(widget.from ?? '')?.path ?? ''))
      : profileProblems(_current, now: DateTime.now());

  Future<void> _pickBirth() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year - 110),
      lastDate: now,
      initialDate: _birth ?? DateTime(now.year - 30),
      // Typed dates fail in Arabic (intl d‏/M‏/y needs hidden RLM marks; walk
      // 2026-11-26): pick year -> month -> day instead.
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      initialDatePickerMode: DatePickerMode.year,
    );
    if (d != null) {
      setState(() {
        _birth = d;
        _birthError = false;
      });
    }
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = _form.currentState!.validate();
    // Round 18: straight to the first red field.
    if (!ok) scrollToFirstInvalid(_form);
    setState(() => _birthError = _problems.contains(ProfileProblem.birthDate));
    if (!ok || _problems.isNotEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(profileProvider.notifier).save(_current);
      await _draft.done();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(t.profileSaveFailed)));
      return;
    }
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(t.profileSaved)));
    if (widget.signup) {
      context.go(safeFrom(widget.from));
    } else if (context.canPop()) {
      context.pop();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final intro = widget.signup ? t.signupIntro : t.profileIntro;

    InputDecoration inputDecoration(String hint) => InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            color: HululDesign.clientMuted,
            fontSize: 13,
          ),
          filled: true,
          fillColor: HululDesign.clientSurface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: HululDesign.clientLine),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: HululDesign.clientLine),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: HululDesign.clientPrimary,
              width: 1.5,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: HululDesign.clientWarning),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: HululDesign.clientWarning,
              width: 1.5,
            ),
          ),
        );

    Widget field(String title, Widget child) => Padding(
          padding: const EdgeInsets.only(bottom: 17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: HululDesign.clientInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              child,
            ],
          ),
        );

    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 30),
        children: [
          if (ref.watch(authEmailProvider).value == null) ...[
            const LocalNote(),
            const SizedBox(height: 12),
          ],
          HululPanel(
            color: HululDesign.clientPrimaryDeep,
            borderColor: HululDesign.clientPrimaryDeep,
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.person_pin_outlined,
                  color: Color(0xFFD7E6DC),
                  size: 26,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    intro,
                    style: const TextStyle(
                      height: 1.55,
                      fontSize: 13,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          HululSectionHeading(
            title: t.profileTitle,
            color: HululDesign.clientInk,
          ),
          HululPanel(
            padding: const EdgeInsets.fromLTRB(15, 17, 15, 1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                field(
                  t.profileName,
                  TextFormField(
                    key: const Key('pf-name'),
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: inputDecoration(t.profileNameHint),
                    validator: (_) =>
                        _problems.contains(ProfileProblem.name)
                            ? t.profileNameBad
                            : null,
                  ),
                ),
                field(
                  widget.signup
                      ? '${t.profileBirth} (${t.optional})'
                      : t.profileBirth,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      HululPanel(
                        key: const Key('pf-birth'),
                        color: HululDesign.clientSurface,
                        borderColor: _birthError
                            ? HululDesign.clientWarning
                            : HululDesign.clientLine,
                        padding: EdgeInsets.zero,
                        onTap: _pickBirth,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 13,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.cake_outlined,
                                color: HululDesign.clientPrimary,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _birth == null
                                      ? t.pickDate
                                      : fmtDate(context, numericDate, _birth!),
                                  style: TextStyle(
                                    color: _birth == null
                                        ? HululDesign.clientMuted
                                        : HululDesign.clientInk,
                                    fontWeight: _birth == null
                                        ? FontWeight.w500
                                        : FontWeight.w800,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.edit_calendar_outlined,
                                color: HululDesign.clientPrimary,
                                size: 19,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_birthError) ...[
                        const SizedBox(height: 5),
                        Text(
                          t.required,
                          style: const TextStyle(
                            color: HululDesign.clientWarning,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                field(
                  t.profilePhone,
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: TextFormField(
                      key: const Key('pf-phone'),
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: inputDecoration('151 2345678').copyWith(
                        prefixIcon: DialButton(
                          dial: _dial,
                          onChanged: (dial) => setState(() => _dial = dial),
                        ),
                      ),
                      validator: (_) =>
                          _problems.contains(ProfileProblem.phone)
                              ? t.profilePhoneBad
                              : null,
                    ),
                  ),
                ),
                field(
                  t.profileCity,
                  TextFormField(
                    key: const Key('pf-city'),
                    controller: _city,
                    maxLength: 80,
                    buildCounter: _noCounter,
                    decoration: inputDecoration(t.profileCity),
                  ),
                ),
              ],
            ),
          ),

          if (!widget.signup) ...[
            const SizedBox(height: 16),
            HululPanel(
              key: const Key('pf-numbers-hint'),
              color: HululDesign.clientRaised,
              borderColor: HululDesign.clientRaised,
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.pin_outlined,
                    color: HululDesign.clientPrimary,
                    size: 21,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.profileNumbersHint,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: HululDesign.clientInk,
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('pf-numbers-go'),
                          style: TextButton.styleFrom(
                            foregroundColor: HululDesign.clientPrimary,
                            padding: const EdgeInsetsDirectional.only(
                              start: 0,
                              top: 8,
                              bottom: 0,
                            ),
                          ),
                          onPressed: () => context.go('/wallet?tab=numbers'),
                          icon: Icon(
                            Directionality.of(context) == TextDirection.rtl
                                ? Icons.arrow_back
                                : Icons.arrow_forward,
                            size: 18,
                          ),
                          label: Text(
                            t.profileNumbersGo,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          Text(
            t.profilePrivacy,
            style: const TextStyle(
              fontSize: 12,
              color: HululDesign.clientMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('pf-save'),
              style: FilledButton.styleFrom(
                backgroundColor: HululDesign.clientPrimary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: HululDesign.clientRaised,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              onPressed: _saving ? null : _save,
              child: Text(
                widget.signup ? t.signupSave : t.profileSave,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget? _noCounter(BuildContext c, {required int currentLength, required bool isFocused, required int? maxLength}) => null;
