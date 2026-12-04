import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/partner_controller.dart';
import '../data/rider_progress.dart';
import '../ui/components.dart';
import '../ui/finance_design.dart';
import '../ui/order_pay_breakdown.dart';
import '../ui/oxro_localization.dart';
import '../ui/theme.dart';
import 'cod_cash_screen.dart';
import 'payouts_screen.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({
    super.key,
    required this.controller,
    this.header,
    required this.onBank,
    required this.onIncentives,
  });
  final PartnerController controller;
  final Widget? header;
  final VoidCallback onBank;
  final VoidCallback onIncentives;

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

enum _EarningsPeriod {
  today('Today'),
  week('This Week'),
  month('This Month');

  const _EarningsPeriod(this.label);
  final String label;

  DateTime startsOn(DateTime day) => switch (this) {
    today => day,
    week => day.subtract(Duration(days: day.weekday - DateTime.monday)),
    month => DateTime.utc(day.year, day.month),
  };

  String dateRange(DateTime day) => switch (this) {
    today => dateLabel(day, 'd MMM yyyy'),
    week => '${dateLabel(startsOn(day), 'd MMM')} – ${dateLabel(day, 'd MMM')}',
    month => dateLabel(day, 'MMMM yyyy'),
  };
}

class _EarningsScreenState extends State<EarningsScreen> {
  _EarningsPeriod _period = _EarningsPeriod.today;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final state = controller.snapshot!;
    final now = controller.clock.value;
    final today = walletDay(now);
    final days = _earningDays(state, _period.startsOn(today), today);
    final summary = _EarningsSummary(days);
    final balances = state.walletBalances();
    final cutoff = walletWeekStart(now).add(const Duration(days: 7));
    final closingDay = walletIst(cutoff).subtract(const Duration(days: 1));

    void openPayouts() => Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => PayoutsScreen(controller: controller)),
    );
    void openCod() => Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => CodCashScreen(controller: controller)),
    );

    return PageList(
      header: widget.header,
      children: [
        _EarningsPeriodPicker(
          period: _period,
          onChanged: (period) => setState(() => _period = period),
        ),
        gap12,
        _EarningsOverview(
          summary: summary,
          dateRange: _period.dateRange(today),
          onlineTime: _period == _EarningsPeriod.today
              ? RiderProgress(state, now, days: 1).onlineLabel
              : null,
        ),
        gap12,
        _WalletLinks(
          balances: balances,
          closingDay: closingDay,
          onCod: openCod,
          onPayouts: openPayouts,
        ),
        gap8,
        const Muted('Demo payout estimates include sample wallet activity.'),
        gap24,
        const SectionTitle('Earnings breakdown'),
        gap8,
        _EarningsBreakdown(summary: summary),
        if (days.length > 1 && days.any((day) => day.amount > 0)) ...[
          gap16,
          _EarningsChart(days, monthly: _period == _EarningsPeriod.month),
        ],
        gap24,
        const SectionTitle('Manage earnings'),
        gap8,
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              IconTile(
                Icons.receipt_long_outlined,
                'Earnings History',
                'See recorded orders and wallet credits by day',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => _EarningsHistoryScreen(
                      controller: controller,
                      initialPeriod: _period,
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              IconTile(
                Icons.account_balance_outlined,
                'Bank details',
                state.account.label,
                onTap: widget.onBank,
              ),
              const Divider(height: 1),
              IconTile(
                Icons.emoji_events_outlined,
                'Incentives & Claims',
                'View daily incentive progress and wallet credits',
                onTap: widget.onIncentives,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EarningsOverview extends StatelessWidget {
  const _EarningsOverview({
    required this.summary,
    required this.dateRange,
    this.onlineTime,
  });

  final _EarningsSummary summary;
  final String dateRange;
  final String? onlineTime;

  @override
  Widget build(BuildContext context) {
    final deliveryLabel = summary.deliveries == 1 ? 'delivery' : 'deliveries';
    return FinanceHero(
      colors: const [Oxro.navy, Oxro.navyLight],
      icon: Icons.account_balance_wallet_outlined,
      label: 'Total earned',
      amount: rupees(summary.total),
      subtitle: dateRange,
      footer: Row(
        children: [
          const Icon(Icons.delivery_dining, color: Oxro.paleBlue, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: OxroText(
              '${summary.deliveries} $deliveryLabel'
              '${onlineTime == null ? '' : ' · $onlineTime online'}',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletLinks extends StatelessWidget {
  const _WalletLinks({
    required this.balances,
    required this.closingDay,
    required this.onCod,
    required this.onPayouts,
  });

  final SettlementAmounts balances;
  final DateTime closingDay;
  final VoidCallback onCod;
  final VoidCallback onPayouts;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final cards = [
        _WalletLink(
          icon: Icons.payments_outlined,
          title: 'Outstanding COD',
          amount: balances.cashOwed,
          detail: balances.cashOwed == 0 ? 'Balance clear' : 'View cash balance',
          amountColor: balances.cashOwed == 0 ? null : context.warning,
          onTap: onCod,
        ),
        _WalletLink(
          icon: Icons.account_balance_outlined,
          title: 'Estimated payout',
          amount: balances.payout,
          detail: 'Closes ${dateLabel(closingDay, 'EEE, d MMM')} (IST)',
          onTap: onPayouts,
        ),
      ];
      final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
      if (constraints.maxWidth < 288 || textScale > 1.25) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [cards.first, gap8, cards.last],
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: cards.first),
            const SizedBox(width: 10),
            Expanded(child: cards.last),
          ],
        ),
      );
    },
  );
}

class _WalletLink extends StatelessWidget {
  const _WalletLink({
    required this.icon,
    required this.title,
    required this.amount,
    required this.detail,
    required this.onTap,
    this.amountColor,
  });

  final IconData icon;
  final String title;
  final int amount;
  final String detail;
  final VoidCallback onTap;
  final Color? amountColor;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.all(13),
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            FinanceIcon(icon: icon, accent: FinanceColors.navy),
            const Spacer(),
            Icon(
              Icons.chevron_right_rounded,
              size: 19,
              color: context.colors.onSurfaceVariant,
            ),
          ],
        ),
        gap8,
        Heading(title, size: 13),
        gap4,
        Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Mono(
              rupees(amount),
              size: 24,
              color: amountColor ?? context.colors.onSurface,
            ),
          ),
        ),
        gap4,
        Muted(detail, size: 11),
      ],
    ),
  );
}

class _EarningsBreakdown extends StatelessWidget {
  const _EarningsBreakdown({required this.summary});

  final _EarningsSummary summary;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      children: [
        DetailRow('Order pay', rupees(summary.orderPay)),
        DetailRow('Order bonuses', rupees(summary.orderBonuses)),
        DetailRow('Customer tips', rupees(summary.tips)),
        DetailRow('Wallet credits', rupees(summary.credits)),
      ],
    ),
  );
}

class _EarningsHistoryScreen extends StatefulWidget {
  const _EarningsHistoryScreen({
    required this.controller,
    required this.initialPeriod,
  });

  final PartnerController controller;
  final _EarningsPeriod initialPeriod;

  @override
  State<_EarningsHistoryScreen> createState() => _EarningsHistoryScreenState();
}

class _EarningsHistoryScreenState extends State<_EarningsHistoryScreen> {
  late _EarningsPeriod _period = widget.initialPeriod;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: financeBackground(context),
    appBar: AppBar(title: const OxroText('Earnings History'), backgroundColor: financeBackground(context)),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) {
              final controller = widget.controller;
              final state = controller.snapshot;
              if (state == null) return const Center(child: CircularProgressIndicator());
              final today = walletDay(controller.clock.value);
              final days = _earningDays(state, _period.startsOn(today), today);
              final history = days.reversed.where((day) => day.hasEarnings).toList();
              final summary = _EarningsSummary(days);
              return PageList(
                children: [
                  _EarningsPeriodPicker(period: _period, onChanged: (period) => setState(() => _period = period)),
                  gap16,
                  _EarningsOverview(
                    summary: summary,
                    dateRange: _period.dateRange(today),
                  ),
                  gap24,
                  SectionTitle('Daily activity', trailing: Muted('${history.length} ${history.length == 1 ? 'day' : 'days'}')),
                  gap8,
                  if (history.isEmpty)
                    const EmptyPanel(Icons.receipt_long_outlined, 'No earnings yet', 'Completed orders and incentives for this period appear here.')
                  else
                    for (final entry in history) ...[
                      Panel(
                        color: context.colors.surfaceContainerLowest,
                        padding: EdgeInsets.zero,
                        child: _EarningHistoryDay(key: ValueKey((entry.day, _period)), entry: entry, expanded: _period == _EarningsPeriod.today),
                      ),
                      gap8,
                    ],
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _EarningsPeriodPicker extends StatelessWidget {
  const _EarningsPeriodPicker({required this.period, required this.onChanged});

  final _EarningsPeriod period;
  final ValueChanged<_EarningsPeriod> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: SegmentedButton<_EarningsPeriod>(
      showSelectedIcon: false,
      style: const ButtonStyle(
        padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 6)),
      ),
      segments: [
        for (final option in _EarningsPeriod.values)
          ButtonSegment(value: option, label: OxroText(option.label)),
      ],
      selected: {period},
      onSelectionChanged: (selection) => onChanged(selection.first),
    ),
  );
}

class _EarningDay {
  const _EarningDay(this.day, this.receipts, this.credits);
  final DateTime day;
  final List<OrderReceipt> receipts;
  final List<WalletCredit> credits;

  int get creditAmount => credits.fold(0, (sum, credit) => sum + credit.amount);
  int get deliveryAmount => receipts.fold(0, (sum, receipt) => sum + receipt.payout);
  int get amount => deliveryAmount + creditAmount;
  int get trips => receipts.length;
  bool get hasEarnings => receipts.isNotEmpty || credits.isNotEmpty;
}

class _EarningsSummary {
  const _EarningsSummary(this.days);

  final List<_EarningDay> days;

  Iterable<OrderReceipt> get _receipts => days.expand((day) => day.receipts);

  int get deliveries => days.fold(0, (sum, day) => sum + day.trips);
  int get total => days.fold(0, (sum, day) => sum + day.amount);
  int get credits => days.fold(0, (sum, day) => sum + day.creditAmount);
  int get orderBonuses => _receipts.fold(0, (sum, receipt) => sum + receipt.extra);
  int get tips => _receipts.fold(0, (sum, receipt) => sum + (receipt.riderPay?.tip ?? 0));
  int get orderPay => total - credits - orderBonuses - tips;
}

List<_EarningDay> _earningDays(
  PartnerSnapshot state,
  DateTime start,
  DateTime end,
) {
  return [
    for (
      var day = start;
      !day.isAfter(end);
      day = day.add(const Duration(days: 1))
    )
      _EarningDay(
        day,
        state.receiptsFor(day, includeSamples: false)
          ..sort((a, b) => b.completedAt.compareTo(a.completedAt)),
        state.creditsFor(day).toList()..sort((a, b) => b.at.compareTo(a.at)),
      ),
  ];
}

class _EarningsChart extends StatelessWidget {
  const _EarningsChart(this.days, {required this.monthly});
  final List<_EarningDay> days;
  final bool monthly;

  @override
  Widget build(BuildContext context) {
    final max = days.fold<int>(0, (a, b) => a > b.amount ? a : b.amount);
    return Panel(
      child: Column(
        children: [
          const SectionTitle('Daily earnings'),
          gap12,
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (index, entry) in days.indexed)
                Expanded(
                  child: Tooltip(
                    message:
                        '${dateLabel(entry.day)} · ${rupees(entry.amount)}',
                    child: Semantics(
                      label: '${dateLabel(entry.day)}: ${rupees(entry.amount)}',
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: monthly ? 1 : 4,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic,
                              height: max == 0
                                  ? 5
                                  : 5.0 + 110.0 * (entry.amount / max).clamp(0.0, 1.0).toDouble(),
                              decoration: BoxDecoration(
                                color: index == days.length - 1
                                    ? context.colors.onSurface
                                    : context.colors.primary,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(5),
                                ),
                              ),
                            ),
                            if (!monthly) ...[
                              gap4,
                              Muted(dateLabel(entry.day, 'E').substring(0, 2), size: 11),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (monthly) ...[
            gap8,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Muted(dateLabel(days.first.day, 'd MMM')),
                if (days.length > 1) Muted(dateLabel(days.last.day, 'd MMM')),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EarningHistoryDay extends StatelessWidget {
  const _EarningHistoryDay({
    super.key,
    required this.entry,
    required this.expanded,
  });

  final _EarningDay entry;
  final bool expanded;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    initiallyExpanded: expanded,
    shape: const Border(),
    collapsedShape: const Border(),
    leading: const FinanceIcon(icon: Icons.calendar_today_outlined, accent: FinanceColors.navy),
    title: Row(
      children: [
        Expanded(child: Heading(dateLabel(entry.day), size: 14)),
        const SizedBox(width: 8),
        Flexible(
          child: Mono(
            rupees(entry.amount),
            align: TextAlign.end,
            color: context.colors.onSurface,
          ),
        ),
      ],
    ),
    subtitle: Muted('${entry.trips} ${entry.trips == 1 ? 'trip' : 'trips'}'),
    children: [
      for (final credit in entry.credits)
        _Activity(
          Icons.emoji_events_outlined,
          credit.label,
          credit.dailyBonusTier == null
              ? dateLabel(walletIst(credit.at))
              : '${credit.dailyBonusTier!.deliveries} deliveries · Credited automatically',
          '+${rupees(credit.amount)}',
        ),
      for (final receipt in entry.receipts)
        if (receipt.riderPay case final pay?)
          ExpansionTile(
            key: ValueKey(receipt.id),
            leading: const FinanceIcon(icon: Icons.delivery_dining, accent: FinanceColors.navy),
            title: Heading(receipt.restaurant, size: 14),
            subtitle: Muted(
              '${receipt.id} · ${dateLabel(walletIst(receipt.completedAt), 'h:mm a')}'
              ' · ${rupees(receipt.payout)} earned',
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            children: [OrderPayBreakdown(pay: pay)],
          )
        else
          _Activity(
            Icons.delivery_dining,
            receipt.restaurant,
            '${receipt.id} · ${dateLabel(walletIst(receipt.completedAt), 'h:mm a')}',
            rupees(receipt.payout),
          ),
    ],
  );
}

class _Activity extends StatelessWidget {
  const _Activity(this.icon, this.title, this.description, this.amount);
  final IconData icon;
  final String title;
  final String description;
  final String amount;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: FinanceIcon(icon: icon, accent: FinanceColors.navy),
    title: Heading(title, size: 14),
    subtitle: Muted(description),
    trailing: Mono(amount, color: context.colors.onSurface),
  );
}
