import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';

import '../data/demo_catalog.dart';
import '../data/models.dart';
import '../data/partner_controller.dart';
import '../ui/components.dart';
import '../ui/theme.dart';
import 'account/incentives_screen.dart';

class ShiftScreen extends StatefulWidget {
  const ShiftScreen({super.key, required this.controller, this.header});
  final PartnerController controller;
  final Widget? header;

  @override
  State<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends State<ShiftScreen> {
  int _selected = 0;
  final Set<String> _pending = {};
  String? _selectionDay;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<DateTime>(
    valueListenable: widget.controller.clock,
    builder: (context, now, _) {
      final controller = widget.controller;
      final day = calendarDay(now, _selected);
      final state = controller.snapshot!;
      final bookings = state.bookingsFor(day);
      final nextDay = calendarDay(day, 1);
      final customBookings =
          state.bookings
              .where(
                (booking) =>
                    booking.slot.isCustom &&
                    booking.startsAt.isBefore(nextDay) &&
                    booking.endsAt.isAfter(day),
              )
              .toList()
            ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
      final bookedCount =
          bookings.where((booking) => !booking.slot.isCustom).length +
          customBookings.length;
      final key = dayKey(day);
      if (_selectionDay != key) { _pending.clear(); _selectionDay = key; }
      bool available(ShiftSlot slot) {
        final candidate = ShiftBooking(slot, key);
        return now.isBefore(candidate.endsAt) && !state.bookings.any(candidate.overlaps);
      }
      _pending.removeWhere((id) => !available(shiftSlots.firstWhere((s) => s.id == id)));
      final chosen = shiftSlots.where((s) => _pending.contains(s.id)).toList();
      final total = chosen.fold<int>(0, (sum, s) => sum + s.length.inMinutes);
      final high = chosen.where((s) => s.surge > 0).length;
      final minutes = total % 60;
      final duration = minutes == 0 ? '${total ~/ 60}h' : '${total ~/ 60}h ${minutes}m';
      final shiftLabel = chosen.length == 1 ? 'shift' : 'shifts';
      return Column(children: [Expanded(child: PageList(
        header: widget.header,
        children: [
          SectionTitle(
            'Book your slots',
            trailing: Tag(
              dateLabel(day, 'MMM yyyy'),
              icon: Icons.calendar_today,
            ),
          ),
          gap16,
          Row(
            children: [
              for (var index = 0; index < 5; index++) ...[
                if (index > 0) const SizedBox(width: 5),
                Expanded(
                  child: _DayPill(
                    day: calendarDay(now, index),
                    today: index == 0,
                    selected: index == _selected,
                    onTap: index >= 3
                        ? null
                        : () => setState(() { _selected = index; _pending.clear(); }),
                  ),
                ),
              ],
            ],
          ),
          gap12,
          const Panel(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 19),
                SizedBox(width: 8),
                Expanded(
                  child: Muted(
                    'Select one or more non-overlapping slots for today or the next two days.',
                  ),
                ),
              ],
            ),
          ),
          gap12,
          Panel(
            padding: EdgeInsets.zero,
            outline: context.warningAccent,
            child: IconTile(
              Icons.more_time_rounded,
              'Book Custom Shift',
              'Choose your start and end time',
              onTap: controller.busy ? null : () => _bookCustom(day, now),
            ),
          ),
          gap24,
          SectionTitle(
            'Shifts for ${_selected == 0 ? 'Today' : dateLabel(day)}',
            trailing: Tag('$bookedCount booked', tone: TagTone.green),
          ),
          gap12,
          for (final booking in [...customBookings, ...bookings.where((b) => !b.slot.isCustom && !shiftSlots.any((s) => s.id == b.slot.id))]) ...[
            _ShiftCard(key: ValueKey(booking.id), booking: booking, booked: true,
              ended: !now.isBefore(booking.endsAt), active: state.onlineAt(now) && state.session?.booking.id == booking.id, controller: controller), gap8,
          ],
          Panel(onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => IncentivesScreen(controller: controller))),
            child: const Row(children: [Icon(Icons.stars_rounded, color: Oxro.orange), SizedBox(width: 10), Expanded(child: Heading('Know the LIVE offers for you', size: 15)), Icon(Icons.chevron_right)])), gap12,
          for (final group in ['Breakfast', 'Lunch', 'Snacks', 'Dinner', 'Late Night']) ...[
            Panel(padding: EdgeInsets.zero, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(color: context.colors.surfaceContainerLow, padding: const EdgeInsets.all(12), child: Heading(group, size: 17)),
              for (final slot in shiftSlots.where((s) => s.name == group)) ...[
                Builder(builder: (context) {
                  final booking = ShiftBooking(slot, key);
                  final booked = bookings.any((b) => b.id == booking.id);
                  final active = state.onlineAt(now) && state.session?.booking.id == booking.id;
                  final ended = !now.isBefore(booking.endsAt);
                  final selected = _pending.contains(slot.id);
                  final conflict = chosen.any((s) => s.id != slot.id && booking.overlaps(ShiftBooking(s, key)));
                  final enabled = !controller.busy && available(slot) && !conflict;
                  final status = active ? 'Active' : ended ? 'Ended' : booked ? 'Booked' : enabled || selected ? '${slot.capacity} slots left' : 'Overlaps / unavailable';
                  return CheckboxListTile(
                    value: booked || selected,
                    onChanged: booked || !enabled ? null : (value) => setState(() { if (value == true) { _pending.add(slot.id); } else { _pending.remove(slot.id); } }),
                    title: OxroText(slot.time, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (slot.surge > 0) const Tag('HIGH EARNINGS', icon: Icons.currency_rupee, tone: TagTone.blue),
                      Muted('${slot.durationLabel} · $status'),
                      if (booked && !ended && !active) TextButton(onPressed: controller.busy ? null : () async {
                        final ok = await confirm(context, 'Cancel this shift?', slot.time, 'Cancel booking');
                        if (ok && context.mounted) await runAction(context, controller, () => controller.repository.setBooking(key, slot.id, false), success: 'Shift cancelled.');
                      }, child: const OxroText('Cancel booking')),
                    ]),
                  );
                }),
                const Divider(height: 1),
              ],
            ])), gap12,
          ],
        ],
      )),
      if (chosen.isNotEmpty) Material(color: context.colors.surfaceContainerLowest, elevation: 6,
        child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (high > 0) const Muted('High earnings slots selected. Complete the shifts to earn benefits.'), gap4,
          Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Heading('${chosen.length} $shiftLabel · $duration', size: 16), if (high > 0) Muted('$high high earnings')])),
            FilledButton(onPressed: controller.busy ? null : () => _bookSelected(day, chosen, duration, high), child: const OxroText('Book'))]),
        ]))),
      ]);
    },
  );

  Future<void> _bookSelected(DateTime day, List<ShiftSlot> chosen, String duration, int high) async {
    final controller = widget.controller;
    final success = await runAction(context, controller, () => controller.repository.bookSlots(dayKey(day), chosen.map((s) => s.id).toList()));
    if (!mounted || !success) return;
    setState(_pending.clear);
    final online = controller.snapshot!.onlineAt(controller.clock.value);
    final open = chosen.map((s) => ShiftBooking(s, dayKey(day))).where((b) => b.isOpenAt(controller.clock.value)).firstOrNull;
    final shiftLabel = chosen.length == 1 ? 'shift' : 'shifts';
    final goOnline = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Column(children: [Icon(Icons.check_circle, color: context.success, size: 64), gap12, Heading('${chosen.length} $shiftLabel booked!')]),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        if (high > 0) const Tag('HIGH EARNINGS unlocked!', tone: TagTone.green, icon: Icons.celebration), gap12,
        DetailRow('Shift login', duration),
        if (open == null) const Muted('Go online when your booked shift begins.'),
      ]), actions: [FilledButton(onPressed: () => Navigator.pop(context, open != null && !online), child: OxroText(open != null && !online ? 'Go online & start earning!' : 'Done'))],
    ));
    if (mounted && goOnline == true && open != null) {
      await runAction(
        context,
        controller,
        () => controller.setDuty(true, bookingId: open.id),
        success: 'You are online.',
      );
    }
  }

  Future<void> _bookCustom(DateTime day, DateTime now) async {
    final controller = widget.controller;
    final slot = await oxroSheet<ShiftSlot>(
      context,
      _CustomShiftForm(
        day: day,
        controller: controller,
        initialStart: day == calendarDay(now)
            ? TimeOfDay.fromDateTime(now)
            : const TimeOfDay(hour: 7, minute: 0),
      ),
    );
    if (!mounted || slot == null) return;
    await runAction(
      context,
      controller,
      () => controller.repository.setBooking(dayKey(day), slot.id, true),
      success: 'Custom shift booked.',
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.day,
    required this.today,
    required this.selected,
    this.onTap,
  });
  final DateTime day;
  final bool today;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ink = selected
        ? context.colors.onPrimary
        : context.colors.onSurfaceVariant;
    return Semantics(
      selected: selected,
      child: Material(
        color: selected
            ? context.colors.primary
            : context.colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                Muted(
                  today ? 'Today' : dateLabel(day, 'EEE'),
                  color: ink,
                  size: 11,
                ),
                gap4,
                Mono('${day.day}', color: ink),
                if (onTap == null) ...[
                  gap4,
                  Icon(Icons.lock_outline, size: 12, color: ink),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShiftCard extends StatelessWidget {
  const _ShiftCard({
    super.key,
    required this.booking,
    required this.booked,
    required this.ended,
    required this.active,
    required this.controller,
  });
  final ShiftBooking booking;
  final bool booked;
  final bool ended;
  final bool active;
  final PartnerController controller;
  ShiftSlot get slot => booking.slot;

  @override
  Widget build(BuildContext context) => Panel(
    outline: booked && !ended ? context.success : null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Heading(slot.name, size: 17)),
            if (slot.surge > 0)
              Tag('+${rupees(slot.surge)}/order', tone: TagTone.amber),
          ],
        ),
        gap4,
        Mono('${slot.time} · ${slot.durationLabel}', size: 12),
        if (slot.isCustom) Muted(dateLabel(booking.startsAt)),
        gap8,
        Row(
          children: [
            Expanded(
              child: Muted(
                active
                    ? 'On duty · Indiranagar'
                    : ended
                    ? (booked ? 'Booked · Indiranagar' : 'Indiranagar')
                    : booked
                    ? 'Confirmed · Indiranagar'
                    : '${slot.capacity} slots left · Indiranagar',
                color: booked && !ended ? context.success : null,
              ),
            ),
            if (active)
              const Tag('Active', tone: TagTone.green)
            else if (ended)
              const Tag('Ended', tone: TagTone.neutral)
            else if (booked)
              OutlinedButton(
                onPressed: controller.busy ? null : () => _update(context),
                child: OxroText(slot.isCustom ? 'Cancel' : 'Booked'),
              )
            else
              FilledButton(
                onPressed: controller.busy ? null : () => _update(context),
                child: const OxroText('Book Slot'),
              ),
          ],
        ),
      ],
    ),
  );

  Future<void> _update(BuildContext context) async {
    final okay = await confirm(
      context,
      booked ? 'Cancel this shift?' : 'Confirm booking?',
      '${slot.name}\n${dateLabel(booking.startsAt)} · ${slot.time} · ${slot.durationLabel}',
      booked ? 'Cancel Booking' : 'Yes, Confirm',
    );
    if (!context.mounted || !okay) return;
    await runAction(
      context,
      controller,
      () => controller.repository.setBooking(booking.day, slot.id, !booked),
      success: booked ? 'Shift cancelled.' : 'Shift booked.',
    );
  }
}

class _CustomShiftForm extends StatefulWidget {
  const _CustomShiftForm({
    required this.day,
    required this.controller,
    required this.initialStart,
  });

  final DateTime day;
  final PartnerController controller;
  final TimeOfDay initialStart;

  @override
  State<_CustomShiftForm> createState() => _CustomShiftFormState();
}

class _CustomShiftFormState extends State<_CustomShiftForm> {
  late TimeOfDay _start = widget.initialStart;
  TimeOfDay? _selectedEnd;
  String? _error;

  TimeOfDay get _end =>
      _selectedEnd ??
      _start.replacing(
        hour: (_start.hour + ShiftSlot.customMinHours) % TimeOfDay.hoursPerDay,
      );

  int _minutes(TimeOfDay time) =>
      time.hour * TimeOfDay.minutesPerHour + time.minute;

  ShiftSlot? get _slot => ShiftSlot.custom(_minutes(_start), _minutes(_end));

  @override
  Widget build(BuildContext context) {
    final slot = _slot;
    final endsAt = slot?.endsOn(widget.day);
    final durationAllowed = slot?.hasAllowedCustomDuration == true;
    final error = durationAllowed
        ? _error
        : ShiftSlot.customDurationRequirement;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Heading('Custom Shift'),
        gap4,
        Muted(dateLabel(widget.day, 'EEEE, d MMM yyyy')),
        gap16,
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              IconTile(
                Icons.schedule_outlined,
                'Start time',
                _start.format(context),
                onTap: () => _pickTime(start: true),
              ),
              const Divider(height: 1),
              IconTile(
                Icons.schedule_outlined,
                'End time',
                endsAt != null && endsAt.day != widget.day.day
                    ? '${_end.format(context)} · ${dateLabel(endsAt)}'
                    : _end.format(context),
                onTap: () => _pickTime(start: false),
              ),
            ],
          ),
        ),
        gap8,
        DetailRow('Duration', slot?.durationLabel ?? '—', emphasis: true),
        gap8,
        Semantics(
          liveRegion: true,
          child: Muted(
            error ?? ShiftSlot.customDurationRequirement,
            color: error == null ? null : context.colors.error,
          ),
        ),
        gap12,
        FilledButton(
          onPressed: durationAllowed ? _confirm : null,
          child: const OxroText('Confirm Custom Shift'),
        ),
      ],
    );
  }

  Future<void> _pickTime({required bool start}) async {
    final time = await showTimePicker(
      context: context,
      helpText: start ? 'Choose start time' : 'Choose end time',
      initialTime: start ? _start : _end,
    );
    if (!mounted || time == null) return;
    setState(() {
      if (start) {
        _start = time;
      } else {
        _selectedEnd = time;
      }
      _error = null;
    });
  }

  void _confirm() {
    final slot = _slot;
    if (slot == null || !slot.hasAllowedCustomDuration) return;
    final controller = widget.controller;
    final booking = ShiftBooking(slot, dayKey(widget.day));
    if (!controller.clock.value.isBefore(booking.endsAt)) {
      setState(() => _error = 'That shift has already ended.');
      return;
    }
    if (controller.snapshot!.bookings.any(booking.overlaps)) {
      setState(() => _error = 'This shift overlaps an existing booking.');
      return;
    }
    Navigator.pop(context, slot);
  }
}
