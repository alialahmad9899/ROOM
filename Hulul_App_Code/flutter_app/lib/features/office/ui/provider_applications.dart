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
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: const BoxDecoration(
                    color: AppColors.softBlue,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppRadius.card),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(AppRadius.button),
                          border: Border.all(color: AppColors.line),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(Icons.person_outline, color: AppColors.primary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          a.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: AppText.m,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${providerKindLabel(t, a.kind)} · ${a.city} ${a.plz}',
                        style: const TextStyle(
                          color: AppColors.primaryStrong,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(ltrIsolate(a.phone), style: const TextStyle(color: AppColors.muted)),
                      if (a.about.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(a.about, style: const TextStyle(height: 1.45, color: AppColors.ink)),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            key: ValueKey('approve-${a.id}'),
                            onPressed: () async {
                              await decideApplication(a.id, ApplicationStatus.approved);
                              ref
                                ..invalidate(officeApplicationsProvider)
                                ..invalidate(publicPartnersProvider);
                            },
                            icon: const Icon(Icons.check_circle_outline),
                            label: Text(t.provApprove),
                          ),
                          OutlinedButton.icon(
                            key: ValueKey('reject-${a.id}'),
                            onPressed: () async {
                              await decideApplication(a.id, ApplicationStatus.rejected);
                              ref.invalidate(officeApplicationsProvider);
                            },
                            icon: const Icon(Icons.close),
                            label: Text(t.provReject),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: AppSpace.m),
    ]);
  }
}
