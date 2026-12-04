import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';
import 'delivery_components.dart';
import 'customer_payment_screen.dart';
import 'delivery_help.dart' show showCodPaymentHelp;

class VerificationPaymentScreen extends StatefulWidget {
  const VerificationPaymentScreen({
    super.key,
    required this.delivery,
    required this.busy,
    required this.onVerify,
    required this.onPayment,
    this.onComplete,
    this.exceptionPanel,
  });
  final ActiveDelivery delivery;
  final bool busy;
  final ValueChanged<String> onVerify;
  final CustomerPaymentCallback onPayment;
  final VoidCallback? onComplete;
  final Widget? exceptionPanel;

  @override
  State<VerificationPaymentScreen> createState() =>
      _VerificationPaymentScreenState();
}

class _VerificationPaymentScreenState extends State<VerificationPaymentScreen> {
  final _pin = TextEditingController();
  bool _openingPayment = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final delivery = widget.delivery;
    final order = delivery.order;
    final amount = rupees(order.total);
    final payment = delivery.payment;
    return Scaffold(
      appBar: DeliveryAppBar(
        order,
        'VERIFY',
        '${order.customer} · $amount Order',
        stage: DeliveryStage.verification,
      ),
      body: SafeArea(
        top: false,
        child: PageList(
          children: [
            if (widget.exceptionPanel != null) widget.exceptionPanel!,
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Heading(order.customer, size: 18),
                  gap4,
                  Muted(order.dropAddress),
                ],
              ),
            ),
            gap16,
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Muted('STEP 1 · CUSTOMER PIN'),
                  gap8,
                  SectionTitle(
                    'Customer OTP',
                    trailing: Tag(
                      delivery.verified ? 'Verified' : 'Pending',
                      tone: delivery.verified ? TagTone.green : TagTone.amber,
                    ),
                  ),
                  gap4,
                  Muted(
                    'Ask ${order.customer.split(' ').first} for the 4-digit delivery PIN.',
                  ),
                  gap12,
                  if (!delivery.verified) ...[
                    TextField(
                      controller: _pin,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      enabled: !widget.busy,
                      style: const TextStyle(
                        fontFeatures: [FontFeature.tabularFigures()],
                        fontSize: 25,
                        letterSpacing: 8,
                      ),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _verify(context),
                      decoration: const InputDecoration(
                        label: OxroText('Delivery PIN'),
                        hint: OxroText('––––'),
                        counterText: '',
                      ),
                    ),
                    gap8,
                    if (order.demoCustomerPin case final pin?)
                      TextButton(
                        onPressed: widget.busy ? null : () => _pin.text = pin,
                        child: OxroText('Use Demo OTP ($pin)'),
                      ),
                    FilledButton(
                      onPressed: widget.busy ? null : () => _verify(context),
                      child: const OxroText('Verify OTP'),
                    ),
                  ],
                ],
              ),
            ),
            gap16,
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Muted('STEP 2 · PAYMENT'),
                  gap8,
                  SectionTitle(
                    order.prepaid ? 'Order Payment Mode' : 'Collect payment',
                    trailing: Mono(amount, color: context.success),
                  ),
                  gap8,
                  if (payment != null) ...[
                    Tag(
                      switch (payment) {
                        PaymentMode.prepaid => 'Prepaid confirmed',
                        PaymentMode.cash => 'Cash collected · $amount',
                        PaymentMode.upi => 'UPI recorded · $amount',
                      },
                      tone: TagTone.green,
                      icon: Icons.verified_outlined,
                    ),
                    gap8,
                    const Muted('Hand the food to the customer before completing the delivery.'),
                  ] else if (order.prepaid) ...[
                    const Tag('Paid with Online', tone: TagTone.green),
                    gap8,
                    const Muted(
                      'Paid during checkout. No collection required.',
                    ),
                    gap12,
                    OutlinedButton(
                      onPressed: delivery.verified && !widget.busy
                          ? () => widget.onPayment(PaymentMode.prepaid)
                          : null,
                      child: const OxroText('Confirm Prepaid Order'),
                    ),
                  ] else ...[
                    Muted('Please collect payment from ${order.customer}.'),
                    gap12,
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xffc74b00),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: delivery.canReturnUnpaidCod && !widget.busy && !_openingPayment
                          ? () => _openPayment()
                          : null,
                      icon: const Icon(Icons.payments_outlined),
                      label: OxroText('Collect payment $amount'),
                    ),
                    if (delivery.canReturnUnpaidCod) ...[
                      gap8,
                      OutlinedButton.icon(
                        onPressed: widget.busy || _openingPayment
                            ? null
                            : () => _openPayment(showHelp: true),
                        icon: const Icon(Icons.help_outline),
                        label: const OxroText('Payment issue'),
                      ),
                    ],
                    if (!delivery.verified) ...[
                      gap8,
                      const Muted('Verify the customer OTP to collect payment.'),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          onPressed: delivery.verified && payment != null && !widget.busy && !_openingPayment
              ? widget.onComplete
              : null,
          child: const OxroText('Complete Delivery'),
        ),
      ),
    );
  }

  void _verify(BuildContext context) {
    if (_pin.text.length != 4) {
      notice(context, 'Enter all four digits to verify.');
      return;
    }
    FocusScope.of(context).unfocus();
    widget.onVerify(_pin.text);
  }

  Future<void> _openPayment({bool showHelp = false}) async {
    if (_openingPayment || widget.busy || !widget.delivery.canReturnUnpaidCod) {
      return;
    }
    setState(() => _openingPayment = true);
    try {
      if (showHelp && !await showCodPaymentHelp(context, widget.delivery.order)) {
        return;
      }
      if (!mounted || widget.busy || !widget.delivery.canReturnUnpaidCod) return;
      await Navigator.of(context).push<void>(MaterialPageRoute<void>(
        builder: (_) => CustomerPaymentScreen(
          order: widget.delivery.order,
          onPayment: widget.onPayment,
        ),
      ));
    } finally {
      if (mounted) setState(() => _openingPayment = false);
    }
  }
}
