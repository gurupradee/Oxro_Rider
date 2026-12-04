import 'package:flutter/material.dart';

import '../data/demo_daily_incentives.dart';
import '../data/models.dart';
import 'components.dart';
import 'oxro_localization.dart';
import 'theme.dart';

/// Compact, display-only daily progress. Uses the same IST count and bonus
/// rules as IncentivesScreen; never modifies the wallet or starts weather GPS.
class HomeDailyTargetTracker extends StatelessWidget {
  const HomeDailyTargetTracker({
    super.key,
    required this.progress,
    required this.onTap,
    this.animate = true,
  });

  final DemoDailyIncentives progress;
  final VoidCallback onTap;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final count = progress.completed;
    final motion = animate && !MediaQuery.of(context).disableAnimations;
    final duration = motion ? const Duration(milliseconds: 680) : Duration.zero;
    final colors = context.colors;
    final caption = progress.allReached
        ? 'All targets reached'
        : '${progress.remaining} more deliveries to go';
    return Panel(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: OxroText('Daily incentives',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
            const SizedBox(width: 6),
            Text('$count / 20', style: TextStyle(color: colors.primary,
              fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 17, color: colors.onSurfaceVariant),
          ]),
          const SizedBox(height: 3),
          SizedBox(
            height: 67,
            child: LayoutBuilder(builder: (context, constraints) {
              const edge = 28.0;
              final span = (constraints.maxWidth - edge * 2).clamp(0.0, double.infinity).toDouble();
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: (count / 20).clamp(0.0, 1.0).toDouble()),
                duration: duration,
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(left: edge, top: 34, width: span, height: 6,
                      child: DecoratedBox(decoration: BoxDecoration(
                        color: colors.outlineVariant, borderRadius: BorderRadius.circular(8)))),
                    Positioned(left: edge, top: 34, width: span * value, height: 6,
                      child: DecoratedBox(decoration: BoxDecoration(
                        color: colors.primary, borderRadius: BorderRadius.circular(8)))),
                    Positioned(left: edge - 3, top: 34, width: 6, height: 6,
                      child: DecoratedBox(decoration: BoxDecoration(
                        color: colors.primary, shape: BoxShape.circle))),
                    // Both milestones stay in fixed positions; the scooter
                    // moves continuously from 0 to 20 rather than jumping back.
                    Positioned(left: edge + span * .5 - 12, top: 32,
                      child: _TargetCoin(reached: count >= 10, animate: motion)),
                    Positioned(left: edge + span - 12, top: 32,
                      child: _TargetCoin(reached: count >= 20, animate: motion)),
                    Positioned(left: edge + span * .5 - 28, top: 55, width: 56,
                      child: _RewardLabel(amount: 50, reached: count >= 10)),
                    Positioned(left: edge + span - 28, top: 55, width: 56,
                      child: _RewardLabel(amount: 150, reached: count >= 20)),
                    Positioned(left: edge - 28 + span * value, top: 0,
                      width: 56, height: 37,
                      child: Image.asset('assets/images/oxro_target_scooter.webp',
                        fit: BoxFit.contain, excludeFromSemantics: true,
                        errorBuilder: (_, error, stack) => Icon(Icons.delivery_dining,
                          size: 33, color: colors.primary))),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 6),
          Row(children: [
            if (progress.allReached) ...[
              Icon(Icons.check_circle, size: 14, color: context.success),
              const SizedBox(width: 4),
            ],
            Expanded(child: OxroText(caption, style: TextStyle(fontSize: 11,
              color: progress.allReached ? context.success : colors.onSurfaceVariant))),
            const SizedBox(width: 6),
            Text(rupees(progress.allReached ? progress.bonus : progress.nextReward),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800,
                color: progress.allReached ? context.success : colors.primary)),
          ]),
          const SizedBox(height: 2),
          const OxroText('Demo eligibility only. No wallet credit.',
            style: TextStyle(fontSize: 10)),
        ],
      ),
    );
  }
}

class _TargetCoin extends StatelessWidget {
  const _TargetCoin({required this.reached, required this.animate});
  final bool reached;
  final bool animate;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(begin: .82, end: reached ? 1.0 : .82),
    duration: animate ? const Duration(milliseconds: 550) : Duration.zero,
    curve: Curves.easeOutBack,
    builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
    child: Stack(clipBehavior: Clip.none, children: [
      Opacity(opacity: reached ? 1 : .76,
        child: Image.asset('assets/images/oxro_target_coin.webp',
          width: 24, height: 24, fit: BoxFit.contain, excludeFromSemantics: true,
          errorBuilder: (_, error, stack) => const Icon(Icons.monetization_on,
            size: 24, color: Color(0xffdba428)))),
      if (reached)
        Positioned(right: -4, top: -2,
          child: DecoratedBox(decoration: BoxDecoration(color: context.colors.surface,
            shape: BoxShape.circle), child: Icon(Icons.check_circle,
              size: 12, color: context.success))),
    ]),
  );
}

class _RewardLabel extends StatelessWidget {
  const _RewardLabel({required this.amount, required this.reached});
  final int amount;
  final bool reached;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text('₹$amount', textAlign: TextAlign.center,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
        color: reached ? context.success : context.colors.onSurfaceVariant)),
  );
}
