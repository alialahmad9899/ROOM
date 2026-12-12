import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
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
    final date = fmtDate(context, numericDate, widget.expiry);
    final total = RenewItem.values.length;
    final selected = _have.length;
    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(t.renewListTitle),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 28),
        children: [
          Text(
            widget.title,
            style: const TextStyle(
              color: HululDesign.clientInk,
              fontSize: 22,
              height: 1.25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            t.renewDetails(date),
            style: const TextStyle(
              color: HululDesign.clientMuted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 17),
          HululPanel(
            color: HululDesign.clientRaised,
            borderColor: HululDesign.clientLine,
            radius: HululDesign.radiusLarge,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 41,
                  height: 41,
                  decoration: BoxDecoration(
                    color: HululDesign.clientSurface,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.fact_check_outlined,
                    color: HululDesign.clientPrimary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    t.renewIntro,
                    style: const TextStyle(
                      height: 1.55,
                      color: HululDesign.clientInk,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 21),
          HululSectionHeading(
            title: t.renewListTitle,
            description: t.renewCount(
              westernDigits('$selected'),
              westernDigits('$total'),
            ),
            color: HululDesign.clientInk,
            mutedColor: HululDesign.clientMuted,
            trailing: HululStatusTag(
              label: '$selected/$total',
              foreground: HululDesign.clientPrimaryDeep,
              background: HululDesign.clientRaised,
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : selected / total,
              minHeight: 7,
              color: HululDesign.clientPrimary,
              backgroundColor: HululDesign.clientRaised,
            ),
          ),
          const SizedBox(height: 13),
          for (var index = 0; index < total; index++) ...[
            HululPanel(
              key: ValueKey('renew-${RenewItem.values[index].name}'),
              color: _have.contains(RenewItem.values[index])
                  ? HululDesign.clientSuccessBg
                  : HululDesign.clientSurface,
              borderColor: _have.contains(RenewItem.values[index])
                  ? HululDesign.clientSuccess
                  : HululDesign.clientLine,
              radius: HululDesign.radiusMedium,
              padding: const EdgeInsetsDirectional.fromSTEB(10, 2, 12, 2),
              child: CheckboxListTile(
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: HululDesign.clientPrimary,
                value: _have.contains(RenewItem.values[index]),
                onChanged: (value) => setState(
                  () => value == true
                      ? _have.add(RenewItem.values[index])
                      : _have.remove(RenewItem.values[index]),
                ),
                title: Text(
                  renewLabel(t, RenewItem.values[index]),
                  style: TextStyle(
                    color: HululDesign.clientInk,
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: _have.contains(RenewItem.values[index])
                        ? FontWeight.w800
                        : FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 10),
          HululPanel(
            color: HululDesign.clientWarningBg,
            borderColor: HululDesign.clientWarningBg,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: HululDesign.clientWarning,
                  size: 20,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    t.renewNote,
                    style: const TextStyle(
                      fontSize: 12,
                      color: HululDesign.clientWarning,
                      height: 1.55,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 19),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('renew-send'),
              style: FilledButton.styleFrom(
                backgroundColor: HululDesign.clientPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              onPressed: _send,
              icon: const Icon(Icons.send_rounded),
              label: Text(t.renewSend),
            ),
          ),
        ],
      ),
    );
  }}
