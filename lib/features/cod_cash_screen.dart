import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';

import '../data/models.dart';
import '../data/partner_controller.dart';
import '../ui/theme.dart';
import 'cod_deposit_screen.dart';

class CodCashScreen extends StatelessWidget {
  const CodCashScreen({super.key, required this.controller});
  final PartnerController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const OxroText('COD Cash')),
    body: SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final state = controller.snapshot;
          if (state == null) return const Center(child: CircularProgressIndicator());
          final balances = state.walletBalances();
          final due = balances.cashOwed;
          final limit = state.wallet.cashCap;
          final available = state.codHeadroomFor(balances);
          final scheme = Theme.of(context).colorScheme;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                children: [
                  const OxroText('Cash overview', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  OxroText('Manage your cash on delivery balance.', style: TextStyle(color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Oxro.navy, Oxro.navyLight], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(children: [Icon(Icons.account_balance_wallet_outlined, color: Oxro.paleBlue, size: 22), SizedBox(width: 10), OxroText('COD available', style: TextStyle(color: Oxro.paleBlue, fontSize: 15, fontWeight: FontWeight.w600))]),
                      const SizedBox(height: 12),
                      FittedBox(fit: BoxFit.scaleDown, child: OxroText(rupees(available), style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w800, fontFeatures: Oxro.numericFontFeatures))),
                      const SizedBox(height: 20),
                      ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: limit > 0 ? (available / limit).clamp(0.0, 1.0).toDouble() : 0, minHeight: 7, backgroundColor: Colors.white24, valueColor: const AlwaysStoppedAnimation(Oxro.lime))),
                      const SizedBox(height: 10),
                      const OxroText('Available for new cash orders', style: TextStyle(color: Oxro.paleBlue, fontSize: 12)),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  _CashMetric(icon: Icons.shield_outlined, title: 'COD limit', amount: rupees(limit), accent: scheme.primary),
                  const SizedBox(height: 12),
                  _CashMetric(icon: Icons.payments_outlined, title: 'Amount to deposit', amount: rupees(due), accent: due > 0 ? Oxro.orange : Oxro.green),
                  if (available == 0) ...[
                    const SizedBox(height: 16),
                    OxroText('Cash order limit reached. Prepaid orders remain available.', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Oxro.navy, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(56), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: due > 0 && !controller.busy ? () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => CodDepositScreen(controller: controller))) : null,
                    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.payments_outlined), SizedBox(width: 10), OxroText('Deposit Cash', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)), SizedBox(width: 8), Icon(Icons.arrow_forward_rounded, size: 20)]),
                  ),
                  if (due == 0) ...[
                    const SizedBox(height: 12),
                    const OxroText('Your COD balance is clear.', textAlign: TextAlign.center),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _CashMetric extends StatelessWidget {
  const _CashMetric({required this.icon, required this.title, required this.amount, required this.accent});
  final IconData icon;
  final String title, amount;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: colors.surfaceContainerLowest, border: Border.all(color: colors.outlineVariant), borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Container(width: 46, height: 46, decoration: BoxDecoration(color: accent.withValues(alpha: .1), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: accent)),
        const SizedBox(width: 13),
        Expanded(child: OxroText(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
        const SizedBox(width: 8),
        Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: OxroText(amount, style: TextStyle(color: accent, fontSize: 24, fontWeight: FontWeight.w800, fontFeatures: Oxro.numericFontFeatures)))),
      ]),
    );
  }
}
