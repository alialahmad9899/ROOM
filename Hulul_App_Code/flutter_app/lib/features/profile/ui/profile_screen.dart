import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/missing_fields.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/phone_field.dart';

import '../../../core/drafts.dart';
import '../../../core/form_draft.dart';
import '../../../core/account_gate.dart';
import '../../../core/format.dart';
import '../../../core/theme/app_theme.dart';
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
      appBar: AppBar(
        title: Text(signup ? t.signupTitle : t.profileTitle),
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
    final label = Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700);
    String? check(ProfileProblem p, String msg) => _problems.contains(p) ? msg : null;

    Widget field(String title, Widget child) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: label),
            const SizedBox(height: 6),
            child,
          ]),
        );

    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.m),
        children: [
          // On the device only while there is no account.
          if (ref.watch(authEmailProvider).value == null) ...[
            const LocalNote(),
            const SizedBox(height: 12),
          ],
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
                const Icon(Icons.person_pin_outlined, color: AppColors.primary, size: 21),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    widget.signup ? t.signupIntro : t.profileIntro,
                    style: const TextStyle(
                      height: 1.5,
                      fontSize: AppText.s,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                field(
                  t.profileName,
                  TextFormField(
                    key: const Key('pf-name'),
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(hintText: t.profileNameHint),
                    validator: (_) => check(ProfileProblem.name, t.profileNameBad),
                  ),
                ),
                field(
                  widget.signup ? '${t.profileBirth} (${t.optional})' : t.profileBirth,
                  Material(
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button),
                      side: BorderSide(color: _birthError ? AppColors.error : AppColors.line),
                    ),
                    child: ListTile(
                      key: const Key('pf-birth'),
                      leading: const Icon(Icons.cake_outlined, color: AppColors.primary),
                      title: Text(
                        _birth == null ? t.pickDate : fmtDate(context, numericDate, _birth!),
                        style: TextStyle(
                          color: _birth == null ? AppColors.muted : AppColors.ink,
                          fontWeight: _birth == null ? FontWeight.w400 : FontWeight.w700,
                        ),
                      ),
                      trailing: const Icon(Icons.edit_calendar_outlined, color: AppColors.primary),
                      onTap: _pickBirth,
                    ),
                  ),
                ),
                if (_birthError)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      t.required,
                      style: const TextStyle(color: AppColors.error, fontSize: AppText.xs),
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
                      decoration: InputDecoration(
                        hintText: '151 2345678',
                        prefixIcon: DialButton(
                          dial: _dial,
                          onChanged: (d) => setState(() => _dial = d),
                        ),
                      ),
                      validator: (_) => check(ProfileProblem.phone, t.profilePhoneBad),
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
                  ),
                ),
              ],
            ),
          ),
          // Owner 2026-11-25: insurer + insurance number left "معلوماتي";
          // they live with the other numbers in أوراقي > أرقامي المهمة
          // (still stored in the profile, so bookings and the card keep them).
          if (!widget.signup) ...[
            Container(
              key: const Key('pf-numbers-hint'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.softBlue,
                borderRadius: BorderRadius.circular(AppRadius.tile),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.pin_outlined, color: AppColors.primary, size: 20),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.profileNumbersHint,
                          style: const TextStyle(
                            fontSize: AppText.s,
                            height: 1.5,
                            color: AppColors.ink,
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('pf-numbers-go'),
                          onPressed: () => context.go('/wallet?tab=numbers'),
                          icon: Icon(
                            Directionality.of(context) == TextDirection.rtl ? Icons.arrow_back : Icons.arrow_forward,
                            size: 18,
                          ),
                          label: Text(t.profileNumbersGo),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 4),
          Text(t.profilePrivacy, style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
          const SizedBox(height: AppSpace.l),
          FilledButton(
            key: const Key('pf-save'),
            onPressed: _saving ? null : _save,
            child: Text(widget.signup ? t.signupSave : t.profileSave),
          ),
        ],
      ),
    );
  }
}

Widget? _noCounter(BuildContext c, {required int currentLength, required bool isFocused, required int? maxLength}) => null;
