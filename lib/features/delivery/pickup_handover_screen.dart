import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/models.dart';
import '../../ui/components.dart';
import '../../ui/swipe_to_confirm.dart';
import '../../ui/theme.dart';
import 'delivery_components.dart';

class PickupHandoverScreen extends StatelessWidget {
  const PickupHandoverScreen({
    super.key,
    required this.order,
    this.onPickedUp,
    this.onPickupFeedbackComplete,
    this.exceptionPanel,
  });
  final DeliveryOrder order;
  final Future<bool> Function()? onPickedUp;
  final VoidCallback? onPickupFeedbackComplete;
  final Widget? exceptionPanel;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: DeliveryAppBar(
      order,
      'AT PICKUP',
      '${order.restaurant} · Indiranagar',
      stage: DeliveryStage.atPickup,
    ),
    body: SafeArea(
      top: false,
      child: PageList(
        children: [
          const DeliverySteps(1),
          gap16,
          if (exceptionPanel != null) exceptionPanel!,
          NavyPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Muted('SHOW PICKUP ID AT COUNTER', color: Oxro.paleBlue),
                gap8,
                Row(
                  children: [
                    Expanded(
                      child: Mono(
                        order.pickupCode ?? order.id,
                        size: 38,
                        color: Colors.white,
                      ),
                    ),
                    const Tag(
                      'Awaiting pickup',
                      tone: TagTone.amber,
                      icon: Icons.schedule,
                    ),
                  ],
                ),
                gap8,
                OxroText('${order.restaurant} · Counter 2'),
                gap4,
                Muted(
                  'Customer: ${order.customer} · ${order.paymentLabel}',
                  color: Oxro.paleBlue,
                ),
              ],
            ),
          ),
          gap16,
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Muted('CUSTOMER MENU & ORDER DETAILS'),
                gap8,
                SectionTitle('${order.customer} · ${order.itemCount} items'),
                gap8,
                for (final item in order.items) ...[
                  const Divider(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AssetPhoto(
                        item.image,
                        size: 45,
                        fallback: Icons.restaurant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Heading('${item.quantity}x ${item.name}', size: 14),
                            gap4,
                            Muted(item.note),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Mono(rupees(item.price), size: 13),
                    ],
                  ),
                ],
                const Divider(),
                const Muted('Check the seal and any requested cutlery.'),
                gap8,
                DetailRow(
                  'Order Total · ${order.paymentLabel}',
                  rupees(order.total),
                  emphasis: true,
                ),
                DetailRow(
                  'Payout',
                  rupees(order.payout),
                  color: context.success,
                  emphasis: true,
                ),
              ],
            ),
          ),
          gap16,
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tag(
                  'NEXT DROP-OFF · ${order.dropKm} KM',
                  icon: Icons.location_on_outlined,
                ),
                gap8,
                Heading(order.dropAddress, size: 16),
                gap4,
                Muted('${order.dropMinutes} min'),
              ],
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: BottomAction(
      child: SwipeToConfirm(
        label: 'Swipe • Confirm Pickup',
        savingLabel: 'Saving pickup…',
        confirmedLabel: 'Pickup confirmed',
        destinationIcon: Icons.takeout_dining_outlined,
        onConfirmed: onPickedUp,
        onFeedbackComplete: onPickupFeedbackComplete,
      ),
    ),
  );
}
