import '../../../core/server_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/pick_field.dart';
import 'package:material_ui/material_ui.dart';

import 'package:intl/intl.dart';

import '../../../core/berlin_time.dart';
import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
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
    final day = DateTime(_day.year, _day.month, _day.day);
    final existing = ref.watch(busyDayProvider(day)).value ?? const <Booking>[];
    final slots = freeSlots(
      day: _day,
      mode: _mode,
      minutes: _minutes,
      existing: existing,
      now: berlinNow(),
    );
    final ready = _topic != null && _slot != null;

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          t.consultTitle,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(17, 10, 17, 30),
        children: [
          const _ConsultantCard(),
          const SizedBox(height: 21),

          HululSectionHeading(
            title: t.consultHow,
            color: HululDesign.clientInk,
          ),
          Row(
            children: [
              for (final mode in ConsultMode.values) ...[
                Expanded(
                  child: _ChoiceCard(
                    key: ValueKey('mode-${mode.name}'),
                    icon: modeIcon(mode),
                    title: modeLabel(t, mode),
                    sub: mode == ConsultMode.office
                        ? t.modeOfficeSub
                        : t.modeCallSub,
                    selected: _mode == mode,
                    onTap: () => _change(() => _mode = mode),
                  ),
                ),
                if (mode != ConsultMode.values.last)
                  const SizedBox(width: 9),
              ],
            ],
          ),

          const SizedBox(height: 19),
          HululSectionHeading(
            title: t.consultLength,
            color: HululDesign.clientInk,
          ),
          Row(
            children: [
              for (final duration in consultDurations) ...[
                Expanded(
                  child: _ChoiceCard(
                    key: ValueKey('len-$duration'),
                    icon: Icons.timer_outlined,
                    title: t.minutes(duration),
                    sub: euro(context, priceFor(duration)),
                    selected: _minutes == duration,
                    onTap: () => _change(() => _minutes = duration),
                  ),
                ),
                if (duration != consultDurations.last)
                  const SizedBox(width: 9),
              ],
            ],
          ),

          const SizedBox(height: 19),
          HululSectionHeading(
            title: t.consultTopic,
            color: HululDesign.clientInk,
          ),
          HululPanel(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
            child: PickField<ConsultTopic>(
              key: const Key('topic'),
              title: t.consultTopic,
              value: _topic,
              items: [
                for (final topic in ConsultTopic.values)
                  PickItem(topic, topicPickLabel(t, topic)),
              ],
              onChanged: (value) => setState(() => _topic = value),
            ),
          ),

          const SizedBox(height: 19),
          HululSectionHeading(
            title: t.consultDay,
            color: HululDesign.clientInk,
          ),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: consultStripDays + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final inStrip = _day.isBefore(
                  _today().add(const Duration(days: consultStripDays)),
                );
                if (index == consultStripDays) {
                  return _OtherDayTile(
                    key: const ValueKey('day-other'),
                    picked: inStrip ? null : _day,
                    onTap: _pickOtherDay,
                  );
                }
                final selectedDay =
                    _today().add(Duration(days: index));
                return _DayTile(
                  key: ValueKey('day-$index'),
                  day: selectedDay,
                  selected: selectedDay == _day,
                  onTap: () => _change(() => _day = selectedDay),
                );
              },
            ),
          ),

          const SizedBox(height: 19),
          HululSectionHeading(
            title: t.consultTime,
            color: HululDesign.clientInk,
          ),
          if (slots.isEmpty)
            HululPanel(
              color: HululDesign.clientWarningBg,
              borderColor: HululDesign.clientWarningBg,
              child: Text(
                t.noSlots,
                style: const TextStyle(
                  color: HululDesign.clientWarning,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else
            Builder(
              builder: (context) {
                final parts = {for (final slot in slots) dayPart(slot)}.toList()
                  ..sort();
                final selectedPart = parts.contains(_part)
                    ? _part!
                    : (_slot != null ? dayPart(_slot!) : parts.first);
                final shown = [
                  for (final slot in slots)
                    if (dayPart(slot) == selectedPart) slot,
                ];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (parts.length > 1) ...[
                      SegmentedButton<int>(
                        key: const Key('day-part'),
                        segments: [
                          for (final part in parts)
                            ButtonSegment(
                              value: part,
                              label: Text(dayPartLabel(t, part)),
                            ),
                        ],
                        selected: {selectedPart},
                        showSelectedIcon: false,
                        onSelectionChanged: (value) =>
                            setState(() => _part = value.first),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final slot in shown)
                          ChoicePill(
                            key: ValueKey('slot-${hm(context, slot)}'),
                            label: hm(context, slot),
                            selected: _slot == slot,
                            onTap: () => setState(() => _slot = slot),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),

          const SizedBox(height: 20),
          HululPanel(
            color: HululDesign.clientSurface,
            borderColor: HululDesign.clientLine,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HululSectionHeading(
                  title: t.summary,
                  color: HululDesign.clientInk,
                ),
                Text(
                  '${modeLabel(t, _mode)} · ${t.minutes(_minutes)}',
                  style: const TextStyle(
                    color: HululDesign.clientInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (_topic != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    topicLabel(t, _topic!),
                    style: const TextStyle(
                      color: HululDesign.clientMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
                if (_slot != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${dayLabel(context, _slot!)} · ${hm(context, _slot!)}',
                    style: const TextStyle(
                      color: HululDesign.clientMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: HululDesign.clientLine),
                ),
                Row(
                  children: [
                    Text(
                      t.total,
                      style: const TextStyle(
                        color: HululDesign.clientInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      euro(context, priceFor(_minutes)),
                      style: const TextStyle(
                        color: HululDesign.clientPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          HululSectionHeading(
            title: t.planHowPay,
            color: HululDesign.clientInk,
          ),
          if (!paymentsLive && _mode == ConsultMode.call)
            Text(t.payCallLater, key: const Key('pay-call-later'))
          else if (!paymentsLive)
            Text(t.payAtOfficeOnly, key: const Key('pay-office-only'))
          else if (_mode == ConsultMode.office)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final method in PayMethod.values)
                  ChoicePill(
                    key: ValueKey('pay-${method.name}'),
                    label: payMethodLabel(t, method),
                    selected: _pay == method,
                    onTap: () => setState(() => _pay = method),
                  ),
              ],
            )
          else
            Text(t.payRemoteOnly, key: const Key('pay-remote-only')),
          if (paymentsLive || _mode == ConsultMode.office) ...[
            const SizedBox(height: 7),
            Text(
              paymentsLive ? t.payNote : t.payNoteOffice,
              style: const TextStyle(
                fontSize: 11,
                color: HululDesign.clientMuted,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 17),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('book'),
              style: FilledButton.styleFrom(
                backgroundColor: HululDesign.clientPrimary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: HululDesign.clientRaised,
                disabledForegroundColor: HululDesign.clientMuted,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              onPressed: ready && !_saving ? _book : null,
              child: Text(
                ready ? (paymentsLive ? t.bookAndPay : t.bookOnly) : t.pickAll,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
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
    return HululPanel(
      color: HululDesign.clientPrimaryDeep,
      borderColor: HululDesign.clientPrimaryDeep,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0x26FFFFFF),
              borderRadius: BorderRadius.circular(17),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.support_agent,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.consultantName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  t.consultantRole,
                  style: const TextStyle(
                    color: Color(0xFFD7E6DC),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${t.consultantStudy} · ${t.consultantYears(experienceYears(DateTime.now()))}',
                  style: const TextStyle(
                    color: Color(0xFFE1EBE4),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
  Widget build(BuildContext context) => HululPanel(
        color: selected
            ? const Color(0xFFE2ECE4)
            : HululDesign.clientSurface,
        borderColor: selected
            ? HululDesign.clientPrimary
            : HululDesign.clientLine,
        radius: 15,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        onTap: onTap,
        child: Column(
          children: [
            Icon(
              icon,
              color: HululDesign.clientPrimary,
              size: 23,
            ),
            const SizedBox(height: 7),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: HululDesign.clientInk,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              sub,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                color: HululDesign.clientMuted,
                height: 1.3,
              ),
            ),
            if (selected) ...[
              const SizedBox(height: 5),
              const Icon(
                Icons.check_circle,
                color: HululDesign.clientPrimary,
                size: 16,
              ),
            ],
          ],
        ),
      );
}

/// Day box: short weekday on top, day + month below. The selected day uses
/// a light Ice surface with a clear blue border and dark readable text.
class _DayTile extends StatelessWidget {
  const _DayTile({
    super.key,
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => HululPanel(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        radius: 12,
        color: selected
            ? HululDesign.clientPrimaryDeep
            : HululDesign.clientSurface,
        borderColor: selected
            ? HululDesign.clientPrimaryDeep
            : HululDesign.clientLine,
        onTap: onTap,
        child: SizedBox(
          width: 66,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                fmtDate(context, DateFormat.E, day),
                style: TextStyle(
                  fontSize: 11,
                  color: selected
                      ? const Color(0xFFD7E6DC)
                      : HululDesign.clientMuted,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                fmtDate(context, numericDayMonth, day),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : HululDesign.clientInk,
                ),
              ),
            ],
          ),
        ),
      );
}

class _OtherDayTile extends StatelessWidget {
  const _OtherDayTile({super.key, required this.picked, required this.onTap});

  final DateTime? picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final selected = picked != null;
    return SizedBox(
      width: 90,
      child: HululPanel(
        radius: 12,
        color: selected
            ? const Color(0xFFE2ECE4)
            : HululDesign.clientSurface,
        borderColor: selected
            ? HululDesign.clientPrimary
            : HululDesign.clientLine,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.calendar_month,
              size: 20,
              color: HululDesign.clientPrimary,
            ),
            const SizedBox(height: 3),
            Text(
              selected ? fmtDate(context, numericDayMonth, picked!) : t.consultOtherDay,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: HululDesign.clientPrimary,
              ),
            ),
          ],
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
