import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';
import 'package:share_plus/share_plus.dart';

import '../data/weekly_statement_pdf.dart';

import '../data/models.dart';
import '../data/partner_controller.dart';
import '../data/payout_statement.dart';
import '../ui/components.dart';
import '../ui/theme.dart';
import '../ui/finance_design.dart';
import 'account/bank_details_screen.dart';
import 'wallet_panel.dart';

enum _ActivityFilter {
  all('All'),
  bank('Bank payouts'),
  deductions('Deductions & deposits');

  const _ActivityFilter(this.label);
  final String label;

  bool includes(PayoutActivity entry) => switch (this) {
    all => true,
    bank => entry.hasBankPayout,
    deductions => entry.hasDebit,
  };
}

class PayoutsScreen extends StatefulWidget {
  const PayoutsScreen({super.key, required this.controller});

  final PartnerController controller;

  @override
  State<PayoutsScreen> createState() => _PayoutsScreenState();
}

class _PayoutsScreenState extends State<PayoutsScreen> {
  _ActivityFilter _filter = _ActivityFilter.all;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: financeBackground(context),
    appBar: AppBar(title: const OxroText('Payouts'), backgroundColor: financeBackground(context)),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) {
              final state = widget.controller.snapshot;
              if (state == null) return const Center(child: CircularProgressIndicator());
              final statement = PayoutStatement(state);
              final activity = statement.activity
                  .where(_filter.includes)
                  .toList();
              return PageList(
                children: [
                  _PayoutSummary(
                    statement: statement,
                    account: state.account,
                    onBank: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) =>
                            BankDetailsScreen(controller: widget.controller),
                      ),
                    ),
                  ),
                  gap12,
                  const SectionTitle('Upcoming payout'),
                  gap8,
                  WeeklyPayoutPanel(controller: widget.controller),
                  gap24,
                  const SectionTitle('Payout activity'),
                  gap8,
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final filter in _ActivityFilter.values)
                        ChoiceChip(
                          label: OxroText(filter.label),
                          selected: _filter == filter,
                          selectedColor: financeTint(context, FinanceColors.navy, strength: .18),
                          backgroundColor: financeTint(context, FinanceColors.navy, strength: .04),
                          onSelected: (selected) {
                            if (selected) setState(() => _filter = filter);
                          },
                        ),
                    ],
                  ),
                  gap8,
                  if (activity.isEmpty)
                    EmptyPanel(
                      Icons.receipt_long_outlined,
                      'No payout activity',
                      switch (_filter) {
                        _ActivityFilter.all =>
                          'Settlements, bank transfers and COD deposits appear here.',
                        _ActivityFilter.bank =>
                          'Bank payouts appear here once a payout is scheduled.',
                        _ActivityFilter.deductions =>
                          'Earnings deductions and COD deposits appear here.',
                      },
                    )
                  else
                    for (final entry in activity) ...[
                      switch (entry) {
                        SettlementActivity(:final record) => _SettlementTile(
                          key: ValueKey(record.id),
                          activity: entry,
                          controller: widget.controller,
                        ),
                        BankWithdrawalActivity(:final withdrawal) =>
                          _TransferTile(
                            icon: Icons.south_west_rounded,
                            title: 'Wallet payout to bank',
                            subtitle:
                                '${_dateInIndia(withdrawal.at)} · ${withdrawal.destination}',
                            amount: withdrawal.amount,
                          ),
                        CashDepositActivity(:final entry) => _TransferTile(
                          icon: Icons.north_east_rounded,
                          title: 'COD deposit to OXRO',
                          subtitle:
                              '${_dateInIndia(entry.at)}\nRef. ${entry.reference}',
                          amount: -entry.amount,
                        ),
                      },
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

class _PayoutSummary extends StatelessWidget {
  const _PayoutSummary({
    required this.statement,
    required this.account,
    required this.onBank,
  });

  final PayoutStatement statement;
  final PayoutAccount account;
  final VoidCallback onBank;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FinanceHero(
        colors: const [Color(0xff002046), Color(0xff1b365d)],
        icon: Icons.account_balance_outlined,
        label: 'Total paid to bank',
        amount: rupees(statement.paidToBank),
        subtitle: 'Demo payout records',
        footer: const Row(children: [
          Icon(Icons.check_circle_outline, color: Color(0xffd9e5f5), size: 20),
          SizedBox(width: 8),
          Expanded(child: OxroText('Completed bank payouts', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
        ]),
      ),
      gap12,
      FinanceMetric(
        label: 'Deducted from earnings',
        amount: statement.deductedFromEarnings > 0 ? '−${rupees(statement.deductedFromEarnings)}' : rupees(0),
        icon: Icons.south_west_rounded,
        accent: FinanceColors.navy,
      ),
      gap12,
      Panel(
        color: context.colors.surfaceContainerLowest,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const FinanceIcon(icon: Icons.account_balance_outlined, accent: FinanceColors.navy),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Heading('Payout bank account', size: 14), gap4,
              Muted(account.label, size: 13),
            ])),
          ]),
          gap12,
          SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: onBank, icon: const Icon(Icons.settings_outlined, size: 18), label: const OxroText('Manage bank account'))),
        ]),
      ),
    ],
  );
}

class _SettlementTile extends StatelessWidget {
  const _SettlementTile({
    super.key,
    required this.activity,
    required this.controller,
  });

  final SettlementActivity activity;
  final PartnerController controller;

  @override
  Widget build(BuildContext context) {
    final record = activity.record;
    final amounts = record.amounts;
    final (status, tone, icon) = switch (record.status) {
      PayoutStatus.paid => (
        'Paid to bank',
        TagTone.green,
        Icons.check_circle_outline,
      ),
      PayoutStatus.pending => ('Pending', TagTone.neutral, Icons.schedule),
      PayoutStatus.failed => ('Failed', TagTone.amber, Icons.error_outline),
      PayoutStatus.noPayout => (
        'No bank payout',
        TagTone.neutral,
        Icons.receipt_long_outlined,
      ),
    };
    final closed = walletIst(record.cutoff);
    final label = record.demoClose ? 'Demo settlement' : 'Weekly settlement';
    final period = record.demoClose
        ? _dateInIndia(record.cutoff)
        : '${dateLabel(closed.subtract(const Duration(days: 7)), 'd MMM')}'
              ' – ${dateLabel(closed.subtract(const Duration(days: 1)), 'd MMM yyyy')}';
    final deduction = activity.earningsDeduction;
    const accent = FinanceColors.navy;

    return Panel(
      color: context.colors.surfaceContainerLowest,
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: FinanceIcon(icon: icon, accent: accent),
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        title: Row(
          children: [
            Expanded(child: Heading(label, size: 15)),
            const SizedBox(width: 8),
            Flexible(
              child: Mono(
                activity.bankPaid > 0
                    ? '+${rupees(activity.bankPaid)}'
                    : rupees(amounts.payout),
                align: TextAlign.end,
                color: activity.bankPaid > 0
                    ? context.success
                    : context.colors.onSurface,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Muted(period),
              gap4,
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Tag(status, tone: tone, icon: icon),
                  if (deduction > 0)
                    Muted(
                      '−${rupees(deduction)} deducted',
                      color: context.colors.onSurface,
                    ),
                ],
              ),
            ],
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        children: [
          const Divider(height: 16),
          DetailRow('Earnings before deductions', rupees(amounts.earnings)),
          if (record.earningsLines.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Heading('Order & bonus breakdown', size: 14),
              children: [
                for (final line in record.earningsLines)
                  _SettlementEarningRow(line),
              ],
            ),
          if (amounts.cashOffset > 0)
            DetailRow(
              'COD cash offset',
              '−${rupees(amounts.cashOffset)}',
              color: context.colors.onSurface,
            ),
          if (amounts.adjustmentOffset > 0)
            DetailRow(
              'Adjustment deduction',
              '−${rupees(amounts.adjustmentOffset)}',
              color: context.colors.onSurface,
            ),
          DetailRow(
            'Net bank payout',
            rupees(amounts.payout),
            emphasis: true,
            color: activity.bankPaid > 0 ? context.success : null,
          ),
          if (activity.hasBankPayout)
            DetailRow('Destination', record.destination),
          if (record.paidAt case final paidAt?)
            DetailRow('Marked paid (IST)', _dateTimeInIndia(paidAt)),
          if (amounts.cashCarried > 0)
            DetailRow('COD carried forward', rupees(amounts.cashCarried)),
          if (amounts.adjustmentsCarried > 0)
            DetailRow(
              'Adjustments carried forward',
              rupees(amounts.adjustmentsCarried),
            ),
          gap12,
          _StatementExportButton(record: record),
          if (record.status == PayoutStatus.pending) ...[
            gap8,
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonal(
                  onPressed: controller.busy
                      ? null
                      : () => _update(context, PayoutStatus.paid),
                  child: const OxroText('Simulate Paid'),
                ),
                OutlinedButton(
                  onPressed: controller.busy
                      ? null
                      : () => _update(context, PayoutStatus.failed),
                  child: const OxroText('Simulate Failure'),
                ),
              ],
            ),
          ],
          if (record.status == PayoutStatus.failed)
            OutlinedButton(
              onPressed: controller.busy
                  ? null
                  : () => _update(context, PayoutStatus.pending),
              child: const OxroText('Retry Demo Payout'),
            ),
        ],
      ),
    );
  }

  void _update(BuildContext context, PayoutStatus status) => runAction(
    context,
    controller,
    () => controller.repository.updateDemoPayout(activity.record.id, status),
  );
}

class _SettlementEarningRow extends StatelessWidget {
  const _SettlementEarningRow(this.line);

  final SettlementEarningLine line;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (line.orderId case final id?) '#$id',
      if (line.at case final at?) _dateInIndia(at),
    ];
    return IconTile(
      line.orderId != null
          ? Icons.delivery_dining
          : Icons.receipt_long_outlined,
      line.label,
      details.join(' · '),
      trailing: Mono(
        '${line.amount < 0 ? '−' : '+'}${rupees(line.amount.abs())}',
        color: context.colors.onSurface,
      ),
    );
  }
}

class _TransferTile extends StatelessWidget {
  const _TransferTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final credit = amount >= 0;
    final color = context.colors.onSurface;
    return Panel(
      color: context.colors.surfaceContainerLowest,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: financeTint(context, FinanceColors.navy, strength: .065),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: context.colors.primary, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Heading(title, size: 14), gap4, Muted(subtitle)],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Mono(
              '${credit ? '+' : '−'}${rupees(amount.abs())}',
              color: color,
              align: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

String _dateInIndia(DateTime at) => dateLabel(walletIst(at), 'd MMM yyyy');

String _dateTimeInIndia(DateTime at) =>
    dateLabel(walletIst(at), 'd MMM yyyy, h:mm a');

class _StatementExportButton extends StatefulWidget {
  const _StatementExportButton({required this.record});
  final WeeklySettlement record;
  @override
  State<_StatementExportButton> createState() => _StatementExportButtonState();
}

class _StatementExportButtonState extends State<_StatementExportButton> {
  bool _exporting = false;
  Future<void> _export() async {
    final record = widget.record;
    final render = context.findRenderObject();
    final origin = render is RenderBox && render.hasSize ? render.localToGlobal(Offset.zero) & render.size : null;
    setState(() => _exporting = true);
    try {
      final bytes = await buildWeeklyStatementPdf(record);
      if (!mounted) return;
      await Share.shareXFiles([
        XFile.fromData(bytes, mimeType: 'application/pdf'),
      ], fileNameOverrides: ['OXRO-settlement-${record.cutoff.millisecondsSinceEpoch}.pdf'], sharePositionOrigin: origin);
    } catch (_) {
      if (mounted) notice(context, 'Could not export the PDF. Please try again.');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }
  @override
  Widget build(BuildContext context) => SizedBox(width: double.infinity, child: OutlinedButton.icon(
    onPressed: _exporting ? null : _export,
    icon: const Icon(Icons.picture_as_pdf_outlined),
    label: OxroText(_exporting ? 'Preparing statement...' : 'Download / Share PDF'),
  ));
}
