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
        Text(t.renewIntro, style: const TextStyle(height: 1.55)),
        const SizedBox(height: 12),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (final i in RenewItem.values)
              CheckboxListTile(
                key: ValueKey('renew-${i.name}'),
                controlAffinity: ListTileControlAffinity.leading,
                value: _have.contains(i),
                onChanged: (v) => setState(() => v == true ? _have.add(i) : _have.remove(i)),
                // Owner 2026-12-06: only the chosen language on screen.
                title: Text(renewLabel(t, i), style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        Text(
            t.renewCount(
                westernDigits('${_have.length}'), westernDigits('${RenewItem.values.length}')),
            style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: AppColors.goldSoft, borderRadius: BorderRadius.circular(AppRadius.button)),
          child: Text(t.renewNote,
              style: const TextStyle(fontSize: AppText.s, color: AppColors.goldInk, height: 1.5)),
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
