import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/design/hulul_design.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/auth_repository.dart';

/// One office account (admin_staff_list, migration 0033).
class StaffMember {
  const StaffMember({required this.id, required this.name, required this.email, required this.role});
  final String id;
  final String name;
  final String email;
  final String role;
}

/// Only the admin (owner) sees and changes the assistants.
final isAdminRoleProvider = Provider<bool>((ref) => ref.watch(myRoleProvider).value == 'admin');

final staffListProvider = FutureProvider.autoDispose<List<StaffMember>>((ref) async {
  if (!ref.watch(isAdminRoleProvider)) return const [];
  final rows = await sb.Supabase.instance.client.rpc('admin_staff_list') as List<dynamic>;
  return [
    for (final r in rows.cast<Map<String, dynamic>>())
      StaffMember(
        id: r['id'] as String,
        name: (r['name'] as String?) ?? '',
        email: (r['email'] as String?) ?? '',
        role: (r['role'] as String?) ?? 'staff',
      )
  ];
});

/// Server answer of admin_set_staff -> text for the owner.
String staffResultText(AppLocalizations t, String r) => switch (r) {
      'ok' => t.staffDone,
      'no_account' => t.staffNoAccount,
      'admin' => t.staffIsAdmin,
      'self' => t.staffSelf,
      _ => t.bkFailed,
    };

/// Owner round 14: "المساعدين" – add by e-mail (full work rights, no staff
/// or money settings), or take the rights back.
class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});

  @override
  ConsumerState<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends ConsumerState<StaffScreen> {
  final _email = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _set(String email, bool on) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final r = await sb.Supabase.instance.client
          .rpc('admin_set_staff', params: {'p_email': email.trim(), 'p_on': on}) as String;
      messenger.showSnackBar(SnackBar(content: Text(staffResultText(t, r))));
      if (r == 'ok') {
        _email.clear();
        ref.invalidate(staffListProvider);
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.staffNeedsServer)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(StaffMember m) async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => Dialog(
        backgroundColor: HululDesign.officeSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: HululDesign.officeLine),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.person_remove_alt_1_outlined,
                color: Color(0xFFB54745),
                size: 30,
              ),
              const SizedBox(height: 12),
              Text(
                t.staffRemoveAsk(m.name.isEmpty ? m.email : m.name),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: HululDesign.officeInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HululDesign.officeInk,
                        side: const BorderSide(color: HululDesign.officeLine),
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(t.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const Key('staff-remove-ok'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFB54745),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(t.staffRemove),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true) await _set(m.email, false);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final list = ref.watch(staffListProvider);
    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: HululDesign.officeCanvas,
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: HululDesign.officeCanvas,
          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: HululDesign.officeLine),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: HululDesign.officeLine),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: HululDesign.officePrimary, width: 1.5),
          ),
        ),
      ),
      child: Scaffold(
      backgroundColor: HululDesign.officeCanvas,
      appBar: AppBar(
        title: Text(t.staffTitle, style: const TextStyle(
          color: HululDesign.officeInk,
          fontWeight: FontWeight.w800,
        )),
        backgroundColor: HululDesign.officeCanvas,
        foregroundColor: HululDesign.officeInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 28),
        children: [
          HululPanel(
            color: HululDesign.officeRaised,
            borderColor: HululDesign.officeRaised,
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline,
                    color: HululDesign.officePrimary, size: 21),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    t.staffSub,
                    style: const TextStyle(
                      color: HululDesign.officeInk,
                      height: 1.5,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          HululSectionHeading(
            title: t.staffAdd,
            color: HululDesign.officeInk,
            mutedColor: HululDesign.officeMuted,
          ),
          HululPanel(
            color: HululDesign.officeSurface,
            borderColor: HululDesign.officeLine,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.staffEmail,
                  style: const TextStyle(
                    color: HululDesign.officeInk,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('staff-email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: t.staffEmail,
                    border: InputBorder.none,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('staff-add'),
                  style: FilledButton.styleFrom(
                    backgroundColor: HululDesign.officePrimary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: _busy || !emailLooksRight(_email.text)
                      ? null
                      : () => _set(_email.text, true),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: Text(t.staffAdd),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          HululSectionHeading(
            title: t.staffTitle,
            color: HululDesign.officeInk,
          ),
          switch (list) {
            AsyncData(:final value) when value.isEmpty => HululPanel(
                color: HululDesign.officeSurface,
                borderColor: HululDesign.officeLine,
                child: Row(
                  children: [
                    const Icon(Icons.group_outlined,
                        color: HululDesign.officeMuted, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        t.staffNone,
                        style: const TextStyle(
                          color: HululDesign.officeMuted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            AsyncData(:final value) => HululPanel(
                color: HululDesign.officeSurface,
                borderColor: HululDesign.officeLine,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < value.length; i++) ...[
                      if (i > 0)
                        const Padding(
                          padding: EdgeInsetsDirectional.only(start: 66, end: 14),
                          child: Divider(height: 1, color: HululDesign.officeLine),
                        ),
                      ListTile(
                        key: ValueKey('staff-${value[i].id}'),
                        contentPadding:
                            const EdgeInsetsDirectional.fromSTEB(13, 7, 9, 7),
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: HululDesign.officeRaised,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            value[i].role == 'admin'
                                ? Icons.shield_outlined
                                : Icons.badge_outlined,
                            color: HululDesign.officePrimary,
                          ),
                        ),
                        title: Text(
                          value[i].name.isEmpty ? value[i].email : value[i].name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: HululDesign.officeInk,
                          ),
                        ),
                        subtitle: Text(
                          value[i].role == 'admin'
                              ? '${value[i].email} · ${t.staffAdmin}'
                              : value[i].email,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            fontSize: 12,
                            color: HululDesign.officeMuted,
                          ),
                        ),
                        trailing: value[i].role == 'admin'
                            ? null
                            : TextButton(
                                key: ValueKey('staff-remove-${value[i].id}'),
                                onPressed:
                                    _busy ? null : () => _remove(value[i]),
                                child: Text(
                                  t.staffRemove,
                                  style: const TextStyle(
                                    color: Color(0xFFB54745),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ],
                ),
              ),
            AsyncError() => HululPanel(
                color: HululDesign.officeSurface,
                borderColor: HululDesign.officeLine,
                child: Text(
                  t.staffNeedsServer,
                  style: const TextStyle(color: Color(0xFFB54745)),
                ),
              ),
            _ => const Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: LoadingView()),
              ),
          },
        ],
      ),
      ),
    );
  }
}
