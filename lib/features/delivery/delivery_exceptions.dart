import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/models.dart';
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';
import '../../utils/maps_launcher.dart';
import 'delivery_help.dart';

String _elapsed(DateTime now, DateTime start) {
  final seconds = now.difference(start).inSeconds.clamp(0, 999999999).toInt();
  final h = seconds ~/ 3600;
  final m = (seconds ~/ 60) % 60;
  final s = seconds % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

class DeliveryWaitClock extends StatelessWidget {
  const DeliveryWaitClock({super.key, required this.controller, required this.startedAt});
  final PartnerController controller;
  final DateTime startedAt;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<DateTime>(
    valueListenable: controller.clock,
    builder: (_, now, _) => Mono(_elapsed(now, startedAt), size: 30, color: Colors.white),
  );
}

/// Only the operational waiting clock belongs in the pickup screen body.
/// All reporting and cancellation actions live in the top Help menu.
class RestaurantWaitingPanel extends StatelessWidget {
  const RestaurantWaitingPanel({super.key, required this.controller, required this.delivery});
  final PartnerController controller;
  final ActiveDelivery delivery;

  @override
  Widget build(BuildContext context) {
    if (delivery.stage != DeliveryStage.atPickup) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NavyPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [Icon(Icons.timer_outlined, color: Oxro.paleBlue), SizedBox(width: 8), Expanded(child: OxroText('Restaurant waiting time', style: TextStyle(fontWeight: FontWeight.w600)))]),
          gap12,
          if (delivery.restaurantArrivedAt case final started?)
            DeliveryWaitClock(controller: controller, startedAt: started)
          else const Mono('00:00:00', size: 30, color: Colors.white),
          gap4,
          const Muted('Timer stops when pickup is confirmed.', color: Oxro.paleBlue),
        ])),
        gap16,
      ],
    );
  }
}

class CustomerUnavailableScreen extends StatefulWidget {
  const CustomerUnavailableScreen({super.key, required this.controller, required this.orderId});
  final PartnerController controller;
  final String orderId;
  @override
  State<CustomerUnavailableScreen> createState() => _CustomerUnavailableScreenState();
}

class _CustomerUnavailableScreenState extends State<CustomerUnavailableScreen> {
  DeliverySupportIssue _issue = DeliverySupportIssue.customerNotResponding;
  final _note = TextEditingController();
  @override
  void dispose() { _note.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final c = widget.controller;
      final d = c.snapshot?.active;
      if (d == null || d.order.id != widget.orderId || !d.canCancel || !d.hasFood) {
        return Scaffold(appBar: AppBar(title: const OxroText('Customer unavailable')), body: const PageList(children: [Muted('This delivery step has changed. Go back to continue.') ]));
      }
      final o = d.order;
      final started = d.customerWaitStartedAt;
      return Scaffold(
        appBar: AppBar(title: const OxroText('Customer unavailable')),
        body: PageList(children: [
          NavyPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Muted('CUSTOMER ASSISTANCE', color: Oxro.paleBlue), gap8,
            const OxroText('Let’s resolve this delivery', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)), gap8,
            OxroText('${o.customer} · #${o.id}'), gap4,
            Muted(o.dropAddress, color: Oxro.paleBlue),
            if (started != null) ...[gap16, const Muted('WAITING SINCE REPORT', color: Oxro.paleBlue), gap8, DeliveryWaitClock(controller: c, startedAt: started)],
          ])), gap16,
          Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionTitle('Try contacting the customer'), gap8,
            const Muted('Park safely, check delivery instructions and use the contact options in Customer Help.'), gap12,
            OutlinedButton.icon(onPressed: () => showCustomerContactHelp(context, o, d.stage), icon: const Icon(Icons.support_agent_outlined), label: const OxroText('Open contact & location help')),
            OutlinedButton.icon(onPressed: () => MapsLauncher.navigateTo(context, o.dropMapDestination), icon: const Icon(Icons.location_on_outlined), label: const OxroText('Check delivery location')),
          ])), gap16,
          if (started == null) ...[
            const SectionTitle('What happened?'), gap8,
            for (final issue in [DeliverySupportIssue.customerNotResponding, DeliverySupportIssue.deliveryAddress, DeliverySupportIssue.gateEntry])
              Padding(padding: const EdgeInsets.only(bottom: 8), child: ChoiceChip(label: OxroText(issue.label), selected: _issue == issue, onSelected: c.busy ? null : (_) => setState(() => _issue = issue))),
            gap8,
            TextField(controller: _note, enabled: !c.busy, maxLines: 3, maxLength: 300, decoration: const InputDecoration(label: OxroText('Additional details (optional)'))),
            const Muted('Saving a report starts the wait timer. Demo reports stay on this device.'),
          ] else ...[
            Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Tag('Issue reported locally', tone: TagTone.amber), gap8,
              const Muted('No automatic cancellation or delivery confirmation. If the customer responds, resume the order. If delivery is impossible, start the return flow.'),
            ])), gap12,
            OutlinedButton.icon(onPressed: c.busy ? null : () => Navigator.of(context).pushReplacement<void, void>(MaterialPageRoute(builder: (_) => CancelDeliveryScreen(controller: c, orderId: o.id))), icon: const Icon(Icons.assignment_return_outlined), label: const OxroText('Unable to deliver · Request return')),
          ],
        ]),
        bottomNavigationBar: BottomAction(child: FilledButton.icon(
          onPressed: c.busy ? null : () async {
            if (started == null) {
              FocusScope.of(context).unfocus();
              await runAction(context, c, () => c.repository.reportCustomerUnavailable(o.id, d.stage, _issue, note: _note.text.trim()));
            } else {
              final ok = await runAction(context, c, () => c.repository.resolveCustomerWait(o.id, d.stage));
              if (ok && context.mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
            }
          },
          icon: Icon(started == null ? Icons.timer_outlined : Icons.check_circle_outline),
          label: OxroText(started == null ? 'Report issue & start waiting' : 'Issue resolved · Resume delivery'),
        )),
      );
    },
  );
}

class CancelDeliveryScreen extends StatefulWidget {
  const CancelDeliveryScreen({super.key, required this.controller, required this.orderId});
  final PartnerController controller;
  final String orderId;
  @override
  State<CancelDeliveryScreen> createState() => _CancelDeliveryScreenState();
}

class _CancelDeliveryScreenState extends State<CancelDeliveryScreen> {
  String? _reason;
  bool _ack = false;
  final _note = TextEditingController();
  @override
  void dispose() { _note.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final c = widget.controller;
      final d = c.snapshot?.active;
      if (d == null || d.order.id != widget.orderId ||
          (!d.canCancel && !d.canReturnUnpaidCod)) {
        return Scaffold(appBar: AppBar(title: const OxroText('Order status')), body: const PageList(children: [Muted('Order status changed. Go back to continue.') ]));
      }
      final unpaidCod = d.canReturnUnpaidCod;
      final reasons = d.hasFood ? dropoffCancellationReasons : pickupCancellationReasons;
      final reason = unpaidCod ? unpaidCodReturnReason : _reason;
      final valid = _ack &&
          (unpaidCod || reasons.contains(reason)) &&
          (reason != 'Other' || _note.text.trim().isNotEmpty);
      return Scaffold(
        appBar: AppBar(title: OxroText(
          unpaidCod ? 'Return unpaid order' : d.hasFood ? 'Cancel & Return' : 'Cancel Order',
        )),
        body: PageList(children: [
          NavyPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Muted('ORDER #${d.order.id}', color: Oxro.paleBlue), gap8,
            OxroText(d.hasFood ? 'Return the food safely' : 'Cancel before pickup', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), gap8,
            OxroText(d.order.restaurant), gap8,
            Muted(d.hasFood ? 'The order stays active until the restaurant receives the food.' : 'Only use this option if you have not collected the food.', color: Oxro.paleBlue),
          ])), gap16,
          if (unpaidCod) ...[
            Panel(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Heading(unpaidCodReturnReason, size: 16),
                gap8,
                DetailRow('Amount outstanding', rupees(d.order.total)),
                gap4,
                const Muted('If payment may have gone through, check with support before starting the return.'),
              ],
            )),
          ] else ...[
            const SectionTitle('Select a reason'), gap8,
            for (final option in reasons)
              Padding(padding: const EdgeInsets.only(bottom: 8), child: Panel(onTap: c.busy ? null : () => setState(() => _reason = option), child: Row(children: [Icon(_reason == option ? Icons.radio_button_checked : Icons.radio_button_off, color: context.colors.primary), const SizedBox(width: 12), Expanded(child: OxroText(option))]))),
          ],
          gap8,
          TextField(controller: _note, enabled: !c.busy, onChanged: (_) => setState(() {}), maxLines: 3, maxLength: 300, decoration: InputDecoration(labelText: reason == 'Other' ? 'Describe the issue (required)' : 'Additional details (optional)')),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _ack,
            onChanged: c.busy ? null : (value) => setState(() => _ack = value ?? false),
            title: OxroText(
              unpaidCod
                  ? 'The full payment is outstanding and I still have the food to return.'
                  : d.hasFood
                      ? 'I still have the food and will return it to the restaurant.'
                      : 'I confirm that I have not picked up the food.',
            ),
          ),
          const Muted('Local demo only. No customer refund, cancellation fee or rider payout is processed.'),
        ]),
        bottomNavigationBar: BottomAction(child: FilledButton(
          onPressed: !valid || c.busy ? null : () async {
            final ok = await runAction(context, c, () => c.repository.cancelOrReturnDelivery(d.order.id, d.stage, reason!, note: _note.text.trim()));
            if (ok && context.mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
          }, child: OxroText(d.hasFood ? 'Start restaurant return' : 'Confirm cancellation'),
        )),
      );
    },
  );
}

class RestaurantReturnScreen extends StatefulWidget {
  const RestaurantReturnScreen({super.key, required this.controller, required this.delivery});
  final PartnerController controller;
  final ActiveDelivery delivery;
  @override
  State<RestaurantReturnScreen> createState() => _RestaurantReturnScreenState();
}
class _RestaurantReturnScreenState extends State<RestaurantReturnScreen> {
  bool _handedOver = false;
  @override
  Widget build(BuildContext context) {
    final d = widget.delivery;
    final c = widget.controller;
    return Scaffold(
      appBar: AppBar(
        title: const OxroText('Return to restaurant'),
        actions: [DeliveryHelpButton(order: d.order, stage: d.stage)],
      ),
      body: PageList(children: [
        NavyPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.assignment_return_outlined, color: Colors.white, size: 34), gap12,
          const OxroText('Return in progress', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), gap8,
          Muted('Order #${d.order.id} · ${d.returnReason}', color: Oxro.paleBlue),
        ])), gap16,
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Muted('RETURN LOCATION'), gap8, Heading(d.order.restaurant), gap8, OxroText(d.order.pickupAddress), gap12,
          OutlinedButton.icon(onPressed: () => MapsLauncher.navigateTo(context, d.order.pickupMapDestination), icon: const Icon(Icons.navigation_outlined), label: const OxroText('Navigate to restaurant')),
          OutlinedButton.icon(onPressed: () => contactPreview(context, d.order.restaurant), icon: const Icon(Icons.call_outlined), label: const OxroText('Contact restaurant (demo)')),
        ])), gap16,
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionTitle('Return checklist'), gap8,
          const OxroText('1. Keep the food sealed.\n2. Return to the original restaurant.\n3. Hand the order to restaurant staff and confirm below.'), gap12,
          CheckboxListTile(contentPadding: EdgeInsets.zero, value: _handedOver, onChanged: c.busy ? null : (v) => setState(() => _handedOver = v ?? false), title: const OxroText('Food handed back to restaurant staff.')),
          const Muted('Demo self-confirmation. No delivery earnings, COD or incentive credit will be created.'),
        ])),
      ]),
      bottomNavigationBar: BottomAction(child: FilledButton.icon(
        onPressed: !_handedOver || c.busy || !d.canConfirmReturn
            ? null
            : () => runAction(context, c, () => c.repository.confirmRestaurantReturn(d.order.id)),
        icon: const Icon(Icons.check_circle_outline), label: const OxroText('Confirm food returned'),
      )),
    );
  }
}
