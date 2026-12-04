import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/models.dart';
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';
import '../../ui/demo_weather_card.dart';
import '../../data/demo_daily_incentives.dart';
import '../../ui/demo_daily_incentive_card.dart';

const _weeklyTargets = <(int, int)>[
  (30, 150), (50, 300), (75, 500),
  (100, 800), (125, 1200), (150, 1600),
];

class IncentivesScreen extends StatelessWidget {
  const IncentivesScreen({super.key, required this.controller});
  final PartnerController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const OxroText('Incentives')),
    body: SafeArea(top: false, child: ListenableBuilder(
      listenable: Listenable.merge([controller, controller.clock]),
      builder: (context, _) {
        final snapshot = controller.snapshot;
        if (snapshot == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final now = controller.clock.value;
        final start = walletWeekStart(now);
        final end = start.add(const Duration(days: 7));
        final completed = snapshot.receipts.where((receipt) =>
          !receipt.isSample && !receipt.completedAt.isBefore(start) &&
          receipt.completedAt.isBefore(end) && !receipt.completedAt.isAfter(now),
        ).map((receipt) => receipt.id).toSet().length;
        final daily = DemoDailyIncentives.fromSnapshot(snapshot, now);
        return DefaultTabController(length: 2, child: Column(children: [
          const TabBar(tabs: [Tab(child: OxroText('Daily incentives')), Tab(child: OxroText('Weekly incentives'))]),
          Expanded(child: TabBarView(children: [
            _DailyTargets(progress: daily),
            _WeeklyTargets(completed: completed, start: start, end: end),
          ])),
        ]));
      },
    )),
  );
}

class _DailyTargets extends StatelessWidget {
  const _DailyTargets({required this.progress});
  final DemoDailyIncentives progress;
  @override
  Widget build(BuildContext context) => PageList(children: [
    DemoDailyIncentiveCard(progress: progress), gap16,
    const SectionTitle('Extra earnings per order'), gap8,
    _TimeBonusRow(title: 'Peak-hour delivery', time: '12 PM – 3 PM · 7 PM – 10 PM (IST)',
      amount: 10, active: progress.peakActive, icon: Icons.schedule), gap8,
    _TimeBonusRow(title: 'Late-night delivery', time: '10 PM – 6 AM (IST)',
      amount: 15, active: progress.lateActive, icon: Icons.nightlight_round), gap12,
    const DemoWeatherCard(), gap16,
    const SectionTitle('Daily delivery targets'), gap8,
    for (final tier in const [(10, 50), (20, 150)]) ...[
      Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(progress.completed >= tier.$1 ? Icons.check_circle : Icons.flag_outlined,
            color: progress.completed >= tier.$1 ? context.success : context.colors.primary),
          const SizedBox(width: 10),
          Expanded(child: Heading('${tier.$1} orders', size: 16)),
          Mono(rupees(tier.$2), size: 22),
        ]), gap12,
        LinearProgressIndicator(value: (progress.completed / tier.$1).clamp(0.0, 1.0).toDouble()), gap8,
        Row(children: [
          Expanded(child: Muted('${progress.completed} / ${tier.$1}')),
          if (progress.completed >= tier.$1) Muted('Target reached', color: context.success),
        ]),
      ])), gap12,
    ],
    const Muted('Highest daily target only. Resets at midnight (IST).'), gap8,
    const Muted('Demo eligibility only. No wallet credit.'),
  ]);
}

class _TimeBonusRow extends StatelessWidget {
  const _TimeBonusRow({required this.title, required this.time, required this.amount,
    required this.active, required this.icon});
  final String title, time;
  final int amount;
  final bool active;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Panel(child: Row(children: [
    Container(width: 44, height: 44, decoration: BoxDecoration(
      color: context.colors.surfaceContainerLow, borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: context.colors.primary)),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Heading(title, size: 15), gap4, Muted(time), gap4,
      Muted(active ? 'Active now (demo)' : 'Outside incentive hours',
        color: active ? context.success : context.colors.onSurfaceVariant),
    ])),
    const SizedBox(width: 8),
    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Mono('+${rupees(amount)}', size: 20), gap4,
      const Muted('Per order'),
    ]),
  ]));
}

class _WeeklyTargets extends StatelessWidget {
  const _WeeklyTargets({required this.completed, required this.start, required this.end});
  final int completed;
  final DateTime start, end;

  @override
  Widget build(BuildContext context) {
    final reached = _weeklyTargets.where((t) => completed >= t.$1).length;
    final next = reached == _weeklyTargets.length ? null : _weeklyTargets[reached];
    final goal = next?.$1 ?? _weeklyTargets.last.$1;
    final period = '${dateLabel(walletIst(start), 'd MMM')} – '
        '${dateLabel(walletIst(end.subtract(const Duration(days: 1))), 'd MMM yyyy')}';
    return PageList(children: [
      NavyPanel(padding: const EdgeInsets.all(20), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Muted('WEEKLY INCENTIVES', color: Oxro.paleBlue), gap4,
              Muted(period, color: Oxro.paleBlue),
            ])),
            Container(width: 46, height: 46, decoration: BoxDecoration(
              color: Colors.white12, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.emoji_events_outlined, color: Colors.white, size: 26)),
          ]),
          gap16,
          const Muted('Completed deliveries', color: Oxro.paleBlue, size: 13), gap4,
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Mono('$completed', size: 38, color: Colors.white)),
            Muted('$reached / ${_weeklyTargets.length} targets reached', color: Oxro.paleBlue),
          ]), gap12,
          ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
            value: (completed / goal).clamp(0.0, 1.0).toDouble(), minHeight: 7,
            backgroundColor: Colors.white24, color: Oxro.paleBlue)), gap8,
          Muted(next == null ? 'All weekly targets reached' : '$completed / $goal deliveries towards next target', color: Oxro.paleBlue),
        ],
      )), gap12,
      Panel(outline: context.colors.primary.withValues(alpha: .35), child: Row(children: [
        Container(width: 46, height: 46, decoration: BoxDecoration(
          color: context.colors.surfaceContainerLow, borderRadius: BorderRadius.circular(12)),
          child: Icon(next == null ? Icons.check_circle_outline : Icons.flag_outlined,
            color: next == null ? context.success : context.colors.primary, size: 25)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Heading(next == null ? 'All targets reached' : 'Next reward', size: 15), gap4,
          Muted(next == null ? 'Weekly progress complete' : '${next.$1 - completed} more deliveries to go'),
        ])),
        if (next != null) ...[const SizedBox(width: 8), Mono(rupees(next.$2), size: 23)],
      ])), gap24,
      const SectionTitle('Weekly targets'), gap4,
      const Muted('Complete deliveries from Monday to Sunday (IST).'), gap12,
      Panel(padding: const EdgeInsets.fromLTRB(14, 4, 14, 4), child: Column(children: [
        for (final (index, tier) in _weeklyTargets.indexed)
          _TargetRow(orders: tier.$1, reward: tier.$2, completed: completed,
            isNext: next?.$1 == tier.$1, first: index == 0, last: index == _weeklyTargets.length - 1),
      ])), gap16,
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline, size: 18, color: context.colors.onSurfaceVariant),
        const SizedBox(width: 8),
        const Expanded(child: Muted('Progress counts completed non-sample deliveries on this device. Target completion is not a wallet credit. Final rewards will be verified by the backend.')),
      ]),
    ]);
  }
}

class _TargetRow extends StatelessWidget {
  const _TargetRow({required this.orders, required this.reward, required this.completed,
    required this.isNext, required this.first, required this.last});
  final int orders, reward, completed;
  final bool isNext, first, last;

  @override
  Widget build(BuildContext context) {
    final done = completed >= orders;
    final ink = done ? context.success : isNext ? context.colors.primary : context.colors.onSurfaceVariant;
    final track = context.colors.outlineVariant;
    return IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(width: 34, child: Stack(alignment: Alignment.center, children: [
        Positioned(top: first ? null : 0, bottom: last ? null : 0, width: 2,
          child: Container(height: first || last ? 34 : null, color: track)),
        Container(width: 30, height: 30, decoration: BoxDecoration(
          shape: BoxShape.circle, color: done ? context.successFill : context.colors.surfaceContainerLow,
          border: Border.all(color: isNext ? ink : track)),
          child: Icon(done ? Icons.check_rounded : isNext ? Icons.flag_outlined : Icons.lock_outline,
            color: ink, size: 16)),
      ])),
      const SizedBox(width: 10),
      Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
          color: isNext ? context.colors.primary.withValues(alpha: .06) : null,
          border: Border.all(color: isNext ? context.colors.primary.withValues(alpha: .4) : track)),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Heading('$orders orders', size: 15), gap4,
            Muted(done ? 'Target reached' : isNext ? 'Next milestone' : 'Upcoming target', color: ink),
          ])),
          const SizedBox(width: 6),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Mono(rupees(reward), size: 19, color: done ? context.success : context.colors.onSurface), gap4,
            const Muted('Incentive', size: 10),
          ]),
        ]),
      ))),
    ]));
  }
}
