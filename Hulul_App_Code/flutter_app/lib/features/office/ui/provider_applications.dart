import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/hulul_design.dart';
import '../../../core/format.dart';
import '../../../core/server_config.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/auth_repository.dart';
import '../../documents/ui/attachments_widgets.dart' show AttachmentsList;
import '../../providers/data/provider_application.dart';
import '../../providers/data/supabase_providers.dart';
import '../../providers/ui/provider_screen.dart'
    show providerKindLabel, languageLabel, levelLabel;

/// Partner sign-ups waiting for a decision. Lives in the admin app's
/// settings (round 13: the separate office board is gone).
class ProviderApplications extends ConsumerWidget {
  const ProviderApplications({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!serverConfigured || !ref.watch(isStaffProvider)) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final list = ref.watch(officeApplicationsProvider).value ?? const <ProviderApplication>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HululSectionHeading(
          title: t.officeProviders,
          color: HululDesign.officeInk,
          mutedColor: HululDesign.officeMuted,
        ),
        if (list.isEmpty)
          HululPanel(
            color: HululDesign.officeSurface,
            borderColor: HululDesign.officeLine,
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: HululDesign.officeRaised,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.inbox_outlined,
                    color: HululDesign.officeMuted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    t.officeNothing,
                    style: const TextStyle(
                      color: HululDesign.officeMuted,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        for (final application in list) ...[
          HululPanel(
            padding: EdgeInsets.zero,
            color: HululDesign.officeSurface,
            borderColor: HululDesign.officeLine,
            radius: HululDesign.radiusLarge,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(15, 15, 15, 14),
                  decoration: const BoxDecoration(
                    color: HululDesign.officeRaised,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(HululDesign.radiusLarge),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: HululDesign.officeSurface,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: HululDesign.officeLine),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.business_center_outlined,
                          color: HululDesign.officePrimary,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              application.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                height: 1.25,
                                color: HululDesign.officeInk,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              providerKindLabel(t, application.kind),
                              style: const TextStyle(
                                color: HululDesign.officeMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      HululStatusTag(
                        label: t.provPending,
                        foreground: HululDesign.officeWarning,
                        background: HululDesign.officeWarningBg,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          HululStatusTag(
                            label: '${application.city} · ${application.plz}',
                            foreground: HululDesign.officePrimaryDeep,
                            background: HululDesign.officeRaised,
                          ),
                          if (application.sworn)
                            HululStatusTag(
                              label: t.intCertifiedTag,
                              foreground: HululDesign.officePrimaryDeep,
                              background: HululDesign.officeRaised,
                            ),
                          if (application.level != null)
                            HululStatusTag(
                              label: t.levelTag(levelLabel(t, application.level!)),
                              foreground: HululDesign.officePrimaryDeep,
                              background: HululDesign.officeRaised,
                            ),
                        ],
                      ),
                      if (application.phone.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 18,
                              color: HululDesign.officeMuted,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                ltrIsolate(application.phone),
                                style: const TextStyle(
                                  color: HululDesign.officeInk,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (application.languages.isNotEmpty) ...[
                        const SizedBox(height: 11),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.translate_rounded,
                              size: 18,
                              color: HululDesign.officeMuted,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                application.languages
                                    .map((language) => languageLabel(t, language))
                                    .join('، '),
                                style: const TextStyle(
                                  color: HululDesign.officeInk,
                                  fontSize: 13,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (application.about.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          application.about,
                          style: const TextStyle(
                            color: HululDesign.officeInk,
                            fontSize: 13,
                            height: 1.55,
                          ),
                        ),
                      ],
                      if (application.files.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        HululSectionHeading(
                          title: t.provProof,
                          color: HululDesign.officeInk,
                          mutedColor: HululDesign.officeMuted,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          t.provProofHint,
                          style: const TextStyle(
                            color: HululDesign.officeMuted,
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 9),
                        HululPanel(
                          padding: const EdgeInsets.all(10),
                          color: HululDesign.officeRaised,
                          borderColor: HululDesign.officeLine,
                          child: AttachmentsList(
                            files: application.files,
                            office: true,
                          ),
                        ),
                      ],
                      const SizedBox(height: 15),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              key: ValueKey('approve-${application.id}'),
                              style: FilledButton.styleFrom(
                                backgroundColor: HululDesign.officeSuccess,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              onPressed: () => _reviewProviderApplication(
                                context,
                                ref,
                                application,
                                ApplicationStatus.approved,
                                t,
                              ),
                              icon: const Icon(Icons.check_circle_outline_rounded),
                              label: Text(t.provApprove),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: OutlinedButton.icon(
                              key: ValueKey('reject-${application.id}'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFB64F50),
                                side: const BorderSide(color: Color(0xFFE4B9B7)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              onPressed: () => _reviewProviderApplication(
                                context,
                                ref,
                                application,
                                ApplicationStatus.rejected,
                                t,
                              ),
                              icon: const Icon(Icons.close_rounded),
                              label: Text(t.provReject),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 11),
        ],
      ],
    );
  }
}

/// Staff-only review note. The repository stores this in provider_notes,
/// which is not part of the public partner profile or applicant view.
Future<void> _reviewProviderApplication(
  BuildContext context,
  WidgetRef ref,
  ProviderApplication application,
  ApplicationStatus status,
  AppLocalizations t,
) async {
  final controller = TextEditingController();
  String? note;
  try {
    note = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: HululDesign.officeSurface,
        surfaceTintColor: Colors.transparent,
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
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: HululDesign.officeRaised,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      status == ApplicationStatus.approved
                          ? Icons.verified_user_outlined
                          : Icons.fact_check_outlined,
                      color: status == ApplicationStatus.approved
                          ? HululDesign.officeSuccess
                          : HululDesign.officeWarning,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t.noteTag,
                      style: const TextStyle(
                        color: HululDesign.officeInk,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('provider-review-note'),
                controller: controller,
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                decoration: InputDecoration(
                  hintText: t.noteTag,
                  filled: true,
                  fillColor: HululDesign.officeCanvas,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: HululDesign.officeLine),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: HululDesign.officeLine),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: HululDesign.officePrimary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HululDesign.officeInk,
                        side: const BorderSide(color: HululDesign.officeLine),
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: () => Navigator.pop(dialogContext),
                      child: Text(t.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const Key('provider-review-confirm'),
                      style: FilledButton.styleFrom(
                        backgroundColor: status == ApplicationStatus.approved
                            ? HululDesign.officeSuccess
                            : const Color(0xFFB54745),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: () =>
                          Navigator.pop(dialogContext, controller.text.trim()),
                      child: Text(
                        status == ApplicationStatus.approved
                            ? t.provApprove
                            : t.provReject,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  } finally {
    controller.dispose();
  }

  if (note == null) return;
  await decideApplication(
    application.id,
    status,
    note: note,
  );
  ref
    ..invalidate(officeApplicationsProvider)
    ..invalidate(publicPartnersProvider);
}
