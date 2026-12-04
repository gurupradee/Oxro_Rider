import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';
import 'order_history.dart';

import '../data/models.dart';
import '../data/partner_controller.dart';
import '../ui/components.dart';
import '../ui/order_pay_breakdown.dart';
import '../ui/theme.dart';
import 'delivery/delivery_help.dart';

export 'delivery/delivery_help.dart' show contactPreview;

String deliveryLabel(DeliveryStage stage) => switch (stage) {
  DeliveryStage.toPickup => 'HEADING TO PICKUP',
  DeliveryStage.atPickup => 'AT PICKUP',
  DeliveryStage.toCustomer => 'HEADING TO DROP-OFF',
  DeliveryStage.verification => 'VERIFY HANDOVER',
};

String deliveryAction(DeliveryStage stage) => switch (stage) {
  DeliveryStage.toPickup => 'Navigate to Pickup',
  DeliveryStage.atPickup => 'Open Pickup Handover',
  DeliveryStage.toCustomer => 'Navigate to Drop-off',
  DeliveryStage.verification => 'Verify Delivery',
};

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({
    super.key,
    required this.controller,
    this.header,
    required this.onDelivery,
    required this.onReceipt,
    required this.onHome,
  });
  final PartnerController controller;
  final Widget? header;
  final VoidCallback onDelivery;
  final ValueChanged<OrderReceipt> onReceipt;
  final VoidCallback onHome;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  bool _completed = false;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<DateTime>(
    valueListenable: widget.controller.clock,
    builder: (context, now, _) => _buildOrders(context, now),
  );

  Widget _buildOrders(BuildContext context, DateTime now) {
    final controller = widget.controller;
    final state = controller.snapshot!;
    final offers = _completed
        ? const <DeliveryOffer>[]
        : (controller.availableOffers(now).toList()..sort((first, second) {
            final arrival = second.opensAt.compareTo(first.opensAt);
            return arrival == 0
                ? first.order.id.compareTo(second.order.id)
                : arrival;
          }));
    final online = state.onlineAt(now);
    final nextOffer =
        online && controller.canReceiveOffers && offers.isEmpty && !_completed && state.active == null
        ? state.eligibleOffers
              .where((offer) => offer.opensAt.isAfter(now))
              .firstOrNull
        : null;
    return PageList(
      header: widget.header,
      children: [
        SectionTitle(
          'Your Orders',
          trailing: Tag('Today, ${dateLabel(now, 'd MMM')}'),
        ),
        gap12,
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              const ButtonSegment(value: false, label: OxroText('Active')),
              ButtonSegment(
                value: true,
                label: OxroText('History (${state.receipts.length + state.cancelledDeliveries.length})'),
              ),
            ],
            selected: {_completed},
            onSelectionChanged: (selection) =>
                setState(() => _completed = selection.first),
          ),
        ),
        gap16,
        if (_completed) ...[
          OrderHistory(snapshot: state, now: now),
        ] else if (state.active case final active?)
          ActiveOrderCard(active, expanded: true, onDelivery: widget.onDelivery)
        else ...[
          SectionTitle(
            'Order Queue',
            trailing: Tag('${offers.length} available'),
          ),
          gap12,
          if (offers.isNotEmpty)
            for (final offer in offers) ...[
              Panel(
                key: ValueKey(offer.order.id),
                padding: const EdgeInsets.all(10),
                outline: context.colors.primary,
                child: OrderOfferContent(
                  offer: offer,
                  now: now,
                  controller: controller,
                  onAccepted: widget.onDelivery,
                  compact: true,
                ),
              ),
              gap8,
            ]
          else if (nextOffer != null)
            EmptyPanel(
              Icons.hourglass_top,
              'Waiting for the next offer',
              'Available in ${timeLeft(nextOffer.opensAt.difference(now))}.',
            )
          else if (online)
            EmptyPanel(
              Icons.delivery_dining,
              controller.canReceiveOffers ? 'No offers right now' : 'Waiting for orders',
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
            )
          else
            EmptyPanel(
              Icons.power_settings_new,
              'You’re currently offline',
              'Go online during a booked shift to receive offers.',
              action: FilledButton.tonal(
                onPressed: widget.onHome,
                child: const OxroText('Go to Home'),
              ),
            ),
        ],

      ],
    );
  }
}

class OrderHeading extends StatelessWidget {
  const OrderHeading({
    super.key,
    required this.order,
    required this.stage,
    this.compact = false,
  });
  final DeliveryOrder order;
  final String stage;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final photoAndLabels = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AssetPhoto(
          order.image,
          size: compact ? 40 : 48,
          fallback: Icons.restaurant,
        ),
        SizedBox(width: compact ? 8 : 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 5,
                runSpacing: 4,
                children: [
                  Tag(stage),
                  Tag(order.rating, tone: TagTone.amber, icon: Icons.star),
                ],
              ),
              if (!compact) gap4,
              Heading(order.restaurant, size: compact ? 16 : 17),
              if (!compact) gap4,
              Muted(
                '#${order.id} · ${order.itemCount} items · ${order.paymentLabel}',
              ),
            ],
          ),
        ),
      ],
    );
    final payCaption = order.riderPay == null && order.surge > 0
        ? 'Incl. ${rupees(order.surge)} surge'
        : 'Rider pay';
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (constraints.maxWidth < (compact ? 250 : 275) * scale) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              photoAndLabels,
              compact ? gap4 : gap8,
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Mono(rupees(order.payout), size: 20, color: context.success),
                  Muted(payCaption),
                ],
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: photoAndLabels),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Mono(
                  rupees(order.payout),
                  size: compact ? 20 : 23,
                  color: context.success,
                ),
                if (!compact) gap4,
                Muted(payCaption, size: 10),
              ],
            ),
          ],
        );
      },
    );
  }
}

class OrderStops extends StatelessWidget {
  const OrderStops(this.order, {super.key, this.compact = false});
  final DeliveryOrder order;
  final bool compact;

  @override
  Widget build(BuildContext context) => RouteStops(
    pickupTitle: 'Pickup · ${order.pickupKm} km (${order.pickupMinutes} min)',
    pickup: order.pickupAddress,
    dropTitle: 'Drop-off · ${order.totalKm} km total',
    drop: order.dropAddress,
    compact: compact,
  );
}

class OrderOfferContent extends StatelessWidget {
  const OrderOfferContent({
    super.key,
    required this.offer,
    required this.now,
    required this.controller,
    required this.onAccepted,
    this.compact = false,
  });
  final DeliveryOffer offer;
  final DateTime now;
  final PartnerController controller;
  final VoidCallback onAccepted;
  final bool compact;

  Future<void> _respond(BuildContext context, {required bool accept}) async {
    final saved = await runAction(
      context,
      controller,
      () =>
          controller.respondToOffer(offer.order.id, accept: accept),
    );
    if (accept && saved && context.mounted) onAccepted();
  }

  @override
  Widget build(BuildContext context) {
    final order = offer.order;
    final sectionGap = compact ? gap8 : gap12;
    final remaining = offer.expiresAt.difference(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OrderHeading(order: order, stage: 'NEW ORDER', compact: compact),
        if (order.riderPay case final pay?) ...[
          gap8,
          OrderPayBreakdown(pay: pay, compact: true),
        ],
        sectionGap,
        Row(
          children: [
            Expanded(child: Muted('Accept within', color: context.warning)),
            Mono(timeLeft(remaining), color: context.warning),
          ],
        ),
        compact ? gap4 : gap8,
        LinearProgressIndicator(
          value: (remaining.inMilliseconds / 60000).clamp(0, 1).toDouble(),
          minHeight: compact ? 3 : null,
          color: context.warningAccent,
          backgroundColor: context.warningFill,
          borderRadius: BorderRadius.circular(8),
        ),
        sectionGap,
        OrderStops(order, compact: compact),
        sectionGap,
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: controller.busy || !controller.canReceiveOffers
                    ? null
                    : () => _respond(context, accept: false),
                child: const OxroText('Decline'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: controller.busy || !controller.canReceiveOffers
                    ? null
                    : () => _respond(context, accept: true),
                child: const OxroText('Accept Order'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class ActiveOrderCard extends StatelessWidget {
  const ActiveOrderCard(
    this.delivery, {
    super.key,
    required this.onDelivery,
    this.expanded = false,
  });
  final ActiveDelivery delivery;
  final VoidCallback onDelivery;
  final bool expanded;

  @override
  Widget build(BuildContext context) => Panel(
    outline: context.colors.primary,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OrderHeading(
          order: delivery.order,
          stage: delivery.returnPending ? 'RETURN IN PROGRESS' : deliveryLabel(delivery.stage),
        ),
        if (expanded) ...[
          gap12,
          const Muted('ITEMS TO PICK UP'),
          gap4,
          OxroText(delivery.order.itemSummary),
          gap12,
          OrderStops(delivery.order),
        ],
        gap12,
        FilledButton.icon(
          onPressed: onDelivery,
          icon: const Icon(Icons.navigation_outlined),
          label: OxroText(delivery.returnPending ? 'Continue restaurant return' : deliveryAction(delivery.stage)),
        ),
        if (expanded) ...[
          gap8,
          OutlinedButton.icon(
            onPressed: () => contactPreview(context, delivery.order.restaurant),
            icon: const Icon(Icons.call_outlined),
            label: const OxroText('Call Restaurant'),
          ),
        ],
      ],
    ),
  );
}
