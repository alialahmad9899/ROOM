import '../../../core/server_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/pick_field.dart';
import 'package:material_ui/material_ui.dart';

import 'package:intl/intl.dart';

import '../../../core/berlin_time.dart';
import '../../../core/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../l10n/app_localizations.dart';
import '../data/booking.dart';
import 'pay_now.dart';
import '../data/bookings_repository.dart';
import '../domain/booking_rules.dart';
import 'consult_labels.dart';

class ConsultScreen extends ConsumerStatefulWidget {
  const ConsultScreen({super.key});

  @override
  ConsumerState<ConsultScreen> createState() => _ConsultScreenState();
}

class _ConsultScreenState extends ConsumerState<ConsultScreen> {
  ConsultMode _mode = ConsultMode.office;
  PayMethod _pay = paymentsLive ? PayMethod.online : PayMethod.office;
  int _minutes = 15;
  ConsultTopic? _topic;
  late DateTime _day = _today();
  DateTime? _slot;

  /// Part of the day shown (owner review: 41 time buttons were too many).
  int? _part;
  bool _saving = false;

  static DateTime _today() {
    final n = berlinNow();
    return DateTime(n.year, n.month, n.day);
  }

  void _change(VoidCallback f) => setState(() {
        f();
        _slot = null; // any change can make the chosen time invalid
      });

  Future<void> _pickOtherDay() async {
    final today = _today();
    final picked = await showDatePicker(
      context: context,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      firstDate: today,
      lastDate: lastBookableDay(today),
      initialDate: _day,
      helpText: AppLocalizations.of(context).consultOtherDay,
    );
    if (picked != null) _change(() => _day = picked);
  }

  Future<void> _book() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final booked = await ref.read(bookingsProvider.notifier).book(
            mode: _mode,
            minutes: _minutes,
            topic: _topic!,
            start: _slot!,
            payMethod: payMethodsFor(_mode).contains(_pay) ? _pay : PayMethod.online);
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(t.bookingSaved)));
      // Online on the server: straight on to the secure payment page.
      if (serverConfigured && paymentsLive && booked.payMethod == PayMethod.online) {
        await payNow(context, booked.id);
        if (!mounted) return;
      }
      // Round 11: straight to the booking's own page (in مواعيدي).
      context.pushReplacement('/booking/${booked.id}');
    } on SlotTakenException {
      ref.invalidate(busyDayProvider);
      setState(() {
        _saving = false;
        _slot = null;
      });
      messenger.showSnackBar(SnackBar(content: Text(t.noSlots)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // Taken times of the day (server: all clients, times only).
    final existing = ref.watch(busyDayProvider(DateTime(_day.year, _day.month, _day.day))).value ??
        const <Booking>[];
    final slots = freeSlots(
        day: _day, mode: _mode, minutes: _minutes, existing: existing, now: berlinNow());
    final ready = _topic != null && _slot != null;
    final label = Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);

    return Scaffold(
      appBar: AppBar(title: Text(t.consultTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.m),
        children: [
          const _ConsultantCard(),
          const SizedBox(height: 18),
          Text(t.consultHow, style: label),
          const SizedBox(height: 8),
          Row(children: [
            for (final m in ConsultMode.values) ...[
              Expanded(
                child: _ChoiceCard(
                  key: ValueKey('mode-${m.name}'),
                  icon: modeIcon(m),
                  title: modeLabel(t, m),
                  // Owner 2026-11-25: call consultations open now (in-app
                  // calls are ready). Until online payment works the office
                  // confirms the booking by hand.
                  sub: m == ConsultMode.office ? t.modeOfficeSub : t.modeCallSub,
                  selected: _mode == m,
                  onTap: () => _change(() => _mode = m),
                ),
              ),
              if (m != ConsultMode.values.last) const SizedBox(width: 10),
            ],
          ]),
          const SizedBox(height: 18),
          Text(t.consultLength, style: label),
          const SizedBox(height: 8),
          Row(children: [
            for (final d in consultDurations) ...[
              Expanded(
                child: _ChoiceCard(
                  key: ValueKey('len-$d'),
                  icon: Icons.timer_outlined,
                  title: t.minutes(d),
                  sub: euro(context, priceFor(d)),
                  selected: _minutes == d,
                  onTap: () => _change(() => _minutes = d),
                ),
              ),
              if (d != consultDurations.last) const SizedBox(width: 10),
            ],
          ]),
          const SizedBox(height: 18),
          Text(t.consultTopic, style: label),
          const SizedBox(height: 8),
          PickField<ConsultTopic>(
            key: const Key('topic'),
            title: t.consultTopic,
            value: _topic,
            items: [for (final c in ConsultTopic.values) PickItem(c, topicPickLabel(t, c))],
            onChanged: (v) => setState(() => _topic = v),
          ),
          const SizedBox(height: 18),
          Text(t.consultDay, style: label),
          const SizedBox(height: 8),
          SizedBox(
            height: 70,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: consultStripDays + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final inStrip = _day.isBefore(_today().add(const Duration(days: consultStripDays)));
                if (i == consultStripDays) {
                  return _OtherDayTile(
                    key: const ValueKey('day-other'),
                    picked: inStrip ? null : _day,
                    onTap: _pickOtherDay,
                  );
                }
                final d = _today().add(Duration(days: i));
                return _DayTile(
                  key: ValueKey('day-$i'),
                  day: d,
                  selected: d == _day,
                  onTap: () => _change(() => _day = d),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Text(t.consultTime, style: label),
          const SizedBox(height: 8),
          if (slots.isEmpty)
            Text(t.noSlots, style: const TextStyle(color: AppColors.muted))
          else ...[
            Builder(builder: (context) {
              final parts = {for (final s in slots) dayPart(s)}.toList()..sort();
              final part = parts.contains(_part)
                  ? _part!
                  : (_slot != null ? dayPart(_slot!) : parts.first);
              final shown = [for (final s in slots) if (dayPart(s) == part) s];
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (parts.length > 1) ...[
                  SegmentedButton<int>(
                    key: const Key('day-part'),
                    segments: [
                      for (final p in parts)
                        ButtonSegment(value: p, label: Text(dayPartLabel(t, p))),
                    ],
                    selected: {part},
                    showSelectedIcon: false,
                    onSelectionChanged: (v) => setState(() => _part = v.first),
                  ),
                  const SizedBox(height: 10),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in shown)
                      ChoicePill(
                    key: ValueKey('slot-${hm(context, s)}'),
                    label: hm(context, s),
                    selected: _slot == s,
                        onTap: () => setState(() => _slot = s),
                      ),
                  ],
                ),
              ]);
            }),
          ],
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.summary, style: label),
                const SizedBox(height: 6),
                Text('${modeLabel(t, _mode)} · ${t.minutes(_minutes)}'),
                if (_topic != null) Text(topicLabel(t, _topic!)),
                if (_slot != null) Text('${dayLabel(context, _slot!)} · ${hm(context, _slot!)}'),
                const Divider(height: 20),
                Row(children: [
                  Text(t.total, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text(euro(context, priceFor(_minutes)),
                      style: const TextStyle(fontSize: AppText.xl, fontWeight: FontWeight.w800)),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Office: the client chooses; remote: online only (owner 2026-11-24).
          Text(t.planHowPay, style: label),
          const SizedBox(height: 8),
          if (!paymentsLive && _mode == ConsultMode.call)
            Text(t.payCallLater, key: const Key('pay-call-later'))
          else if (!paymentsLive)
            Text(t.payAtOfficeOnly, key: const Key('pay-office-only'))
          else if (_mode == ConsultMode.office)
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final p in PayMethod.values)
                ChoicePill(
                  key: ValueKey('pay-${p.name}'),
                  label: payMethodLabel(t, p),
                  selected: _pay == p,
                  onTap: () => setState(() => _pay = p),
                ),
            ])
          else
            Text(t.payRemoteOnly, key: const Key('pay-remote-only')),
          const SizedBox(height: 10),
          if (paymentsLive || _mode == ConsultMode.office)
            Text(paymentsLive ? t.payNote : t.payNoteOffice, style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
          const SizedBox(height: 14),
          FilledButton(
            key: const Key('book'),
            onPressed: ready && !_saving ? _book : null,
            child: Text(ready ? (paymentsLive ? t.bookAndPay : t.bookOnly) : t.pickAll),
          ),
        ],
      ),
    );
  }
}

class _ConsultantCard extends StatelessWidget {
  const _ConsultantCard();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      // Lighter look 2026-12-02: soft blue card instead of the dark gradient.
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(children: [
        const CircleAvatar(
          radius: 28,
          backgroundColor: Colors.white,
          child: Icon(Icons.person, color: AppColors.primary, size: 32),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.consultantName,
                  style: const TextStyle(color: AppColors.ink, fontSize: AppText.l, fontWeight: FontWeight.w700)),
              Text(t.consultantRole, style: const TextStyle(color: AppColors.primary, fontSize: AppText.s)),
              Text('${t.consultantStudy} · ${t.consultantYears(experienceYears(DateTime.now()))}',
                  style: const TextStyle(color: AppColors.muted, fontSize: AppText.xs)),
            ],
          ),
        ),
      ]),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.softBlue : AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.tile),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.line,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              Text(
                sub,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted),
              ),
            ]),
          ),
        ),
      );
}

/// Day box: short weekday on top, day + month below. The selected day uses
/// a light Ice surface with a clear blue border and dark readable text.
class _DayTile extends StatelessWidget {
  const _DayTile({super.key, required this.day, required this.selected, required this.onTap});

  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.softBlue : AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.button),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.button),
        onTap: onTap,
        child: Container(
          width: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.button),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(
              fmtDate(context, DateFormat.E, day),
              style: const TextStyle(fontSize: AppText.s, color: AppColors.muted),
            ),
            const SizedBox(height: 2),
            Text(
              fmtDate(context, numericDayMonth, day),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppText.m,
                fontWeight: FontWeight.w800,
                color: selected ? AppColors.primaryStrong : AppColors.ink,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Last box of the strip: opens a month calendar (up to 2 months ahead).
/// Shows the picked date when it is beyond the strip.
class _OtherDayTile extends StatelessWidget {
  const _OtherDayTile({super.key, required this.picked, required this.onTap});

  final DateTime? picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final selected = picked != null;
    return Material(
      color: selected ? AppColors.softBlue : AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.button),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.button),
        onTap: onTap,
        child: Container(
          width: 90,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.button),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.calendar_month, size: 20, color: AppColors.primary),
            const SizedBox(height: 2),
            Text(
              selected ? fmtDate(context, numericDayMonth, picked!) : t.consultOtherDay,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: AppText.s,
                height: 1.15,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryStrong,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// 0 morning (<12), 1 midday (12-14), 2 afternoon (14-18), 3 evening.
int dayPart(DateTime d) => d.hour < 12 ? 0 : (d.hour < 14 ? 1 : (d.hour < 18 ? 2 : 3));

String dayPartLabel(AppLocalizations t, int p) => switch (p) {
      0 => t.partMorning,
      1 => t.partMidday,
      2 => t.partAfternoon,
      _ => t.partEvening,
    };
