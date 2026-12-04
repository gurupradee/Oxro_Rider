import 'package:flutter/material.dart';
import '../data/demo_daily_incentives.dart';
import '../data/models.dart';
import 'components.dart';
import 'theme.dart';

class DemoDailyIncentiveCard extends StatelessWidget {
  const DemoDailyIncentiveCard({super.key, required this.progress, this.onTap});
  final DemoDailyIncentives progress;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => NavyPanel(child: Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Expanded(child: Muted('Daily incentives', color: Oxro.paleBlue)),
        if (onTap != null) IconButton(onPressed: onTap, tooltip: 'Incentives',
          icon: const Icon(Icons.arrow_outward, color: Colors.white))
        else const Icon(Icons.emoji_events_outlined, color: Colors.white),
      ]), gap8,
      const Muted('Daily target bonus (demo)', color: Oxro.paleBlue), gap4,
      Mono(rupees(progress.bonus), size: 34, color: Colors.white), gap8,
      Row(children: [
        const Expanded(child: Muted('Completed deliveries', color: Oxro.paleBlue)),
        Mono('${progress.completed} / ${progress.nextTarget}', color: Colors.white, size: 16),
      ]), gap8,
      ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
        value: (progress.completed / progress.nextTarget).clamp(0.0, 1.0).toDouble(),
        minHeight: 7, color: Oxro.paleBlue, backgroundColor: Colors.white24)), gap8,
      if (progress.allReached)
        const Muted('All targets reached', color: Oxro.paleBlue)
      else Row(children: [
        Expanded(child: Muted('${progress.remaining} more deliveries to go', color: Oxro.paleBlue)),
        Mono(rupees(progress.nextReward), color: Colors.white, size: 18),
      ]), gap8,
      const Muted('Demo eligibility only. No wallet credit.', color: Oxro.paleBlue),
    ],
  ));
}
