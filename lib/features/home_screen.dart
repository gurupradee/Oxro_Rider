import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';

import '../data/models.dart';
import '../data/demo_daily_incentives.dart';
import '../ui/home_daily_target_tracker.dart';
import '../data/partner_controller.dart';
import '../ui/components.dart';
import '../ui/home_promo_carousel.dart';
import '../ui/theme.dart';
import 'orders_screen.dart';
import 'account/incentives_screen.dart';
import 'account/referral_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.header,
    required this.onShifts,
    required this.onDelivery,
    required this.onEarnings,
    this.isActive = true,
  });
  final PartnerController controller;
  final Widget header;
  final VoidCallback onShifts;
  final VoidCallback onDelivery;
  final VoidCallback onEarnings;
  final bool isActive;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _selected;
  Set<String> _seen = {};
  int _direction = 1;
  double _drag = 0;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<DateTime>(
    valueListenable: widget.controller.clock,
    builder: (context, now, _) {
      final controller = widget.controller;
      final state = controller.snapshot!;
      final online = state.onlineAt(now);
      final currentSlot = online
          ? state.session!.booking
          : state.openBookingAt(now);
      final upcomingSlot = currentSlot == null
          ? state.nextBookingAfter(now)
          : null;
      final timeSlot = currentSlot ?? _lastWorkedShift(state, now);
      final offers = controller.availableOffers(now);
      final showCashLimit =
          online && controller.canReceiveOffers &&
          state.active == null &&
          state.offers.any(
            (offer) =>
                !offer.order.prepaid &&
                now.isBefore(offer.expiresAt) &&
                offer.order.total >
                    state.codHeadroomFor(state.walletBalances()),
          );
      final ids = offers.map((offer) => offer.order.id).toSet();
      final newest = offers.where((offer) => !_seen.contains(offer.order.id));
      if (newest.isNotEmpty) {
        _selected = newest.last.order.id;
        _direction = 1;
      }
      _seen = ids;
      final index = offers.indexWhere((offer) => offer.order.id == _selected);
      final current = index < 0 ? 0 : index;
      void move(int delta) {
        final target = current + delta;
        if (target < 0 || target >= offers.length) return;
        setState(() {
          _direction = delta;
          _selected = offers[target].order.id;
        });
      }

      final forthcoming = state.eligibleOffers.where(
        (offer) => offer.opensAt.isAfter(now),
      );
      final nextIn = !controller.canReceiveOffers || forthcoming.isEmpty
          ? null
          : forthcoming.first.opensAt.difference(now).inSeconds + 1;
      final trips = state.receiptsFor(now, includeSamples: false).length;
      return CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          // This is the same scrollable area as the Home cards.
          // Scrolling down naturally moves the navy rider bar off-screen.
          SliverToBoxAdapter(child: widget.header),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (state.active case final active?)
                  ActiveOrderCard(active, onDelivery: widget.onDelivery)
                else if (!online && currentSlot == null && upcomingSlot == null)
                  EmptyPanel(
                    Icons.power_settings_new,
                    'You’re currently offline',
                    state.bookings.isEmpty
                        ? 'Book a shift and go online during its scheduled time.'
                        : 'Your booked slots have ended. Book your next shift.',
                    action: TextButton(
                      onPressed: widget.onShifts,
                      child: const OxroText('Book Slots'),
                    ),
                  )
                else if (offers.isNotEmpty)
                  GestureDetector(
                    onHorizontalDragStart: (_) => _drag = 0,
                    onHorizontalDragUpdate: (event) => _drag += event.delta.dx,
                    onHorizontalDragEnd: (_) {
                      if (_drag.abs() >= 40) move(_drag < 0 ? 1 : -1);
                    },
                    child: Panel(
                      outline: context.colors.primary,
                      borderWidth: 2,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              _QueueButton(
                                icon: Icons.chevron_left,
                                text: 'Prev',
                                onPressed: current > 0 ? () => move(-1) : null,
                              ),
                              Expanded(
                                child: Muted(
                                  'Order ${current + 1} of ${offers.length}'
                                  '${nextIn == null ? '' : ' · Next in ${nextIn}s'}',
                                  align: TextAlign.center,
                                ),
                              ),
                              _QueueButton(
                                icon: Icons.chevron_right,
                                text: 'Next',
                                trailing: true,
                                onPressed: current < offers.length - 1
                                    ? () => move(1)
                                    : null,
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 230),
                            transitionBuilder: (child, animation) => SlideTransition(
                              position:
                                  Tween(
                                    begin: Offset(.13 * _direction, 0),
                                    end: Offset.zero,
                                  ).animate(
                                    CurvedAnimation(
                                      parent: animation,
                                      curve: Curves.easeOut,
                                    ),
                                  ),
                              child: FadeTransition(opacity: animation, child: child),
                            ),
                            child: OrderOfferContent(
                              key: ValueKey(offers[current].order.id),
                              offer: offers[current],
                              now: now,
                              controller: controller,
                              onAccepted: widget.onDelivery,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (online && nextIn != null)
                  EmptyPanel(
                    Icons.hourglass_top,
                    'Waiting for the next offer',
                    'Available in ${nextIn}s.',
                  )
                else if (online)
                  EmptyPanel(
                    Icons.delivery_dining,
                    controller.canReceiveOffers ? 'You’re ready for orders' : 'Waiting for orders',
                    controller.canReceiveOffers
                        ? 'Load a fresh demo queue to try another delivery.'
                        : controller.deviceReadiness?.problems.firstOrNull ??
                            'Checking device readiness…',
                    action: FilledButton.tonal(
                      onPressed: controller.busy || !controller.canReceiveOffers
                          ? null
                          : () => runAction(
                              context,
                              controller,
                              controller.refreshOffers,
                            ),
                      child: const OxroText('Load Demo Orders'),
                    ),
                  ),
                if (showCashLimit) ...[
                  gap16,
                  Panel(
                    padding: EdgeInsets.zero,
                    child: IconTile(
                      Icons.payments_outlined,
                      'COD order over cash limit',
                      'Deposit cash in Earnings to free up your COD limit.',
                      onTap: widget.onEarnings,
                    ),
                  ),
                ],
                if (timeSlot != null) ...[
                  if (online || state.active != null || currentSlot == null)
                    gap16,
                  _ShiftOnlineTimePanel(
                    booking: timeSlot,
                    elapsed: state.onlineTimeFor(timeSlot, now),
                    online: online,
                    ended: currentSlot == null,
                  ),
                ],
                if (upcomingSlot != null) ...[
                  if (timeSlot != null || state.active != null) gap16,
                  _UpcomingSlotPanel(booking: upcomingSlot, now: now),
                ],
                gap16,
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: widget.onEarnings,
                  child: NavyPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Expanded(
                              child: Heading(
                                "Today's Earnings",
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                            Icon(Icons.arrow_outward, size: 19, color: Colors.white),
                          ],
                        ),
                        gap8,
                        Mono(
                          rupees(state.todayTotal(now)),
                          size: 32,
                          color: Colors.white,
                        ),
                        gap12,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _Metric('Trips', '$trips'),
                            const _Metric('Rating', '4.9'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                gap12,
                HomeDailyTargetTracker(
                  progress: DemoDailyIncentives.fromSnapshot(state, now),
                  animate: widget.isActive,
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => IncentivesScreen(controller: controller)),
                  ),
                ),
                gap16,
                HomePromoCarousel(
                  isActive: widget.isActive,
                  onIncentives: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => IncentivesScreen(controller: controller)),
                  ),
                  onReferral: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => const ReferralScreen()),
                  ),
                  onEarnings: widget.onEarnings,
                ),
                gap12,
                Panel(
                  child: Row(
                    children: [
                      Icon(
                        Icons.local_fire_department,
                        color: context.warningAccent,
                      ),
                      const SizedBox(width: 9),
                      const Expanded(
                        child: OxroText(
                          'Dinner peak slot',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const Tag('6–11 PM', tone: TagTone.amber),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      );
    },
  );
}

ShiftBooking? _lastWorkedShift(PartnerSnapshot state, DateTime now) {
  ShiftBooking? last;
  for (final booking in state.bookings) {
    final end = booking.endsAt;
    if (!now.isBefore(end) &&
        (last == null || end.isAfter(last.endsAt)) &&
        state.onlineTimeFor(booking, now) > Duration.zero) {
      last = booking;
    }
  }
  return last;
}

class _ShiftOnlineTimePanel extends StatelessWidget {
  const _ShiftOnlineTimePanel({
    required this.booking,
    required this.elapsed,
    required this.online,
    required this.ended,
  });

  final ShiftBooking booking;
  final Duration elapsed;
  final bool online;
  final bool ended;

  @override
  Widget build(BuildContext context) {
    final status = online
        ? 'ACTIVE BOOKED SLOT'
        : ended
        ? 'LAST WORKED SHIFT'
        : 'SLOT OPEN';
    final total = booking.endsAt.difference(booking.startsAt);
    return Panel(
      outline: online || ended ? null : context.warningAccent,
      borderWidth: online || ended ? 1 : 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tag(
            status,
            tone: ended ? TagTone.neutral : TagTone.green,
            icon: Icons.event_available,
          ),
          gap8,
          Heading(booking.slot.name, size: 18),
          gap4,
          Muted(
            '${dateLabel(booking.startsAt)} · ${booking.slot.time} · ${booking.slot.durationLabel}',
          ),
          gap12,
          const Muted('Online Time'),
          gap4,
          Mono(
            timeLeft(Duration(seconds: elapsed.inSeconds), hours: true),
            size: 26,
            color: online ? context.success : null,
          ),
          gap12,
          LinearProgressIndicator(
            value: (elapsed.inMicroseconds / total.inMicroseconds).clamp(
              0.0,
              1.0,
            ),
            color: context.success,
            backgroundColor: context.successFill,
            borderRadius: BorderRadius.circular(8),
            semanticsLabel: 'Online time as a share of the booked shift',
          ),
          if (!online && !ended) ...[
            gap8,
            const Muted('Tap the Online switch to start or resume your shift.'),
          ],
        ],
      ),
    );
  }
}

class _UpcomingSlotPanel extends StatelessWidget {
  const _UpcomingSlotPanel({required this.booking, required this.now});

  final ShiftBooking booking;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final startsAt = booking.startsAt;
    return Panel(
      outline: context.warningAccent,
      borderWidth: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Tag(
            'BOOKED SLOT',
            tone: TagTone.amber,
            icon: Icons.event_available,
          ),
          gap8,
          Heading(booking.slot.name, size: 18),
          gap4,
          Muted('${dateLabel(startsAt)} · ${booking.slot.time}'),
          gap12,
          const Muted('Opens in'),
          gap4,
          Mono(
            timeLeft(startsAt.difference(now), hours: true),
            size: 26,
            color: context.warning,
          ),
        ],
      ),
    );
  }
}

class _QueueButton extends StatelessWidget {
  const _QueueButton({
    required this.icon,
    required this.text,
    this.trailing = false,
    this.onPressed,
  });
  final IconData icon;
  final String text;
  final bool trailing;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 6),
    ),
    onPressed: onPressed,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!trailing) Icon(icon, size: 17),
        OxroText(text),
        if (trailing) Icon(icon, size: 17),
      ],
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Muted(label, color: Oxro.paleBlue),
      gap4,
      Mono(value, color: Colors.white),
    ],
  );
}

