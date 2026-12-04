import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../data/models.dart';
import '../../ui/components.dart';
import '../../ui/oxro_localization.dart';
import '../../ui/theme.dart';

typedef CustomerPaymentCallback = Future<bool> Function(
  PaymentMode mode, {int? collectedAmount});

final _paymentButtonStyle = FilledButton.styleFrom(
  backgroundColor: const Color(0xffc74b00), foregroundColor: Colors.white,
  minimumSize: const Size.fromHeight(52),
);

/// COD collection only. No payment is recorded by opening either screen.
class CustomerPaymentScreen extends StatefulWidget {
  const CustomerPaymentScreen({super.key, required this.order, required this.onPayment});
  final DeliveryOrder order;
  final CustomerPaymentCallback onPayment;

  @override
  State<CustomerPaymentScreen> createState() => _CustomerPaymentScreenState();
}

class _CustomerPaymentScreenState extends State<CustomerPaymentScreen> {
  bool _busy = false;

  Future<void> _collect(bool cash) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final paid = await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
        builder: (_) => cash
            ? _CashCollectionScreen(order: widget.order, onPayment: widget.onPayment)
            : _UpiCollectionScreen(order: widget.order, onPayment: widget.onPayment),
      ));
      if (paid == true && mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Close',
        onPressed: _busy ? null : () => Navigator.of(context).pop()),
      centerTitle: true,
      title: const OxroText('Collect payment'),
    ),
    body: SafeArea(child: PageList(children: [
      const Muted('Amount to collect', align: TextAlign.center, size: 14),
      gap8,
      Mono(rupees(widget.order.total), size: 38, align: TextAlign.center),
      gap24,
      Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Heading('Test UPI collection', align: TextAlign.center),
        gap8,
        const Muted('Simulate a UPI payment for this order.', align: TextAlign.center, size: 14),
        gap24,
        Icon(Icons.qr_code_scanner_rounded, size: 68, color: context.colors.primary),
        gap24,
        FilledButton.icon(style: _paymentButtonStyle,
          onPressed: _busy ? null : () => _collect(false),
          icon: const Icon(Icons.qr_code_scanner), label: const OxroText('Show demo QR')),
      ])),
      gap24,
      const Row(children: [Expanded(child: Divider()), Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Muted('or')), Expanded(child: Divider())]),
      gap24,
      OutlinedButton.icon(
        onPressed: _busy ? null : () => _collect(true),
        icon: const Icon(Icons.payments_outlined), label: const OxroText('Collect Cash')),
    ])),
  );
}

class _CashCollectionScreen extends StatefulWidget {
  const _CashCollectionScreen({required this.order, required this.onPayment});
  final DeliveryOrder order;
  final CustomerPaymentCallback onPayment;
  @override
  State<_CashCollectionScreen> createState() => _CashCollectionScreenState();
}

class _CashCollectionScreenState extends State<_CashCollectionScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _repeat = TextEditingController();
  bool _saving = false;
  bool _saved = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _repeat.dispose();
    super.dispose();
  }

  String? _validate(String? text, {bool repeat = false}) {
    final entered = int.tryParse(text?.trim() ?? '');
    if (entered == null || entered <= 0) return 'Enter a valid cash amount';
    if (repeat && entered != int.tryParse(_amount.text.trim())) return 'Amounts do not match';
    if (entered != widget.order.total) return 'Amount must match ${rupees(widget.order.total)}';
    return null;
  }

  Future<void> _confirm() async {
    if (_saving || _saved || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() { _saving = true; _error = null; });
    var saved = false;
    try {
      saved = await widget.onPayment(PaymentMode.cash, collectedAmount: int.parse(_amount.text.trim()));
    } catch (_) { /* Show a retryable error without claiming success. */ }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = saved;
      _error = saved ? null : 'Could not record payment. Please try again.';
    });
  }

  Widget _field(TextEditingController controller, String label, {bool repeat = false}) => TextFormField(
    controller: controller,
    enabled: !_saving,
    keyboardType: TextInputType.number,
    inputFormatters: [
      TextInputFormatter.withFunction((oldValue, newValue) =>
        RegExp(r'^\d{0,9}$').hasMatch(newValue.text) ? newValue : oldValue),
    ],
    textInputAction: repeat ? TextInputAction.done : TextInputAction.next,
    onFieldSubmitted: repeat ? (_) => _confirm() : null,
    decoration: InputDecoration(label: OxroText(label), prefixText: '₹ '),
    validator: (text) => _validate(text, repeat: repeat),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving && !_saved,
    child: Scaffold(
      appBar: AppBar(title: OxroText(_saved ? 'Payment confirmed' : 'Collect Cash'), automaticallyImplyLeading: !_saving && !_saved),
      body: SafeArea(child: _saved
        ? PageList(children: [
            gap24,
            Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Icon(Icons.check_circle_rounded, color: context.success, size: 72),
              gap16,
              const Heading('Correct cash collected', align: TextAlign.center, size: 23),
              gap12,
              Mono(rupees(widget.order.total), size: 30, align: TextAlign.center, color: context.success),
              gap8,
              const Muted('Cash collected from the customer matches OXRO’s bill amount.', align: TextAlign.center, size: 14),
              gap24,
              FilledButton(style: _paymentButtonStyle, onPressed: () => Navigator.of(context).pop(true), child: const OxroText('Continue')),
            ])),
          ])
        : Form(key: _form, child: PageList(children: [
            const Muted('Amount to collect', align: TextAlign.center, size: 14),
            gap8,
            Mono(rupees(widget.order.total), size: 36, align: TextAlign.center),
            gap24,
            _field(_amount, 'Enter collected amount'),
            gap16,
            _field(_repeat, 'Re-enter amount', repeat: true),
            gap16,
            if (_error != null) ...[OxroText(_error!, style: TextStyle(color: context.colors.error)), gap12],
            FilledButton(style: _paymentButtonStyle, onPressed: _saving ? null : _confirm,
              child: _saving ? const OxroText('Saving…') : const OxroText('Cash Collected')),
            gap16,
            const Muted('or', align: TextAlign.center),
            gap8,
            TextButton(onPressed: _saving ? null : () async {
              setState(() => _saving = true);
              try {
                final paid = await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
                  builder: (_) => _UpiCollectionScreen(order: widget.order, onPayment: widget.onPayment),
                ));
                if (paid == true && mounted) Navigator.of(context).pop(true);
              } finally {
                if (mounted) setState(() => _saving = false);
              }
            }, child: const OxroText('Show demo QR')),
          ]))),
    ),
  );
}

class _UpiCollectionScreen extends StatefulWidget {
  const _UpiCollectionScreen({required this.order, required this.onPayment});
  final DeliveryOrder order;
  final CustomerPaymentCallback onPayment;
  @override
  State<_UpiCollectionScreen> createState() => _UpiCollectionScreenState();
}

class _UpiCollectionScreenState extends State<_UpiCollectionScreen> {
  bool _saving = false;
  String? _error;

  Future<void> _confirm() async {
    if (_saving) return;
    setState(() { _saving = true; _error = null; });
    var paid = false;
    try { paid = await widget.onPayment(PaymentMode.upi); } catch (_) { /* Retry below. */ }
    if (!mounted) return;
    if (paid) {
      Navigator.of(context).pop(true);
    } else {
      setState(() { _saving = false; _error = 'Could not record payment. Please try again.'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final qrData = Uri(
      scheme: 'oxro-demo',
      host: 'payment',
      queryParameters: {
        'order_id': order.id,
        'amount': order.total.toString(),
        'currency': 'INR',
      },
    ).toString();
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: const OxroText('Demo UPI payment'),
          automaticallyImplyLeading: !_saving,
        ),
        body: SafeArea(child: PageList(children: [
          Muted('Order #${order.id}', align: TextAlign.center, size: 14),
          gap8,
          Mono(rupees(order.total), size: 36, align: TextAlign.center),
          gap16,
          Center(child: QrImageView(
            data: qrData,
            size: 216,
            padding: const EdgeInsets.all(24),
            backgroundColor: Colors.white,
            semanticsLabel: 'Demo QR for order ${order.id}',
          )),
          gap12,
          const Muted(
            'This test QR contains the order ID and amount. Use the button below to simulate payment.',
            align: TextAlign.center,
            size: 14,
          ),
          if (_error != null) ...[
            gap8,
            OxroText(_error!, style: TextStyle(color: context.colors.error)),
          ],
          gap16,
          FilledButton(
            style: _paymentButtonStyle,
            onPressed: _saving ? null : _confirm,
            child: OxroText(_saving ? 'Saving…' : 'Simulate UPI payment'),
          ),
        ])),
      ),
    );
  }
}
