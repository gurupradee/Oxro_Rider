import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../ui/components.dart';
import '../../ui/route_preview.dart';
import '../../ui/swipe_to_confirm.dart';
import 'delivery_components.dart';
import 'delivery_contact_chat.dart';

class PickupNavigationScreen extends StatelessWidget {
  const PickupNavigationScreen({
    super.key,
    required this.order,
    this.onReached,
    this.onReachedFeedbackComplete,
    this.chatHistory = const [],
    this.onSendMessage,
    this.exceptionPanel,
  });
  final DeliveryOrder order;
  final Future<bool> Function()? onReached;
  final VoidCallback? onReachedFeedbackComplete;
  final Widget? exceptionPanel;
  final List<DeliveryChatMessage> chatHistory;
  final Future<bool> Function(String)? onSendMessage;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: DeliveryAppBar(
      order,
      'PICKUP',
      'Payout ${rupees(order.payout)} · ${order.paymentLabel}',
      stage: DeliveryStage.toPickup,
    ),
    body: SafeArea(
      top: false,
      child: PageList(
        children: [
          RoutePreview(order: order),
          gap16,
          const DeliverySteps(0),
          gap16,
          DeliveryContactChat(
            key: ValueKey(order.id),
            order: order,
            recipient: DeliveryChatRecipient.restaurant,
            history: chatHistory,
            onSendMessage: onSendMessage,
            details: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DeliveryStopHeading(
                  name: order.restaurant,
                  image: order.restaurantImage ?? order.image,
                  fallback: Icons.storefront_outlined,
                  detail: RestaurantRating(order.rating),
                  imageZoom: order.restaurantImage == null ? 1 : 1.62,
                ),
                gap12,
                Muted(order.pickupAddress, size: 14),
                gap12,
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Tag(
                      '${order.pickupMinutes} min est. · ${order.pickupKm} km',
                      icon: Icons.schedule,
                    ),
                    const Tag(
                      'Check food readiness at pickup',
                      tone: TagTone.amber,
                      icon: Icons.restaurant_outlined,
                    ),
                    Tag(
                      'Pickup ID: ${order.pickupCode ?? order.id}',
                      icon: Icons.pin_outlined,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (exceptionPanel != null) ...[gap16, exceptionPanel!],
        ],
      ),
    ),
    bottomNavigationBar: BottomAction(
      child: SwipeToConfirm(
        label: 'Swipe • Reached Restaurant',
        savingLabel: 'Saving restaurant arrival…',
        confirmedLabel: 'Restaurant reached',
        destinationIcon: Icons.storefront_outlined,
        onConfirmed: onReached,
        onFeedbackComplete: onReachedFeedbackComplete,
      ),
    ),
  );
}
