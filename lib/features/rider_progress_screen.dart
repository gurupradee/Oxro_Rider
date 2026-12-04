import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';
import '../data/partner_controller.dart';
import '../data/models.dart';
import '../data/rider_progress.dart';
import '../ui/components.dart';
import '../ui/theme.dart';

class RiderPerformanceScreen extends StatefulWidget {
  const RiderPerformanceScreen({super.key, required this.controller});
  final PartnerController controller;
  @override
  State<RiderPerformanceScreen> createState() => _RiderPerformanceScreenState();
}

class _RiderPerformanceScreenState extends State<RiderPerformanceScreen> {
  int _days = 7;
  String _percent(double? rate) => rate == null ? '—' : '${(rate * 100).toStringAsFixed(0)}%';
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const OxroText('Rider performance')),
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 580),
      child: ListenableBuilder(listenable: widget.controller, builder: (context, _) {
        final state = widget.controller.snapshot;
        if (state == null) return const Center(child: CircularProgressIndicator());
        return ValueListenableBuilder<DateTime>(valueListenable: widget.controller.clock,
          builder: (context, now, _) {
            final p = RiderProgress(state, now, days: _days);
            final previousEnd = walletDay(now)
                .subtract(Duration(days: _days - 1, hours: 5, minutes: 30, microseconds: 1));
            final previous = RiderProgress(state, previousEnd, days: _days);
            return PageList(children: [
              const Muted('YOUR DELIVERY INSIGHTS'), gap8,
              const Heading('Every delivery counts.', size: 26), gap8,
              const Muted('Based on recorded activity on this device.'), gap16,
              SegmentedButton<int>(showSelectedIcon: false, segments: const [
                ButtonSegment(value: 7, label: OxroText('Last 7 days')),
                ButtonSegment(value: 30, label: OxroText('Last 30 days')),
              ], selected: {_days}, onSelectionChanged: (v) => setState(() => _days = v.first)), gap16,
              NavyPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Muted('COMPLETION RATE', color: Oxro.paleBlue), gap16,
                Row(children: [
                  SizedBox(width: 112, height: 112, child: Stack(alignment: Alignment.center, children: [
                    SizedBox.expand(child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: p.completionRate ?? 0), duration: const Duration(milliseconds: 600),
                      builder: (_, value, _) => CircularProgressIndicator(value: value, strokeWidth: 9,
                        backgroundColor: Oxro.paleBlue.withValues(alpha: .18), color: Oxro.orange,
                        strokeCap: StrokeCap.round),)),
                    Mono(_percent(p.completionRate), size: 25, color: Colors.white),
                  ])), const SizedBox(width: 18),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Heading(p.outcomes == 0 ? 'No outcomes yet' : '${p.completed} completed', size: 21, color: Colors.white), gap8,
                    Muted('${p.outcomes} recorded closed orders', color: Oxro.paleBlue), gap8,
                    Muted('Completed ÷ (completed + cancelled)', color: Oxro.paleBlue),
                  ])),
                ]), gap16,
                const Muted('Active and rejected offers are not counted as closed orders.', color: Oxro.paleBlue),
              ])), gap16,
              const SectionTitle('Activity overview'), gap12,
              Row(children: [Expanded(child: _Metric(Icons.task_alt, 'Completed', '${p.completed}')),
                const SizedBox(width: 10), Expanded(child: _Metric(Icons.cancel_outlined, 'Cancelled', '${p.cancelled}'))]), gap12,
              Row(children: [Expanded(child: _Metric(Icons.timer_outlined, 'Online time', p.onlineLabel)),
                const SizedBox(width: 10), Expanded(child: _Metric(Icons.route_outlined, 'Recorded distance', '${p.distance.toStringAsFixed(1)} km'))]), gap12,
              Row(children: [Expanded(child: _Metric(Icons.remove_circle_outline, 'Rejected offers', '${p.rejected}')),
                const SizedBox(width: 10), Expanded(child: _Metric(Icons.pie_chart_outline, 'Cancellation rate', _percent(p.cancellationRate)))]), gap16,
              const SectionTitle('Period comparison'), gap8,
              Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                DetailRow('Current period deliveries', '${p.completed}'),
                DetailRow('Previous $_days days', '${previous.completed}'),
                const Divider(),
                DetailRow('Change in deliveries', '${p.completed > previous.completed ? '+' : ''}${p.completed - previous.completed}'),
                const Muted('Today is included in the current period. Comparison uses recorded orders only.'),
              ])), gap16,
              const SectionTitle('More insights'), gap8,
              const Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                DetailRow('Customer rating', 'Not available'), gap8,
                DetailRow('Acceptance rate', 'Not available'), gap8,
                DetailRow('On-time delivery', 'Not available'), gap8,
                DetailRow('Average delivery time', 'Not available'), gap8,
                Muted('These need verified ratings, offer history and delivery timestamps from the backend.'),
              ])), gap16,
            ]);
          });
      }),
    ))),
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.icon, this.label, this.value);
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: context.colors.primary.withValues(alpha: .09), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: context.colors.primary)), gap12,
    FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Mono(value, size: 24)), gap4,
    Muted(label),
  ]));
}
