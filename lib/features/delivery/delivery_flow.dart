import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/models.dart';
import '../../data/arrival_verification.dart';
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import 'dropoff_screen.dart';
import 'delivery_exceptions.dart';
import 'order_completed_screen.dart';
import 'pickup_handover_screen.dart';
import 'pickup_navigation_screen.dart';
import 'verification_payment_screen.dart';

enum DeliveryExit { home, earnings }

class DeliveryFlow extends StatefulWidget {
  const DeliveryFlow({
    super.key,
    required this.controller,
    required this.orderId,
    this.arrivalVerifier = const ArrivalVerifier(),
  });
  final PartnerController controller;
  final String orderId;
  final ArrivalVerifier arrivalVerifier;

  @override
  State<DeliveryFlow> createState() => _DeliveryFlowState();
}

class _DeliveryFlowState extends State<DeliveryFlow> {
  // Keep the previous step visible until its confirmed swipe finishes.
  ActiveDelivery? _deliveryDuringSwipe;

  PartnerController get controller => widget.controller;

  void _finishSwipe() {
    if (_deliveryDuringSwipe == null) return;
    setState(() => _deliveryDuringSwipe = null);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final repo = controller.repository;
      final state = controller.snapshot!;
      final active = _deliveryDuringSwipe ?? state.active;
      final id = widget.orderId;
      if (active == null || active.order.id != id) {
        final matches = state.receipts.where((receipt) => receipt.id == id);
        if (matches.isEmpty) {
          final cancelled = state.cancelledDeliveries.where((entry) => entry.orderId == id).firstOrNull;
          if (cancelled != null) {
            return Scaffold(
              appBar: AppBar(title: const OxroText('Order closed')),
              body: PageList(children: [
                Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Tag(cancelled.returned ? 'Returned to restaurant' : 'Cancelled before pickup', tone: TagTone.amber),
                  gap12, Heading('Order #$id'), gap8, OxroText(cancelled.restaurant), gap8,
                  DetailRow('Reason', cancelled.reason),
                  const Muted('No delivery earnings or incentive credit added.'),
                ])),
              ]),
              bottomNavigationBar: BottomAction(child: FilledButton(onPressed: () => Navigator.pop(context, DeliveryExit.home), child: const OxroText('Back to Home'))),
            );
          }
          return Scaffold(
            appBar: AppBar(title: const OxroText('Delivery')),
            body: const PageList(
              children: [
                EmptyPanel(
                  Icons.receipt_long,
                  'Order unavailable',
                  'Open Orders to check your active delivery.',
                ),
              ],
            ),
          );
        }
        return OrderCompletedScreen(
          receipt: matches.first,
          state: state,
          onHome: () => Navigator.pop(context, DeliveryExit.home),
          onEarnings: () => Navigator.pop(context, DeliveryExit.earnings),
        );
      }
      if (active.returnPending) return RestaurantReturnScreen(key: ValueKey(id), controller: controller, delivery: active);
      Future<bool> advance() async {
        if (_deliveryDuringSwipe != null || controller.busy) return false;
        setState(() => _deliveryDuringSwipe = active);
        var saved = false;
        try {
          saved = await runAction(
            context,
            controller,
            () async {
              final stage = active.stage;
              if (stage == DeliveryStage.toPickup || stage == DeliveryStage.toCustomer) {
                final destination = stage == DeliveryStage.toPickup ? 'restaurant' : 'customer';
                final reading = await widget.arrivalVerifier.verify(arrivalTarget(active.order, stage));
                // A location check may finish after the order or route changes.
                final current = controller.snapshot?.active;
                if (!context.mounted || !controller.deviceForeground ||
                    ModalRoute.of(context)?.isCurrent != true || current == null ||
                    current.order.id != id || current.stage != stage || current.returnPending) {
                  throw const PartnerIssue('Arrival not saved. Open your current order and retry.');
                }
                if (!reading.allowed) {
                  throw PartnerIssue('${reading.message(destination)} Use Help at the top if the issue continues.');
                }
              }
              // The repository validates the expected order and stage.
              return await repo.advanceDelivery(id, stage);
            },
          );
          return saved;
        } finally {
          if (mounted && !saved) _finishSwipe();
        }
      }
      final action = controller.busy || _deliveryDuringSwipe != null ? null : advance;
      final restaurantHistory =
          active.chatHistory[DeliveryChatRecipient.restaurant] ?? const [];
      Future<bool> sendMessage(DeliveryChatRecipient recipient, String text) =>
          runAction(
            context,
            controller,
            () => repo.sendDeliveryMessage(id, recipient, text),
          );
      return switch (active.stage) {
        DeliveryStage.toPickup => PickupNavigationScreen(
          order: active.order,
          onReached: action,
          onReachedFeedbackComplete: _finishSwipe,
          chatHistory: restaurantHistory,
          onSendMessage: (text) =>
              sendMessage(DeliveryChatRecipient.restaurant, text),
        ),
        DeliveryStage.atPickup => PickupHandoverScreen(
          exceptionPanel: RestaurantWaitingPanel(controller: controller, delivery: active),
          order: active.order,
          onPickedUp: action,
          onPickupFeedbackComplete: _finishSwipe,
        ),
        DeliveryStage.toCustomer => DropoffScreen(
          delivery: active,
          onReached: action,
          onReachedFeedbackComplete: _finishSwipe,
          onSendMessage: (text) =>
              sendMessage(DeliveryChatRecipient.customer, text),
        ),
        DeliveryStage.verification => VerificationPaymentScreen(
          key: ValueKey(id),
          delivery: active,
          busy: controller.busy,
          onVerify: (pin) => runAction(
            context,
            controller,
            () => repo.verifyDelivery(id, pin),
          ),
          onPayment: (PaymentMode mode, {int? collectedAmount}) => runAction(
            context,
            controller,
            () => repo.confirmPayment(id, mode, collectedAmount: collectedAmount),
          ),
          onComplete: controller.busy
              ? null
              : () => runAction(
                  context,
                  controller,
                  () => repo.completeDelivery(id),
                ),
        ),
      };
    },
  );
}
