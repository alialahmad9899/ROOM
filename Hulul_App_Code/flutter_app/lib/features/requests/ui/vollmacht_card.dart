import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/requests_repository.dart';
import '../data/service_request.dart';
import '../domain/request_rules.dart' show vollmachtMark;

/// "مطلوب منك": the office asked for the power of attorney. One button
/// opens it, one tells the office it is sent.
class VollmachtNeededCard extends ConsumerWidget {
  const VollmachtNeededCard({super.key, required this.request});

  final ServiceRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    return Container(
      key: const Key('vm-needed'),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.priority_high, color: AppColors.error),
          const SizedBox(width: 6),
          Expanded(
            child: Text(t.needsYouTitle,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.error, fontSize: AppText.l)),
          ),
        ]),
        const SizedBox(height: 6),
        Text(t.vmNeededText, style: const TextStyle(height: 1.4, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const Key('vm-open'),
          onPressed: () => context.push('/vollmacht?req=${request.id}'),
          icon: const Icon(Icons.draw_outlined),
          label: Text(t.vmOpenBtn),
        ),
        TextButton(
          key: const Key('vm-sent'),
          onPressed: () => ref
              .read(requestsProvider.notifier)
              .addLine(request.id, by: EntryBy.client, text: '$vollmachtMark ${t.vmDoneLine}'),
          child: Text(t.vmSentBtn),
        ),
      ]),
    );
  }
}
