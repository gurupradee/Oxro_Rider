import 'package:flutter/material.dart';
import 'oxro_localization.dart';
import '../data/models.dart';
import 'components.dart';
import 'theme.dart';

class DailyDeliveryBonusCard extends StatelessWidget {
  const DailyDeliveryBonusCard({super.key, required this.progress, this.fullTime = false, this.showConditions = false, this.onTap});
  final DailyBonusProgress progress;
  final bool fullTime, showConditions;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final tiers = fullTime ? DailyBonusTier.full : DailyBonusTier.part;
    final next = progress.nextFor(tiers);
    final reached = progress.reached(tiers);
    final eligible = fullTime ? progress.fullEligible : progress.partEligible;
    final target = tiers.last.deliveries;
    final completed = progress.completed.clamp(0, target);
    final milestoneStatus = reached == null ? 'No milestone reached yet' : '${rupees(reached.credit)} milestone reached';
    return Panel(onTap: onTap, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Icon(Icons.card_giftcard, color: Oxro.orange), const SizedBox(width: 8), const Expanded(child: Heading('Incentive', size: 17)), Tag(progress.rulesMet ? 'LIVE' : 'NOT ELIGIBLE', tone: progress.rulesMet ? TagTone.green : TagTone.neutral)]), gap12,
      Heading(next != null ? 'Deliver ${next.deliveries - progress.completed} more orders to get ${rupees(next.credit)}' : '${rupees(tiers.last.credit)} target reached!', size: 20), gap8,
      Muted('Daily Incentive (${fullTime ? '1 of 2 · Full time' : '2 of 2 · Part time'})'), gap12,
      SizedBox(height: 88, child: LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth;
        const edge = 36.0;
        final span = (width - edge * 2).clamp(1.0, double.infinity).toDouble();
        final labelWidth = (span / tiers.length).clamp(1.0, 72.0).toDouble();
        // Equal visual spacing keeps adjacent milestones readable on narrow phones.
        // Interpolate within each order range so the rider moves continuously.
        double position(int count) {
          var previous = 0;
          for (var i = 0; i < tiers.length; i++) {
            final current = tiers[i].deliveries;
            if (count <= current) return span * (i + (count - previous) / (current - previous)) / tiers.length;
            previous = current;
          }
          return span;
        }
        return Stack(clipBehavior: Clip.none, children: [
          Positioned(left: edge, right: edge, top: 45, child: Container(height: 5, decoration: BoxDecoration(color: context.colors.outlineVariant, borderRadius: BorderRadius.circular(4)))),
          Positioned(left: edge, top: 45, width: position(completed.toInt()), child: Container(height: 5, decoration: BoxDecoration(color: context.success, borderRadius: BorderRadius.circular(4)))),
          for (final tier in tiers) ...[
            Positioned(
              left: (edge + position(tier.deliveries) - labelWidth / 2).clamp(0.0, (width - labelWidth).clamp(0.0, double.infinity)).toDouble(),
              width: labelWidth, top: 0,
              child: SizedBox(height: 34, child: FittedBox(fit: BoxFit.scaleDown, child: OxroText(
                rupees(tier.credit),
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: progress.completed >= tier.deliveries ? context.success : context.colors.onSurface),
              ))),
            ),
            Positioned(left: edge + position(tier.deliveries) - 4.5, top: 43,
              child: Container(width: 9, height: 9, decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: progress.completed >= tier.deliveries ? context.success : context.colors.outline,
              )),
            ),
            Positioned(
              left: (edge + position(tier.deliveries) - 25).clamp(0.0, (width - 50).clamp(0.0, double.infinity)).toDouble(),
              width: 50, top: 62,
              child: OxroText('${tier.deliveries}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ),
          ],
          AnimatedPositioned(duration: const Duration(milliseconds: 550), curve: Curves.easeOutCubic, left: edge + position(completed.toInt()) - 14, top: 34, child: Container(decoration: BoxDecoration(color: context.colors.surfaceContainerLowest, borderRadius: BorderRadius.circular(8)), child: Icon(Icons.delivery_dining, color: Oxro.orange, size: 28))),
        ]);
      })),
      Muted('$completed / $target orders · $milestoneStatus'), gap8,
      Tag(eligible ? 'Conditions currently met' : progress.rulesMet ? 'Conditions pending' : 'Conditions exceeded', tone: eligible ? TagTone.green : TagTone.neutral),
      if (showConditions) ...[
        const Divider(height: 24), const Muted('VALIDITY'), const Heading('Today', size: 16), gap12, const Muted('CONDITIONS'), gap8,
        if (fullTime) _Condition(progress.lunchMinutes >= 225, '11 AM – 3 PM · Login at least 3h 45m', '${progress.lunchMinutes} / 225 min'),
        _Condition(progress.dinnerMinutes >= 270, '6 PM – 11 PM · Login at least 4h 30m', '${progress.dinnerMinutes} / 270 min'),
        _Condition(progress.cancelled <= 1, 'Cancel no more than 1 booked shift', '${progress.cancelled} / 1'),
        _Condition(progress.incomplete <= 1, 'Leave no more than 1 shift incomplete', '${progress.incomplete} / 1'),
        _Condition(progress.rejected <= 1, 'Reject no more than 1 order in the day', '${progress.rejected} / 1'),
      ],
      gap8, const Muted('Final eligibility checked at midnight IST · highest eligible reward only'),
      if (onTap != null) const Align(alignment: Alignment.centerRight, child: OxroText('View conditions →')),
    ]));
  }
}
class _Condition extends StatelessWidget {
  const _Condition(this.met, this.title, this.detail);
  final bool met;
  final String title, detail;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Icon(met ? Icons.check_circle : Icons.schedule, color: met ? context.success : context.colors.onSurfaceVariant, size: 22), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [OxroText(title), Muted(detail)])),
  ]));
}
