import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/auth_repository.dart';
import '../../providers/data/provider_application.dart';
import '../../providers/data/supabase_providers.dart';
import '../../providers/ui/provider_screen.dart' show providerKindLabel;

/// Partner sign-ups waiting for a decision. Lives in the admin app's
/// settings (round 13: the separate office board is gone).
class ProviderApplications extends ConsumerWidget {
  const ProviderApplications({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!serverConfigured || !ref.watch(isStaffProvider)) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final list = ref.watch(officeApplicationsProvider).value ?? const <ProviderApplication>[];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(t.officeProviders, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: AppText.l)),
      const SizedBox(height: 8),
      if (list.isEmpty) Text(t.officeNothing, style: const TextStyle(color: AppColors.muted)),
      for (final a in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${providerKindLabel(t, a.kind)} · ${a.city} ${a.plz} · ${ltrIsolate(a.phone)}',
                  style: const TextStyle(color: AppColors.muted)),
              if (a.about.isNotEmpty) Text(a.about),
              const SizedBox(height: 8),
              Row(children: [
                FilledButton(
                  key: ValueKey('approve-${a.id}'),
                  onPressed: () async {
                    await decideApplication(a.id, ApplicationStatus.approved);
                    ref
                      ..invalidate(officeApplicationsProvider)
                      ..invalidate(publicPartnersProvider);
                  },
                  child: Text(t.provApprove),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  key: ValueKey('reject-${a.id}'),
                  onPressed: () async {
                    await decideApplication(a.id, ApplicationStatus.rejected);
                    ref.invalidate(officeApplicationsProvider);
                  },
                  child: Text(t.provReject),
                ),
              ]),
            ]),
          ),
        ),
      const SizedBox(height: AppSpace.m),
    ]);
  }
}
