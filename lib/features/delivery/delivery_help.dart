import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/models.dart';
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';
import '../../utils/maps_launcher.dart';
import '../account/help_support_screen.dart' show SupportRequestScreen;
import '../rider_safety_screen.dart';
import 'delivery_exceptions.dart' show CustomerUnavailableScreen, CancelDeliveryScreen;

class DeliveryHelpScope extends InheritedWidget {
  const DeliveryHelpScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final PartnerController controller;

  @override
  bool updateShouldNotify(DeliveryHelpScope oldWidget) =>
      controller != oldWidget.controller;
}

String deliveryHelpTitle(DeliveryStage stage) => switch (stage) {
  DeliveryStage.toPickup || DeliveryStage.atPickup => 'Restaurant Help',
  DeliveryStage.toCustomer => 'Customer Help',
  DeliveryStage.verification => 'Payment & Handover Help',
};

/// The single order-support entry point in the delivery app bar.
class DeliveryHelpButton extends StatelessWidget {
  const DeliveryHelpButton({super.key, required this.order, required this.stage});
  final DeliveryOrder order;
  final DeliveryStage stage;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Help & Support',
    onPressed: () => showDeliveryHelp(context, order, stage),
    icon: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.help_outline, size: 22),
        OxroText('Help', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: IconTheme.of(context).color)),
      ],
    ),
  );
}

Future<void> showDeliveryHelp(
  BuildContext context,
  DeliveryOrder order,
  DeliveryStage stage,
) {
  final scope = context.getInheritedWidgetOfExactType<DeliveryHelpScope>();
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => _DeliveryHelpPage(
        order: order,
        stage: stage,
        controller: scope?.controller,
      ),
    ),
  );
}

Future<void> showCustomerContactHelp(BuildContext context, DeliveryOrder order, DeliveryStage stage) {
  final controller = context.getInheritedWidgetOfExactType<DeliveryHelpScope>()?.controller;
  return Navigator.of(context).push<void>(MaterialPageRoute(
    builder: (_) => _DeliveryIssuePage(order: order, stage: stage,
      issue: DeliverySupportIssue.customerNotResponding, controller: controller),
  ));
}

Future<bool> showCodPaymentHelp(BuildContext context, DeliveryOrder order) async {
  final controller = context.getInheritedWidgetOfExactType<DeliveryHelpScope>()?.controller;
  final retry = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => _DeliveryIssuePage(
        order: order,
        stage: DeliveryStage.verification,
        issue: DeliverySupportIssue.paymentPending,
        controller: controller,
        allowPaymentRetry: true,
      ),
    ),
  );
  return retry ?? false;
}

Future<void> contactPreview(BuildContext context, String name) =>
    oxroSheet<void>(
      context,
      Builder(
        builder: (sheetContext) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Heading(name),
            gap8,
            const Muted('Contact preview · Calls are simulated in the demo.'),
            gap16,
            FilledButton.icon(
              onPressed: () => Navigator.pop(sheetContext),
              icon: const Icon(Icons.done),
              label: const OxroText('Done'),
            ),
          ],
        ),
      ),
    );

String _stageLabel(DeliveryStage stage) => switch (stage) {
  DeliveryStage.toPickup => 'Heading to pickup',
  DeliveryStage.atPickup => 'At the restaurant',
  DeliveryStage.toCustomer => 'Customer drop-off',
  DeliveryStage.verification => 'Handover & payment',
};

bool _isPickup(DeliveryStage stage) =>
    stage == DeliveryStage.toPickup || stage == DeliveryStage.atPickup;

(IconData, String) _topic(DeliverySupportIssue issue) => switch (issue) {
  DeliverySupportIssue.pickupPin => (
    Icons.location_off_outlined,
    'The map pin points to a different location',
  ),
  DeliverySupportIssue.orderNotReady => (
    Icons.schedule_outlined,
    'The restaurant needs more preparation time',
  ),
  DeliverySupportIssue.pickupIdMismatch => (
    Icons.pin_outlined,
    'The pickup ID differs from the package label',
  ),
  DeliverySupportIssue.customerNotResponding => (
    Icons.phone_missed_outlined,
    'You cannot reach the customer at drop-off',
  ),
  DeliverySupportIssue.deliveryAddress => (
    Icons.location_off_outlined,
    'The pin and delivery address differ',
  ),
  DeliverySupportIssue.gateEntry => (
    Icons.door_front_door_outlined,
    'The gate or security desk needs clarification',
  ),
  DeliverySupportIssue.otp => (
    Icons.pin_outlined,
    'The delivery PIN is missing or fails verification',
  ),
  DeliverySupportIssue.paymentPending => (
    Icons.payments_outlined,
    'The order amount is still due',
  ),
  DeliverySupportIssue.upiConfirmation => (
    Icons.qr_code,
    'Check whether the payment has arrived',
  ),
  DeliverySupportIssue.prepaidStatus => (
    Icons.receipt_long_outlined,
    'The payment status appears incorrect',
  ),
  DeliverySupportIssue.restaurantClosed => (
    Icons.archive_outlined,
    'Archived issue',
  ),
};

class _DeliveryHelpPage extends StatelessWidget {
  const _DeliveryHelpPage({
    required this.order,
    required this.stage,
    required this.controller,
  });

  final DeliveryOrder order;
  final DeliveryStage stage;
  final PartnerController? controller;

  Future<void> _openOrderAction(BuildContext context, PartnerController c, Widget page) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
    if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final active = c.snapshot?.active;
    if (active == null || active.order.id != order.id || active.returnPending || active.stage != stage) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([controller]),
    builder: (context, _) {
      final c = controller;
      final active = c?.snapshot?.active;
      final current = active != null && active.order.id == order.id && active.stage == stage ? active : null;
      final returning = current?.returnPending ?? false;
      final pickup = returning || _isPickup(stage);
      final issues = returning || (c != null && current == null)
          ? const <DeliverySupportIssue>[]
          : DeliverySupportIssue.forStage(stage, prepaid: order.prepaid)
              .where((issue) => issue != DeliverySupportIssue.restaurantClosed).toList();
      final saved = controller?.snapshot?.deliverySupportRequests ?? [];
      final orderRequests = saved.reversed.where(
        (item) =>
            item.orderId == order.id &&
            item.issue != DeliverySupportIssue.restaurantClosed &&
            (pickup ? _isPickup(item.stage) : item.stage == stage),
      );
      return _HelpScaffold(
        title: 'Live Order Help',
        children: [
          NavyPanel(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      pickup
                          ? Icons.storefront_outlined
                          : Icons.location_on_outlined,
                      color: Oxro.paleBlue,
                      size: 21,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Muted(returning ? 'Returning to restaurant' : _stageLabel(stage), color: Oxro.paleBlue),
                    ),
                    Mono('#${order.id}', color: Colors.white),
                  ],
                ),
                gap12,
                Heading(
                  pickup ? order.restaurant : order.customer,
                  size: 23,
                  color: Colors.white,
                ),
                gap8,
                Muted(
                  pickup ? order.pickupAddress : order.dropAddress,
                  color: Oxro.paleBlue,
                  size: 13,
                ),
              ],
            ),
          ),
          gap24,
          if (issues.isNotEmpty) ...[
            const SectionTitle('What happened?'),
            gap8,
            Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  // Use the existing wait/report flow for customer problems.
                  // Keep the individual issue pages for map, OTP and payment help.
                  if (current != null && current.hasFood && current.canCancel && c != null) ...[
                    IconTile(
                      Icons.phone_missed_outlined,
                      current.customerWaitStartedAt == null ? 'Customer unavailable / address issue' : 'Customer issue · View waiting timer',
                      'Report a problem, start waiting or resume delivery.',
                      onTap: c.busy ? null : () => _openOrderAction(context, c,
                        CustomerUnavailableScreen(controller: c, orderId: order.id),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                  ],
                  for (final (index, issue) in issues.indexed) ...[
                    if (index > 0) const Divider(height: 1, indent: 60),
                    IconTile(
                      _topic(issue).$1,
                      issue.label,
                      _topic(issue).$2,
                      onTap: () {
                        final page = _DeliveryIssuePage(
                          order: order, stage: stage, issue: issue, controller: controller,
                        );
                        if (c == null) {
                          Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
                        } else {
                          _openOrderAction(context, c, page);
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
          ] else if (returning) ...[
            const Muted('Return already in progress. Complete the handover on the return screen, or contact support if you cannot return the food.'),
          ] else ...[
            const Muted('Order status changed. Go back to the current delivery screen for updated help options.'),
          ],
          if (c != null) ...[
            gap24,
            const SectionTitle('More assistance'),
            gap8,
            Panel(padding: EdgeInsets.zero, child: Column(children: [
              if (current != null && (current.canCancel || current.canReturnUnpaidCod)) ...[
                IconTile(
                  Icons.report_problem_outlined,
                  current.canReturnUnpaidCod
                      ? 'Return unpaid order'
                      : current.hasFood ? 'Cancel & return order' : 'Cancel order',
                  current.hasFood ? 'Start restaurant return if delivery is impossible.' : 'Cancel only if the food has not been collected.',
                  onTap: c.busy ? null : () => _openOrderAction(context, c,
                    CancelDeliveryScreen(controller: c, orderId: order.id),
                  ),
                ),
                const Divider(height: 1, indent: 60),
              ],
              if (current != null && !returning &&
                  (stage == DeliveryStage.toPickup || stage == DeliveryStage.toCustomer)) ...[
                IconTile(
                  Icons.gps_off_outlined,
                  'GPS / arrival verification issue',
                  'Report a wrong pin or inaccurate location. Arrival stays pending until resolved.',
                  onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) =>
                    SupportRequestScreen(controller: c, initialCategory: 'Order & delivery'))),
                ),
                const Divider(height: 1, indent: 60),
              ],
              IconTile(
                Icons.support_agent_outlined,
                'Contact OXRO Support',
                'Write an order-related request. Saved locally in demo mode.',
                onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => SupportRequestScreen(controller: c, initialCategory: current == null ? 'Other / custom request' : 'Order & delivery'))),
              ),
              const Divider(height: 1, indent: 60),
              IconTile(
                Icons.health_and_safety_outlined,
                'Emergency SOS',
                'Accident, unsafe location or emergency assistance.',
                onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => RiderSafetyScreen(controller: c))),
              ),
            ])),
          ],
          if (orderRequests.isNotEmpty) ...[
            gap24,
            const SectionTitle('Saved requests'),
            gap8,
            Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (index, request) in orderRequests.indexed) ...[
                    if (index > 0) const Divider(height: 1, indent: 60),
                    IconTile(
                      Icons.receipt_long_outlined,
                      request.issue.label,
                      '${request.id} · Saved on this device',
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => _SupportReceiptPage(request),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

class _DeliveryIssuePage extends StatefulWidget {
  const _DeliveryIssuePage({
    required this.order,
    required this.stage,
    required this.issue,
    required this.controller,
    this.allowPaymentRetry = false,
  });

  final DeliveryOrder order;
  final DeliveryStage stage;
  final DeliverySupportIssue issue;
  final PartnerController? controller;
  final bool allowPaymentRetry;

  @override
  State<_DeliveryIssuePage> createState() => _DeliveryIssuePageState();
}

class _DeliveryIssuePageState extends State<_DeliveryIssuePage> {
  int? _waitMinutes;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final issue = widget.issue;
    final controller = widget.controller;
    final mapPickup = issue == DeliverySupportIssue.pickupPin;
    final showMap =
        mapPickup ||
        issue == DeliverySupportIssue.deliveryAddress ||
        issue == DeliverySupportIssue.gateEntry;
    final showChat =
        issue == DeliverySupportIssue.customerNotResponding ||
        issue == DeliverySupportIssue.deliveryAddress ||
        issue == DeliverySupportIssue.gateEntry;
    final showCall =
        showChat &&
        !order.prefersNoCalls &&
        (order.customerPhone?.trim().isNotEmpty ?? false);
    final reportWait = issue == DeliverySupportIssue.orderNotReady;
    final nextStep = switch (issue) {
      DeliverySupportIssue.pickupPin =>
        'Open the pickup map and compare the pin with the restaurant address. If they differ, include the correct landmark in your request.',
      DeliverySupportIssue.orderNotReady =>
        'Ask the counter how much longer the order will take. Add the estimated wait to your request.',
      DeliverySupportIssue.pickupIdMismatch =>
        'Ask the counter to match the pickup ID with the package label before handing over the order.',
      DeliverySupportIssue.customerNotResponding =>
        showCall
            ? 'Try calling or messaging the customer. Check the delivery instructions while you wait for a reply.'
            : 'Message the customer and check the delivery instructions while you wait for a reply.',
      DeliverySupportIssue.deliveryAddress =>
        'Compare the drop-off pin with the delivery address. Message the customer for a nearby landmark if needed.',
      DeliverySupportIssue.gateEntry =>
        'Message the customer to confirm which gate, intercom or security desk to use.',
      DeliverySupportIssue.otp =>
        'Ask the customer to check the four-digit delivery PIN in their order.',
      DeliverySupportIssue.paymentPending =>
        'Check the amount due with the customer. You can retry or use another payment method.',
      DeliverySupportIssue.upiConfirmation =>
        'Check for the payment in the receiving account before confirming collection.',
      DeliverySupportIssue.prepaidStatus =>
        'Compare the order payment status with what the customer sees.',
      DeliverySupportIssue.restaurantClosed => 'This issue is archived.',
    };

    return _HelpScaffold(
      title: deliveryHelpTitle(widget.stage),
      action: FilledButton.icon(
        onPressed: controller == null
            ? null
            : () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => _SupportRequestPage(
                    order: order,
                    stage: widget.stage,
                    issue: issue,
                    controller: controller,
                    waitMinutes: _waitMinutes,
                  ),
                ),
              ),
        icon: const Icon(Icons.support_agent_outlined),
        label: OxroText(
          reportWait && _waitMinutes != null
              ? 'Report Wait Time'
              : 'Create Support Request',
        ),
      ),
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Tag('Order #${order.id}', icon: Icons.receipt_long_outlined),
              gap12,
              Heading(issue.label, size: 23),
              gap8,
              OxroText(nextStep),
              if (issue == DeliverySupportIssue.pickupIdMismatch) ...[
                gap8,
                DetailRow('Pickup ID', order.pickupCode ?? order.id),
              ],
              if (showMap) ...[
                gap8,
                DetailRow(
                  mapPickup ? 'Pickup address' : 'Delivery address',
                  mapPickup ? order.pickupAddress : order.dropAddress,
                ),
              ],
              if (widget.stage == DeliveryStage.verification &&
                  issue != DeliverySupportIssue.otp) ...[
                gap8,
                DetailRow('Order amount', rupees(order.total)),
                DetailRow('Payment', order.paymentLabel),
              ],
            ],
          ),
        ),
        if (controller != null &&
            (issue == DeliverySupportIssue.paymentPending ||
                issue == DeliverySupportIssue.upiConfirmation))
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final active = controller.snapshot?.active;
              if (active?.order.id != order.id || active?.canReturnUnpaidCod != true) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Muted('If a UPI debit is pending, check the payment status before retrying or choosing another method.'),
                      if (widget.allowPaymentRetry) ...[
                        gap12,
                        FilledButton.tonalIcon(
                          onPressed: controller.busy ? null : () => Navigator.of(context).pop(true),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const OxroText('Retry or change payment method'),
                        ),
                      ],
                      gap8,
                      OutlinedButton.icon(
                        onPressed: controller.busy ? null : () => _openUnpaidReturn(controller),
                        icon: const Icon(Icons.assignment_return_outlined),
                        label: const OxroText('Return unpaid order'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        if (showMap || showChat) ...[
          gap16,
          if (showMap)
            OutlinedButton.icon(
              onPressed: () => MapsLauncher.navigateTo(
                context,
                mapPickup
                    ? order.pickupMapDestination
                    : order.dropMapDestination,
              ),
              icon: const Icon(Icons.directions_outlined),
              label: OxroText(mapPickup ? 'Open Pickup Map' : 'Open Drop-off Map'),
            ),
          if (showChat) ...[
            if (showMap) gap8,
            OutlinedButton.icon(
              onPressed: controller == null
                  ? null
                  : () => _messageCustomer(controller),
              icon: const Icon(Icons.chat_bubble_outline),
              label: const OxroText('Message Customer'),
            ),
          ],
          if (showCall) ...[
            gap8,
            OutlinedButton.icon(
              onPressed: () => contactPreview(context, order.customer),
              icon: const Icon(Icons.call_outlined),
              label: const OxroText('Call Customer'),
            ),
          ],
        ],
        if (reportWait) ...[
          gap16,
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Heading('Estimated wait', size: 16),
                gap8,
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final minutes in [5, 10, 15, 20, 30])
                      ChoiceChip(
                        label: OxroText('$minutes min'),
                        selected: _waitMinutes == minutes,
                        onSelected: (selected) => setState(() {
                          _waitMinutes = selected ? minutes : null;
                        }),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openUnpaidReturn(PartnerController controller) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CancelDeliveryScreen(
          controller: controller,
          orderId: widget.order.id,
        ),
      ),
    );
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final active = controller.snapshot?.active;
    if (active == null || active.order.id != widget.order.id || active.returnPending) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _messageCustomer(PartnerController controller) async {
    final draft = switch (widget.issue) {
      DeliverySupportIssue.deliveryAddress =>
        'Could you share a nearby landmark for the drop-off?',
      DeliverySupportIssue.gateEntry =>
        'Which gate or security desk should I use?',
      _ =>
        'I’m at the delivery location. Could you reply when you’re available?',
    };
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _HelpMessagePage(
          order: widget.order,
          controller: controller,
          draft: draft,
        ),
      ),
    );
    if (sent == true && mounted) {
      notice(context, 'Message added to Customer Chat.');
    }
  }
}

class _SupportRequestPage extends StatefulWidget {
  const _SupportRequestPage({
    required this.order,
    required this.stage,
    required this.issue,
    required this.controller,
    this.waitMinutes,
  });

  final DeliveryOrder order;
  final DeliveryStage stage;
  final DeliverySupportIssue issue;
  final PartnerController controller;
  final int? waitMinutes;

  @override
  State<_SupportRequestPage> createState() => _SupportRequestPageState();
}

class _SupportRequestPageState extends State<_SupportRequestPage> {
  final _note = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final controller = widget.controller;
    final saved = await runAction(
      context,
      controller,
      () => controller.repository.submitDeliverySupportRequest(
        widget.order.id,
        widget.stage,
        widget.issue,
        note: _note.text.trim(),
        waitMinutes: widget.waitMinutes,
      ),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (!saved || ModalRoute.of(context)?.isCurrent != true) return;
    final request = controller.snapshot!.deliverySupportRequests.last;
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute(builder: (_) => _SupportReceiptPage(request)),
    );
  }

  @override
  Widget build(BuildContext context) => _HelpScaffold(
    title: 'Review Support Request',
    action: FilledButton.icon(
      onPressed: _submitting ? null : _submit,
      icon: const Icon(Icons.send_outlined),
      label: OxroText(_submitting ? 'Saving…' : 'Submit Request'),
    ),
    children: [
      _requestDetails(
        widget.order.id,
        widget.stage,
        widget.issue,
        widget.waitMinutes,
      ),
      gap16,
      TextField(
        controller: _note,
        enabled: !_submitting,
        decoration: const InputDecoration(label: OxroText('Add a note (optional)')),
        minLines: 3,
        maxLines: 5,
        maxLength: 300,
      ),
      const Muted('Demo requests are saved on this device.'),
    ],
  );
}

class _HelpMessagePage extends StatefulWidget {
  const _HelpMessagePage({
    required this.order,
    required this.controller,
    required this.draft,
  });

  final DeliveryOrder order;
  final PartnerController controller;
  final String draft;

  @override
  State<_HelpMessagePage> createState() => _HelpMessagePageState();
}

class _HelpMessagePageState extends State<_HelpMessagePage> {
  late final _input = TextEditingController(text: widget.draft);
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (_sending || text.isEmpty) return;
    setState(() => _sending = true);
    final controller = widget.controller;
    final sent = await runAction(
      context,
      controller,
      () => controller.repository.sendDeliveryMessage(
        widget.order.id,
        DeliveryChatRecipient.customer,
        text,
      ),
    );
    if (!mounted) return;
    if (sent && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => _HelpScaffold(
    title: 'Message Customer',
    action: ValueListenableBuilder<TextEditingValue>(
      valueListenable: _input,
      builder: (context, value, _) => FilledButton.icon(
        onPressed: _sending || value.text.trim().isEmpty ? null : _send,
        icon: const Icon(Icons.send_outlined),
        label: OxroText(_sending ? 'Sending…' : 'Send Message'),
      ),
    ),
    children: [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Heading(widget.order.customer, size: 18),
            gap4,
            const Muted('This message goes to the order’s demo Customer Chat.'),
          ],
        ),
      ),
      gap16,
      TextField(
        controller: _input,
        enabled: !_sending,
        decoration: const InputDecoration(label: OxroText('Message')),
        minLines: 3,
        maxLines: 5,
      ),
    ],
  );
}

Widget _requestDetails(
  String orderId,
  DeliveryStage stage,
  DeliverySupportIssue issue,
  int? waitMinutes, {
  String note = '',
}) => Panel(
  child: Column(
    children: [
      DetailRow('Order ID', orderId),
      DetailRow('Delivery step', _stageLabel(stage)),
      DetailRow('Issue', issue.label),
      if (waitMinutes != null) DetailRow('Estimated wait', '$waitMinutes min'),
      if (note.isNotEmpty) DetailRow('Note', note),
    ],
  ),
);

class _SupportReceiptPage extends StatelessWidget {
  const _SupportReceiptPage(this.request);

  final DeliverySupportRequest request;

  @override
  Widget build(BuildContext context) => _HelpScaffold(
    title: 'Support Request',
    action: FilledButton(
      onPressed: () => Navigator.of(context).pop(),
      child: const OxroText('Done'),
    ),
    children: [
      Panel(
        color: context.successFill,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Heading('Request saved', size: 20, color: context.success),
            gap8,
            Tag(
              request.id,
              icon: Icons.check_circle_outline,
              tone: TagTone.green,
            ),
            gap8,
            const Muted('Your demo request is saved on this device.'),
          ],
        ),
      ),
      gap16,
      _requestDetails(
        request.orderId,
        request.stage,
        request.issue,
        request.waitMinutes,
        note: request.note,
      ),
    ],
  );
}

class _HelpScaffold extends StatelessWidget {
  const _HelpScaffold({
    required this.title,
    required this.children,
    this.action,
  });

  final String title;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: OxroText(title)),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: PageList(children: children),
        ),
      ),
    ),
    bottomNavigationBar: action == null
        ? null
        : BottomAction(
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 528),
                child: SizedBox(width: double.infinity, child: action),
              ),
            ),
          ),
  );
}
