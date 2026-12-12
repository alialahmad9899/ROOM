import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../requests/ui/new_request_screen.dart';
import '../domain/renewal_checklist.dart';

String renewLabel(AppLocalizations t, RenewItem i) => switch (i) {
      RenewItem.passport => t.renewPassport,
      RenewItem.permit => t.renewPermit,
      RenewItem.photo => t.renewPhoto,
      RenewItem.registration => t.renewRegistration,
      RenewItem.rent => t.renewRent,
      RenewItem.income => t.renewIncome,
      RenewItem.insurance => t.renewInsurance,
      RenewItem.children => t.renewChildren,
    };

/// Residence permit renewal: the client ticks what they already have, then
/// sends the list to the Hulul office as a request.
class RenewScreen extends StatefulWidget {
  const RenewScreen({super.key, required this.title, required this.expiry});

  final String title;
  final DateTime expiry;

  @override
  State<RenewScreen> createState() => _RenewScreenState();
}

class _RenewScreenState extends State<RenewScreen> {
  final _have = <RenewItem>{};

  void _send() {
    final t = AppLocalizations.of(context);
    final list = renewSummary(
      have: _have,
      arabic: (i) => renewLabel(t, i),
      haveTitle: t.renewHaveTitle,
      missingTitle: t.renewMissingTitle,
    );
    final ends = fmtDate(context, numericDate, widget.expiry);
    context.pushReplacement('/new-request',
        extra: RequestPrefill(
          title: widget.title,
          details: '${t.renewDetails(ends)}\n\n$list',
          deadline: widget.expiry.isAfter(DateTime.now()) ? widget.expiry : null,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.renewListTitle)),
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
              const Icon(Icons.fact_check_outlined, color: AppColors.primary, size: 21),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  t.renewIntro,
                  style: const TextStyle(
                    height: 1.55,
                    color: AppColors.ink,
                    fontSize: AppText.s,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (var index = 0; index < RenewItem.values.length; index++) ...[
              CheckboxListTile(
                key: ValueKey('renew-${RenewItem.values[index].name}'),
                controlAffinity: ListTileControlAffinity.leading,
                value: _have.contains(RenewItem.values[index]),
                onChanged: (v) => setState(
                  () => v == true
                      ? _have.add(RenewItem.values[index])
                      : _have.remove(RenewItem.values[index]),
                ),
                // Owner 2026-12-06: only the chosen language on screen.
                title: Text(
                  renewLabel(t, RenewItem.values[index]),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (index != RenewItem.values.length - 1)
                const Divider(indent: 16, endIndent: 16, height: 1),
            ],
          ]),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(AppRadius.tile),
          ),
          child: Row(
            children: [
              const Icon(Icons.checklist_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  t.renewCount(
                    westernDigits('${_have.length}'),
                    westernDigits('${RenewItem.values.length}'),
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.warningSoft,
            borderRadius: BorderRadius.circular(AppRadius.button),
            border: Border.all(color: AppColors.warning.withValues(alpha: .18)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, color: AppColors.warning, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.renewNote,
                  style: const TextStyle(
                    fontSize: AppText.s,
                    color: AppColors.warning,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.l),
        FilledButton.icon(
          key: const Key('renew-send'),
          onPressed: _send,
          icon: const Icon(Icons.send),
          label: Text(t.renewSend),
        ),
      ]),
    );
  }
}
