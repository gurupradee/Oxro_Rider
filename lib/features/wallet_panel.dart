import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';

import '../data/models.dart';
import '../data/partner_controller.dart';
import '../ui/components.dart';
import '../ui/theme.dart';

class WeeklyPayoutPanel extends StatelessWidget {
  const WeeklyPayoutPanel({super.key, required this.controller});

  final PartnerController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.snapshot!;
    final balances = state.walletBalances();
    final nextClose = walletWeekStart(
      controller.clock.value,
    ).add(const Duration(days: 7));
    final closesOn = walletIst(nextClose).subtract(const Duration(days: 1));

    return Panel(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        leading: const Icon(Icons.calendar_today_outlined),
        title: const Heading('Current settlement estimate', size: 15),
        subtitle: Muted(
          '${rupees(balances.payout)} estimated bank payout',
          size: 13,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          Muted(
            'Closes ${dateLabel(closesOn)} at 11:59 PM IST · Wednesday payout target.',
          ),
          gap8,
          DetailRow('Earnings available', rupees(balances.earnings)),
          if (balances.cashOffset > 0)
            DetailRow(
              'COD deduction',
              '−${rupees(balances.cashOffset)}',
              color: context.colors.error,
            ),
          if (balances.adjustmentOffset > 0)
            DetailRow(
              'Adjustment deduction',
              '−${rupees(balances.adjustmentOffset)}',
              color: context.colors.error,
            ),
          const Divider(height: 16),
          DetailRow(
            'Estimated bank payout',
            rupees(balances.payout),
            emphasis: true,
          ),
          if (balances.cashCarried > 0)
            DetailRow('COD to carry forward', rupees(balances.cashCarried)),
          if (balances.adjustmentsCarried > 0)
            DetailRow(
              'Adjustments to carry forward',
              rupees(balances.adjustmentsCarried),
            ),
          if (state.wallet.unresolvedPayouts > 0)
            DetailRow(
              'Pending or failed payouts',
              rupees(state.wallet.unresolvedPayouts),
            ),
          gap8,
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: balances.earnings > 0 && !controller.busy
                  ? () => _closeDemoCycle(context)
                  : null,
              child: const OxroText('Run Demo Settlement'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _closeDemoCycle(BuildContext context) async {
    final accepted = await confirm(
      context,
      'Run demo settlement?',
      'Apply the current earnings to COD cash and adjustments. Any remaining payout is recorded as pending in the demo.',
      'Run Demo Settlement',
    );
    if (!accepted || !context.mounted) return;
    await runAction(
      context,
      controller,
      controller.repository.closeDemoWalletCycle,
      success: 'Demo settlement recorded.',
    );
  }
}
