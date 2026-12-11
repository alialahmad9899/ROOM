import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/theme/app_theme.dart';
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
      builder: (c) => AlertDialog(
        title: Text(t.staffRemoveAsk(m.name.isEmpty ? m.email : m.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            key: const Key('staff-remove-ok'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(t.staffRemove),
          ),
        ],
      ),
    );
    if (ok == true) await _set(m.email, false);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final list = ref.watch(staffListProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.staffTitle)),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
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
              const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  t.staffSub,
                  style: const TextStyle(color: AppColors.ink, height: 1.45, fontSize: AppText.s),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.staffEmail,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              TextField(
                key: const Key('staff-email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(hintText: t.staffEmail),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                key: const Key('staff-add'),
                onPressed: _busy || !emailLooksRight(_email.text)
                    ? null
                    : () => _set(_email.text, true),
                icon: const Icon(Icons.person_add_alt_1),
                label: Text(t.staffAdd),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        switch (list) {
          AsyncData(:final value) when value.isEmpty => Text(t.staffNone),
          AsyncData(:final value) => AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < value.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 64),
                    ListTile(
                      key: ValueKey('staff-${value[i].id}'),
                      contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 6, 8, 6),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.softBlue,
                          borderRadius: BorderRadius.circular(AppRadius.button),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          value[i].role == 'admin' ? Icons.shield_outlined : Icons.badge_outlined,
                          color: AppColors.primary,
                        ),
                      ),
                      title: Text(
                        value[i].name.isEmpty ? value[i].email : value[i].name,
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
                      ),
                      subtitle: Text(
                        value[i].role == 'admin'
                            ? '${value[i].email} · ${t.staffAdmin}'
                            : value[i].email,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(fontSize: AppText.s, color: AppColors.muted),
                      ),
                      trailing: value[i].role == 'admin'
                          ? null
                          : TextButton(
                              key: ValueKey('staff-remove-${value[i].id}'),
                              onPressed: _busy ? null : () => _remove(value[i]),
                              child: Text(
                                t.staffRemove,
                                style: const TextStyle(color: AppColors.error),
                              ),
                            ),
                    ),
                  ],
                ],
              ),
            ),
          AsyncError() => Text(t.staffNeedsServer, style: const TextStyle(color: AppColors.muted)),
          _ => const LoadingView(),
        },
      ]),
    );
  }
}
