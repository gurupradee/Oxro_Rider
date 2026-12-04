import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/models.dart';
import '../../ui/components.dart';
import '../../ui/route_preview.dart';
import '../../ui/swipe_to_confirm.dart';
import '../../ui/theme.dart';
import 'delivery_components.dart';
import 'delivery_contact_chat.dart';

class DropoffScreen extends StatelessWidget {
  const DropoffScreen({
    super.key,
    required this.delivery,
    this.onReached,
    this.onReachedFeedbackComplete,
    this.onSendMessage,
    this.exceptionPanel,
  });

  final ActiveDelivery delivery;
  final Future<bool> Function()? onReached;
  final VoidCallback? onReachedFeedbackComplete;
  final Widget? exceptionPanel;
  final Future<bool> Function(String)? onSendMessage;

  @override
  Widget build(BuildContext context) {
    final order = delivery.order;
    final note = order.deliveryNote.trim();
    return Scaffold(
      appBar: DeliveryAppBar(
        order,
        'DROP-OFF',
        'Payout ${rupees(order.payout)} · ${order.dropKm} km',
        stage: DeliveryStage.toCustomer,
      ),
      body: SafeArea(
        top: false,
        child: PageList(
          children: [
            RoutePreview(order: order, dropOff: true),
            gap16,
            const DeliverySteps(2),
            gap16,
            DeliveryContactChat(
              key: ValueKey(order.id),
              order: order,
              recipient: DeliveryChatRecipient.customer,
              history:
                  delivery.chatHistory[DeliveryChatRecipient.customer] ??
                  const [],
              onSendMessage: onSendMessage,
              canCall: order.customerPhone?.trim().isNotEmpty ?? false,
              details: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Heading(order.customer),
                  const Divider(height: 24),
                  const Heading('Delivery Address', size: 16),
                  gap8,
                  OxroText(order.dropAddress),
                  gap12,
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Tag(order.paymentLabel, icon: Icons.payments_outlined),
                      Tag(
                        '${order.dropMinutes} min est.',
                        icon: Icons.schedule,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (exceptionPanel != null) ...[gap16, exceptionPanel!],
            if (order.deliveryInstructions.isNotEmpty || note.isNotEmpty) ...[
              gap16,
              _InstructionsCard(
                instructions: order.deliveryInstructions,
                note: note,
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: SwipeToConfirm(
          label: 'Swipe • Reached Customer',
          savingLabel: 'Saving customer arrival…',
          confirmedLabel: 'Customer reached',
          destinationIcon: Icons.location_on_outlined,
          onConfirmed: onReached,
          onFeedbackComplete: onReachedFeedbackComplete,
        ),
      ),
    );
  }
}

class _InstructionsCard extends StatelessWidget {
  const _InstructionsCard({required this.instructions, required this.note});

  final List<DeliveryInstruction> instructions;
  final String note;

  IconData _icon(DeliveryInstruction instruction) => switch (instruction) {
    DeliveryInstruction.leaveAtDoor => Icons.door_front_door_outlined,
    DeliveryInstruction.leaveWithGuard => Icons.security_outlined,
    DeliveryInstruction.bewareOfDog => Icons.pets_outlined,
    DeliveryInstruction.dontRingBell => Icons.notifications_off_outlined,
    DeliveryInstruction.avoidCalling => Icons.phone_disabled_outlined,
    DeliveryInstruction.callOnArrival => Icons.phone_in_talk_outlined,
  };

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Delivery Instructions',
          trailing: Icon(
            Icons.assignment_outlined,
            color: context.warningAccent,
          ),
        ),
        gap12,
        if (instructions.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final instruction in instructions)
                Tag(
                  instruction.label,
                  icon: _icon(instruction),
                  tone: instruction == DeliveryInstruction.bewareOfDog
                      ? TagTone.amber
                      : TagTone.blue,
                ),
            ],
          ),
        if (note.isNotEmpty) ...[
          if (instructions.isNotEmpty) gap12,
          DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Heading('Customer note', size: 13),
                  gap4,
                  OxroText(note),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
