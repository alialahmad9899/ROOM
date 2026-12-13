import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart' show westernDigits;
import '../../../core/share_link.dart';
import '../../../core/design/hulul_design.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../../consult/data/bookings_repository.dart';
import '../../requests/data/requests_repository.dart';
import '../../requests/data/service_request.dart';
import '../../requests/ui/request_widgets.dart' show formatDate;
import '../../requests/ui/requests_screen.dart' show RequestCard;
import '../../subscription/data/subscription_state.dart';
import '../data/announcements.dart';
import '../domain/office_reports.dart';

/// "قبل 3 ساعات" / "قبل يومين" in plain words, Western digits.
String waitText(AppLocalizations t, Duration d) => d.inHours < 48
    ? t.waitHours(d.inHours < 1 ? 1 : d.inHours)
    : t.waitDays(d.inDays);

// ---- 2) late work ---------------------------------------------------------------

class LateWorkScreen extends ConsumerWidget {
  const LateWorkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final now = DateTime.now();
    final reqs = ref.watch(requestsProvider);
    return Scaffold(
      backgroundColor: HululDesign.officeCanvas,
      appBar: AppBar(
        title: Text(t.lateTitle, style: const TextStyle(
          color: HululDesign.officeInk, fontWeight: FontWeight.w800,
        )),
        backgroundColor: HululDesign.officeCanvas,
        foregroundColor: HululDesign.officeInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: reqs.when(
        loading: () => const LoadingView(),
        error: (_, _) => ErrorView(onRetry: () => ref.invalidate(requestsProvider)),
        data: (list) {
          final late = lateRequests(list, now);
          final avg = averageFirstReply(list, now);
          final staff = staffWork(list, now);
          return ListView(padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 28), children: [
            _Box(children: [
              _Row(Icons.timer_outlined, t.avgReply, avg == null ? '–' : waitText(t, avg)),
              _Row(Icons.warning_amber_rounded, t.lateCount, westernDigits('${late.length}'),
                  color: late.isEmpty ? HululDesign.officeSuccess : Color(0xFFB54745)),
            ]),
            const SizedBox(height: 14),
            HululSectionHeading(title: t.lateListTitle, color: HululDesign.officeInk),
            const SizedBox(height: 8),
            if (late.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(t.lateNone,
                    key: const Key('late-none'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: HululDesign.officeSuccess, fontWeight: FontWeight.w700)),
              ),
            for (final r in late) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(t.lateWaits(waitText(t, now.difference(waitingSince(r)!))),
                    key: ValueKey('late-${r.id}'),
                    style: const TextStyle(color: Color(0xFFB54745), fontWeight: FontWeight.w700)),
              ),
              RequestCard(request: r),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
            HululSectionHeading(title: t.staffWorkTitle, color: HululDesign.officeInk),
            const SizedBox(height: 8),
            _Box(children: [
              if (staff.isEmpty) Text(t.staffWorkNone, style: const TextStyle(color: HululDesign.officeMuted)),
              for (final (name, n) in staff)
                _Row(Icons.badge_outlined, name.isEmpty ? t.staffUnnamed : name, t.staffLines(n)),
            ]),
          ]);
        },
      ),
    );
  }
}

// ---- 3) money -------------------------------------------------------------------

class MoneyScreen extends ConsumerStatefulWidget {
  const MoneyScreen({super.key});

  @override
  ConsumerState<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends ConsumerState<MoneyScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final reqs = ref.watch(requestsProvider).value ?? const <ServiceRequest>[];
    final books = ref.watch(bookingsProvider).value ?? const [];
    final rows = monthPayments(reqs, books, _month.year, _month.month);
    final sum = rows.fold<int>(0, (s, r) => s + r.cents);
    final consult = rows.where((r) => r.kind == PaymentKind.consult).fold<int>(0, (s, r) => s + r.cents);
    final subs = summarizeSubscriptions(ref.watch(allSubscriptionsProvider).value ?? const [], DateTime.now());
    final now = DateTime.now();
    final isThis = _month.year == now.year && _month.month == now.month;
    String m(DateTime d) => westernDigits('${d.month.toString().padLeft(2, '0')}/${d.year}');
    return Scaffold(
      backgroundColor: HululDesign.officeCanvas,
      appBar: AppBar(
        title: Text(t.moneyTitle, style: const TextStyle(
          color: HululDesign.officeInk, fontWeight: FontWeight.w800,
        )),
        backgroundColor: HululDesign.officeCanvas,
        foregroundColor: HululDesign.officeInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 28), children: [
        Row(children: [
          IconButton(
            key: const Key('money-prev'),
            tooltip: t.moneyPrev,
            onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
            icon: Icon(
              Directionality.of(context) == TextDirection.rtl ? Icons.chevron_right : Icons.chevron_left,
            ),
          ),
          Expanded(
            child: Text(m(_month),
                key: const Key('money-month'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ),
          IconButton(
            key: const Key('money-next'),
            tooltip: t.moneyNext,
            onPressed: isThis ? null : () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
            icon: Icon(
              Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right,
            ),
          ),
        ]),
        _Box(children: [
          _Row(Icons.euro, t.moneyIncome, westernDigits(euroText(sum)), big: true),
          _Row(Icons.support_agent, t.moneyConsult, westernDigits(euroText(consult))),
          _Row(Icons.description_outlined, t.moneyServices, westernDigits(euroText(sum - consult))),
          _Row(Icons.receipt_long_outlined, t.moneyCount, westernDigits('${rows.length}')),
        ]),
        const SizedBox(height: 10),
        FilledButton.icon(
          key: const Key('money-csv'),
          onPressed: () => _exportCsv(context, rows),
          icon: const Icon(Icons.download_outlined),
          label: Text(t.moneyCsv),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(t.moneyCsvNote,
              style: const TextStyle(color: HululDesign.officeMuted, fontSize: 12, height: 1.4)),
        ),
        const SizedBox(height: 18),
        HululSectionHeading(title: t.subsTitle, color: HululDesign.officeInk),
        const SizedBox(height: 8),
        _Box(children: [
          _Row(Icons.workspace_premium_outlined, t.subsActive, westernDigits('${subs.active}'), big: true),
          _Row(Icons.calendar_month_outlined, t.subsSplit,
              westernDigits(t.subsSplitValue(subs.monthly, subs.yearly))),
          _Row(Icons.family_restroom, t.subsPeople, westernDigits('${subs.people}')),
          _Row(Icons.trending_up, t.subsIncome, westernDigits('${subs.monthlyIncomeEuro} €')),
          _Row(Icons.logout, t.subsEnding, westernDigits('${subs.ending}'),
              color: subs.ending > 0 ? HululDesign.officeWarning : null),
          _Row(Icons.money_off, t.subsUnpaid, westernDigits('${subs.unpaid}'),
              color: subs.unpaid > 0 ? Color(0xFFB54745) : null),
        ]),
        const SizedBox(height: 18),
        HululSectionHeading(title: t.moneyList, color: HululDesign.officeInk),
        const SizedBox(height: 8),
        if (rows.isEmpty) Text(t.moneyNone, style: const TextStyle(color: HululDesign.officeMuted)),
        for (final r in rows.reversed) ...[
          HululPanel(
            padding: EdgeInsets.zero,
            child: ListTile(
              contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 6, 12, 6),
              leading: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: HululDesign.officeRaised,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(
                  r.kind == PaymentKind.consult
                      ? Icons.support_agent
                      : Icons.description_outlined,
                  color: HululDesign.officePrimary,
                  size: 20,
                ),
              ),
              title: Text(
                r.client.isEmpty ? r.what : '${r.client} · ${r.what}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, color: HululDesign.officeInk),
              ),
              subtitle: Text(
                '${formatDate(context, r.at)} · ${r.online ? t.moneyOnline : t.moneyAtOffice}',
              ),
              trailing: Text(
                westernDigits(euroText(r.cents)),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: HululDesign.officePrimaryDeep,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ]),
    );
  }

  Future<void> _exportCsv(BuildContext context, List<PaymentRow> rows) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final mm = _month.month.toString().padLeft(2, '0');
    final csv = paymentsCsv(rows, _month.year, _month.month);
    // BOM so German Excel opens the umlauts right.
    final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(csv)]);
    try {
      await shareFile('Hulul_Zahlungen_${_month.year}-$mm.csv', bytes);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.shareFailed)));
    }
  }
}

// ---- 1) one message to all clients ----------------------------------------------

class AnnounceScreen extends ConsumerStatefulWidget {
  const AnnounceScreen({super.key});

  @override
  ConsumerState<AnnounceScreen> createState() => _AnnounceScreenState();
}

class _AnnounceScreenState extends ConsumerState<AnnounceScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  DateTime? _until;
  bool _tried = false;
  bool _sending = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _pickUntil() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _until ?? now.add(const Duration(days: 7)),
    );
    if (d != null) setState(() => _until = d);
  }

  Future<void> _send() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _tried = true);
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty || _sending) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => Dialog(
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
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: HululDesign.officeRaised,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.campaign_outlined,
                  color: HululDesign.officePrimary,
                  size: 23,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                t.annConfirmTitle,
                style: const TextStyle(
                  color: HululDesign.officeInk,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t.annConfirmBody,
                style: const TextStyle(
                  color: HululDesign.officeMuted,
                  height: 1.5,
                  fontSize: 13,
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
                      key: const Key('ann-confirm'),
                      style: FilledButton.styleFrom(
                        backgroundColor: HululDesign.officePrimary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(t.annSend),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (yes != true) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(announcementsRepositoryProvider)
          .add(title: _title.text.trim(), body: _body.text.trim(), until: _until);
      ref.invalidate(announcementsProvider);
      _title.clear();
      _body.clear();
      setState(() {
        _until = null;
        _tried = false;
      });
      messenger.showSnackBar(SnackBar(content: Text(t.annSent)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.shareFailed)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final past = ref.watch(announcementsProvider).value ?? const <Announcement>[];
    final now = DateTime.now();
    String? need(TextEditingController c) => _tried && c.text.trim().isEmpty ? t.required : null;
    return Scaffold(
      backgroundColor: HululDesign.officeCanvas,
      appBar: AppBar(
        title: Text(t.annTitle, style: const TextStyle(
          color: HululDesign.officeInk, fontWeight: FontWeight.w800,
        )),
        backgroundColor: HululDesign.officeCanvas,
        foregroundColor: HululDesign.officeInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 28), children: [
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: HululDesign.officeRaised,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: HululDesign.officeLine),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.campaign_outlined, color: HululDesign.officePrimary, size: 20),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  t.annHint,
                  style: const TextStyle(color: HululDesign.officeInk, height: 1.45, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        HululPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('ann-title'),
                controller: _title,
                maxLength: 80,
                decoration: InputDecoration(
                  labelText: t.annTitleField,
                  hintText: t.annTitleEx,
                  errorText: need(_title),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('ann-body'),
                controller: _body,
                maxLength: 1000,
                minLines: 3,
                maxLines: 8,
                decoration: InputDecoration(labelText: t.annBodyField, errorText: need(_body)),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: HululDesign.officeRaised,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsetsDirectional.fromSTEB(10, 0, 6, 0),
                  leading: const Icon(Icons.event_outlined, color: HululDesign.officePrimary),
                  title: Text(
                    _until == null
                        ? t.annUntilDefault(Announcement.defaultDays)
                        : t.annUntil(formatDate(context, _until!)),
                    style: const TextStyle(fontSize: 12, color: HululDesign.officeInk),
                  ),
                  trailing: TextButton(
                    onPressed: _pickUntil,
                    child: Text(t.annUntilPick),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const Key('ann-send'),
          onPressed: _sending ? null : _send,
          icon: const Icon(Icons.campaign_outlined),
          label: Text(t.annSend),
        ),
        const SizedBox(height: 22),
        HululSectionHeading(title: t.annPast, color: HululDesign.officeInk),
        const SizedBox(height: 6),
        if (past.isEmpty) Text(t.annNone, style: const TextStyle(color: HululDesign.officeMuted)),
        for (final a in past)
          HululPanel(
            padding: EdgeInsets.zero,
            child: ListTile(
              title: Text(
                a.title,
                style: const TextStyle(fontWeight: FontWeight.w700, color: HululDesign.officeInk),
              ),
              subtitle: Text(
                '${a.body}\n${formatDate(context, a.createdAt)} · ${a.activeOn(now) ? t.annLive : t.annOver}',
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: true,
              trailing: IconButton(
                key: ValueKey('ann-del-${a.id}'),
                tooltip: t.delete,
                icon: const Icon(Icons.delete_outline, color: Color(0xFFB54745)),
                onPressed: () async {
                  await ref.read(announcementsRepositoryProvider).remove(a.id);
                  ref.invalidate(announcementsProvider);
                },
              ),
            ),
          ),
      ]),
    );
  }
}

// ---- small shared pieces --------------------------------------------------------

class _Box extends StatelessWidget {
  const _Box({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => HululPanel(
        color: HululDesign.officeSurface,
        borderColor: HululDesign.officeLine,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(children: children),
      );
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.label, this.value, {this.color, this.big = false});
  final IconData icon;
  final String label;
  final String value;
  final Color? color;
  final bool big;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: (color ?? HululDesign.officePrimary).withValues(alpha: .10),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: color ?? HululDesign.officePrimary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: HululDesign.officeMuted,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color ?? HululDesign.officeInk,
                  fontWeight: FontWeight.w800,
                  fontSize: big ? 23 : 14,
                ),
              ),
            ),
          ],
        ),
      );
}
