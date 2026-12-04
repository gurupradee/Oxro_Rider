import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';

class BankDetailsScreen extends StatelessWidget {
  const BankDetailsScreen({super.key, required this.controller});
  final PartnerController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final state = controller.snapshot!;
      final account = state.account;
      final requests = state.bankChangeRequests;
      final pending = requests.any((r) => r.status == BankChangeStatus.pending);
      return Scaffold(
        appBar: AppBar(title: const OxroText('Bank Details')),
        body: SafeArea(top: false, child: PageList(children: [
          NavyPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Tag('ACTIVE ACCOUNT', tone: TagTone.green, icon: Icons.lock_outline),
            gap16,
            const Muted('PRIMARY PAYOUT ACCOUNT', color: Oxro.paleBlue), gap4,
            Heading(account.bank, color: Colors.white, size: 24), gap8,
            Heading('•••• •••• ${account.lastFour}', color: Colors.white, size: 20), gap8,
            const Muted('Weekly bank payouts', color: Oxro.paleBlue),
          ])), gap16,
          Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionTitle('Account details'), gap8,
            DetailRow('Account holder', account.holder),
            DetailRow('IFSC code', account.ifsc),
            DetailRow('Linked UPI ID', account.upi.isEmpty ? '—' : account.upi),
            gap16,
            const IconTile(Icons.shield_outlined, 'Protected payout details', 'Your current account stays active until a new account is reviewed and approved.'),
            gap12,
            FilledButton.icon(
              onPressed: controller.busy || pending ? null : () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => _BankChangeScreen(controller: controller))),
              icon: const Icon(Icons.edit_outlined),
              label: OxroText(pending ? 'Request pending' : 'Request Bank Account Change'),
            ),
          ])), gap16,
          if (requests.isNotEmpty) ...[
            const SectionTitle('Bank change requests'), gap8,
            for (final request in requests) ...[
              _RequestCard(request: request, controller: controller), gap12,
            ],
          ],
          const Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionTitle('Payout Schedule'), gap8,
            IconTile(Icons.calendar_today_outlined, 'Weekly settlement', 'Closes Sunday night (IST) · Wednesday payout target.'),
          ])), gap12,
          const Muted('Demo mode · Requests are saved on this device. Live OXRO Support review is not connected.', align: TextAlign.center),
        ])),
      );
    },
  );
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request, required this.controller});
  final BankChangeRequest request;
  final PartnerController controller;

  @override
  Widget build(BuildContext context) {
    final (label, tone, description) = switch (request.status) {
      BankChangeStatus.pending => ('Pending review', TagTone.amber, 'Saved locally; awaiting support integration. Your existing payout account is unchanged.'),
      BankChangeStatus.approved => ('Approved', TagTone.green, 'The requested account was activated at approval.'),
      BankChangeStatus.rejected => ('Rejected', TagTone.neutral, 'No payout account change was made by this request.'),
      BankChangeStatus.withdrawn => ('Withdrawn', TagTone.neutral, 'No payout account change was made by this request.'),
    };
    return Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(alignment: Alignment.centerLeft, child: Tag(label, tone: tone)), gap8,
      Heading(request.account.label, size: 18), gap4,
      Muted('${request.id} · ${dateLabel(request.createdAt.toLocal(), 'd MMM yyyy')}'), gap8,
      DetailRow('Account holder', request.account.holder),
      DetailRow('IFSC', request.account.ifsc), gap8,
      Muted(description, size: 13),
      if (request.reviewNote.isNotEmpty) ...[gap8, OxroText(request.reviewNote)],
      if (request.status == BankChangeStatus.pending) ...[
        gap12,
        OutlinedButton(onPressed: controller.busy ? null : () async {
          final ok = await confirm(context, 'Withdraw request?', 'Your existing bank account will stay active.', 'Withdraw');
          if (!ok || !context.mounted) return;
          await runAction(context, controller, () => controller.repository.withdrawBankChange(request.id), success: 'Request withdrawn.');
        }, child: const OxroText('Withdraw request')),
      ],
    ]));
  }
}

class _BankChangeScreen extends StatefulWidget {
  const _BankChangeScreen({required this.controller});
  final PartnerController controller;
  @override
  State<_BankChangeScreen> createState() => _BankChangeScreenState();
}

class _BankChangeScreenState extends State<_BankChangeScreen> {
  final _form = GlobalKey<FormState>();
  final _bank = TextEditingController();
  final _holder = TextEditingController();
  final _number = TextEditingController();
  final _repeat = TextEditingController();
  final _ifsc = TextEditingController();
  final _reason = TextEditingController();
  bool _showNumber = false;
  bool _showRepeat = false;
  bool _confirmed = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final field in [_bank, _holder, _number, _repeat, _ifsc, _reason]) {
      field.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) => (value?.trim().isEmpty ?? true) ? 'Required' : null;
  String? _validNumber(String? value) => RegExp(r'^\d{9,18}$').hasMatch(value ?? '') ? null : 'Enter 9 to 18 digits';
  List<TextInputFormatter> get _numberFormatters => [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(18)];

  Future<void> _submit() async {
    if (_saving || !_confirmed || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final number = _number.text;
    final account = PayoutAccount(bank: _bank.text.trim(), holder: _holder.text.trim(),
      lastFour: number.substring(number.length - 4), ifsc: _ifsc.text.trim().toUpperCase(), upi: '');
    final saved = await runAction(context, widget.controller,
      () => widget.controller.repository.requestBankChange(account, _reason.text),
      success: 'Bank change request saved for review.');
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const OxroText('Change Bank Account')),
    body: SafeArea(top: false, child: Form(key: _form, child: PageList(children: [
      const NavyPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.account_balance_outlined, color: Colors.white, size: 30), gap12,
        Heading('Secure payout update', color: Colors.white, size: 23), gap8,
        Muted('Submit new details for OXRO Support approval. Until then, your existing account stays active.', color: Oxro.paleBlue, size: 13),
      ])), gap16,
      const Panel(child: IconTile(Icons.info_outline, 'Demo only', 'Use sample bank details. Only the last four digits of the account number are saved locally. Do not enter real banking details, PINs or OTPs.')),
      gap16,
      const SectionTitle('New bank details'), gap12,
      TextFormField(controller: _bank, textCapitalization: TextCapitalization.words, maxLength: 80, decoration: const InputDecoration(label: OxroText('Bank name')), validator: _required), gap8,
      TextFormField(controller: _holder, textCapitalization: TextCapitalization.words, maxLength: 80, decoration: const InputDecoration(label: OxroText('Account holder name')), validator: _required), gap8,
      TextFormField(
        controller: _number,
        keyboardType: TextInputType.number,
        obscureText: !_showNumber,
        enableSuggestions: false,
        autocorrect: false,
        inputFormatters: _numberFormatters,
        decoration: InputDecoration(
          label: OxroText('New account number'),
          suffixIcon: IconButton(
            tooltip: _showNumber ? 'Hide account number' : 'View account number',
            icon: Icon(_showNumber ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            onPressed: () => setState(() => _showNumber = !_showNumber),
          ),
        ),
        validator: _validNumber,
      ), gap12,
      TextFormField(
        controller: _repeat,
        keyboardType: TextInputType.number,
        obscureText: !_showRepeat,
        enableSuggestions: false,
        autocorrect: false,
        inputFormatters: _numberFormatters,
        decoration: InputDecoration(
          label: OxroText('Re-enter account number'),
          suffixIcon: IconButton(
            tooltip: _showRepeat ? 'Hide re-entered account number' : 'View re-entered account number',
            icon: Icon(_showRepeat ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            onPressed: () => setState(() => _showRepeat = !_showRepeat),
          ),
        ),
        validator: (v) => _validNumber(v) ?? (v == _number.text ? null : 'Account numbers do not match'),
      ), gap12,
      TextFormField(controller: _ifsc, textCapitalization: TextCapitalization.characters, maxLength: 11, decoration: const InputDecoration(label: OxroText('IFSC code')), validator: (v) => RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(v?.trim().toUpperCase() ?? '') ? null : 'Enter a valid IFSC format'), gap16,
      const SectionTitle('Request to OXRO Support'), gap12,
      TextFormField(controller: _reason, maxLength: 300, minLines: 3, maxLines: 5, decoration: const InputDecoration(label: OxroText('Reason for changing bank account'), alignLabelWithHint: true), validator: (v) => (v?.trim().length ?? 0) < 10 ? 'Enter at least 10 characters' : null),
      CheckboxListTile(contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, value: _confirmed, onChanged: _saving ? null : (v) => setState(() => _confirmed = v ?? false), title: const OxroText('I understand my current payout account remains active until approval.')),
      gap12,
      FilledButton.icon(onPressed: !_confirmed || _saving ? null : _submit, icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_outlined), label: const OxroText('Submit Change Request')),
      gap8,
      const Muted('Saved locally in demo mode. No request is sent to a real support team yet.', align: TextAlign.center),
    ]))),
  );
}
