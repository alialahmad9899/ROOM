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
        Text(t.staffSub, style: const TextStyle(color: AppColors.muted, height: 1.45)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: TextField(
              key: const Key('staff-email'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(hintText: t.staffEmail),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const Key('staff-add'),
            onPressed: _busy || !emailLooksRight(_email.text) ? null : () => _set(_email.text, true),
            child: Text(t.staffAdd),
          ),
        ]),
        const SizedBox(height: 18),
        switch (list) {
          AsyncData(:final value) when value.isEmpty => Text(t.staffNone),
          AsyncData(:final value) => AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                for (final m in value)
                  ListTile(
                    key: ValueKey('staff-${m.id}'),
                    leading: Icon(m.role == 'admin' ? Icons.shield_outlined : Icons.badge_outlined,
                        color: AppColors.navy),
                    title: Text(m.name.isEmpty ? m.email : m.name),
                    subtitle: Text(m.role == 'admin' ? '${m.email} · ${t.staffAdmin}' : m.email,
                        textDirection: TextDirection.ltr),
                    trailing: m.role == 'admin'
                        ? null
                        : TextButton(
                            key: ValueKey('staff-remove-${m.id}'),
                            onPressed: _busy ? null : () => _remove(m),
                            child: Text(t.staffRemove, style: const TextStyle(color: AppColors.error)),
                          ),
                  ),
              ]),
            ),
          AsyncError() => Text(t.staffNeedsServer, style: const TextStyle(color: AppColors.muted)),
          _ => const LoadingView(),
        },
      ]),
    );
  }
}
