import 'package:flutter/material.dart';

import '../data/models.dart';
import 'components.dart';
import 'theme.dart';

class OrderPayBreakdown extends StatelessWidget {
  const OrderPayBreakdown({super.key, required this.pay, this.compact = false});

  final OrderPay pay;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bonusLabel = pay.incentiveLabel ?? 'Order bonus';
    final tier = pay.cityTier;
    final distanceText = 'Restaurant to customer · ${pay.distanceLabel}';
    final tierText = tier == null ? distanceText : '$distanceText · ${tier.label}';
    if (!compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Muted(tierText),
          gap4,
          DetailRow('Distance pay', rupees(pay.distancePay)),
          if (pay.incentivePay > 0)
            DetailRow(bonusLabel, '+${rupees(pay.incentivePay)}'),
          if (pay.tip > 0) DetailRow('Customer tip', '+${rupees(pay.tip)}'),
        ],
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Muted(tierText, size: 11),
          gap4,
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              Muted('Distance ${rupees(pay.distancePay)}', size: 11),
              if (pay.incentivePay > 0)
                Muted(
                  '$bonusLabel +${rupees(pay.incentivePay)}',
                  size: 11,
                  color: context.success,
                ),
              if (pay.tip > 0)
                Muted(
                  'Tip +${rupees(pay.tip)}',
                  size: 11,
                  color: context.success,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
