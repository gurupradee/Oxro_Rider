import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';
import 'package:intl/intl.dart';
import '../../data/account_support_store.dart';
import '../../data/demo_catalog.dart';
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';
import '../rider_safety_screen.dart';

class _HelpTopic {
  const _HelpTopic(this.title, this.subtitle, this.icon, this.guide);
  final String title, subtitle, guide;
  final IconData icon;
}

const _topics = [
  _HelpTopic('Order & delivery', 'Pickup, customer, OTP, wrong address', Icons.delivery_dining, 'For an active order, use the order screen to contact the restaurant or customer. If pickup is delayed, the customer is unavailable, or OTP is not working, use the order support option. Never mark an undelivered order complete.'),
  _HelpTopic('Cash & UPI payments', 'COD, QR, incorrect amount', Icons.payments_outlined, 'Check the order bill before confirming cash. For UPI, confirm that the correct amount was actually received. If the payment fails or the amounts do not match, keep delivery completion pending and contact support.'),
  _HelpTopic('Earnings & payouts', 'Wallet, cash balance, bank settlement', Icons.account_balance_wallet_outlined, 'Check Earnings and Payouts for the relevant date, cash ledger and settlement details. Include the settlement reference when requesting help. To change your payout account, open Profile > Bank Details and submit a bank change request there. Do not include full bank details, banking passwords or OTPs in a support message.'),
  _HelpTopic('Shifts & attendance', 'Booking, login time, cancellation', Icons.calendar_month_outlined, 'Check My Shifts for booked timings. If you cannot go online or attendance is incorrect, include the date and shift timing in your request.'),
  _HelpTopic('Incentives & rewards', 'Missing bonus or eligibility', Icons.card_giftcard, 'Open Incentives to check delivery milestones, required login duration and other eligibility conditions. Include the date and incentive name if your reward is missing.'),
  _HelpTopic('Account & verification', 'Documents, profile, delivery zone', Icons.manage_accounts_outlined, 'Use Edit Profile for your name, mobile number, email and photo. Edit your preferred delivery zones from Profile → Delivery Zones while offline. Account verification and vehicle changes need support review. Never share an OTP or identity document in the free-text message.'),
  _HelpTopic('App & technical issues', 'Location, maps, login, crashes', Icons.settings_suggest_outlined, 'Check your internet connection and location permissions. For recurring issues, describe what happened, the screen name and the error message.'),
  _HelpTopic('Safety & emergency', 'Accident, unsafe location, harassment', Icons.health_and_safety_outlined, 'If you are in immediate danger, move to a safe place if possible and contact local emergency services. Use your emergency contact if appropriate. A saved support request is not an emergency response channel.'),
];

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key, required this.controller});
  final PartnerController controller;
  @override
  Widget build(BuildContext context) {
    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    return Scaffold(appBar: AppBar(title: const OxroText('Help & Support')), body: SafeArea(top: false, child: PageList(children: [
      NavyPanel(child: Row(children: [
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Muted('${Oxro.appName} Support', color: Oxro.paleBlue), gap8,
          Heading('How can we help?', color: Colors.white, size: 25), gap8,
          Muted('Find help for your deliveries, payments and account.', color: Oxro.paleBlue, size: 13),
        ])), const SizedBox(width: 12),
        Container(width: 72, height: 72, decoration: BoxDecoration(color: Colors.white.withAlpha(22), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white.withAlpha(45))), child: const Icon(Icons.headset_mic_outlined, size: 38, color: Colors.white)),
      ])), gap16,
      Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Heading('My support requests', size: 17), gap4,
        const Muted('View saved requests and their references.'), gap12,
        OutlinedButton.icon(onPressed: () => open(SupportHistoryScreen(controller: controller)), icon: const Icon(Icons.receipt_long_outlined), label: const OxroText('View my requests')),
      ])), gap24,
      const SectionTitle('Choose a topic'), gap8,
      for (final topic in _topics) ...[
        Panel(padding: EdgeInsets.zero, child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          leading: Container(width: 44, height: 44, decoration: BoxDecoration(color: context.dark ? Oxro.navyLight : const Color(0xffeef3fc), borderRadius: BorderRadius.circular(13)), child: Icon(topic.icon, color: context.colors.primary)),
          title: OxroText(topic.title, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Muted(topic.subtitle), trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => open(_TopicScreen(controller: controller, topic: topic)),
        )), gap8,
      ], gap16,
      Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Heading('Still need help?', size: 20), gap8,
        const Muted('Write a custom message to OXRO Support. Your request will be saved on this device until the support service is connected.'), gap12,
        FilledButton.icon(onPressed: () => open(SupportRequestScreen(controller: controller)), icon: const Icon(Icons.mail_outline), label: const OxroText('Write a support request')),
      ])), gap12,
      const Muted('Demo mode · No live support agent or emergency dispatch is connected.', align: TextAlign.center),
    ])));
  }
}

class _TopicScreen extends StatelessWidget {
  const _TopicScreen({required this.controller, required this.topic});
  final PartnerController controller;
  final _HelpTopic topic;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: OxroText(topic.title)), body: SafeArea(top: false, child: PageList(children: [
    NavyPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(topic.icon, color: Colors.white, size: 34), gap12, Heading(topic.title, color: Colors.white, size: 24), gap8, Muted(topic.subtitle, color: Oxro.paleBlue)])), gap16,
    Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Heading('What you can do', size: 18), gap12, OxroText(topic.guide, style: const TextStyle(height: 1.5))])), gap16,
    if (topic.title == 'Safety & emergency') ...[FilledButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RiderSafetyScreen(controller: controller))), icon: const Icon(Icons.health_and_safety_outlined), label: const OxroText('Open Emergency SOS')), gap12],
    FilledButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SupportRequestScreen(controller: controller, initialCategory: topic.title))), icon: const Icon(Icons.mail_outline), label: const OxroText('Write a support request')),
  ])));
}

class SupportRequestScreen extends StatefulWidget {
  const SupportRequestScreen({super.key, required this.controller, this.initialCategory = 'Other / custom request', this.initialSubject = ''});
  final PartnerController controller;
  final String initialCategory;
  final String initialSubject;
  @override
  State<SupportRequestScreen> createState() => _SupportRequestScreenState();
}

class _SupportRequestScreenState extends State<SupportRequestScreen> {
  final _form = GlobalKey<FormState>();
  late final _setup = widget.controller.snapshot!.riderSetup;
  late final _store = AccountSupportStore(_setup.supportHistoryKey);
  late String _category = widget.initialCategory;
  late final _subject = TextEditingController(text: widget.initialSubject);
  final _message = TextEditingController();
  late final _order = TextEditingController(text: const ['Order & delivery', 'Cash & UPI payments'].contains(widget.initialCategory) ? (widget.controller.snapshot!.active?.order.id ?? '') : '');
  bool _saving = false;
  String? _error;
  AccountSupportTicket? _saved;
  @override
  void dispose() { _subject.dispose(); _message.dispose(); _order.dispose(); super.dispose(); }
  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() { _saving = true; _error = null; });
    try {
      final ticket = await _store.save(category: _category, subject: _subject.text, message: _message.text, orderId: _order.text);
      if (mounted) setState(() => _saved = ticket);
    } on FormatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to save the request. Please try again.');
    } finally { if (mounted) setState(() => _saving = false); }
  }
  @override
  Widget build(BuildContext context) {
    final saved = _saved;
    final categories = [..._topics.map((t) => t.title), 'Other / custom request'];
    return PopScope(canPop: !_saving, child: Scaffold(appBar: AppBar(title: const OxroText('Write to support')), body: SafeArea(top: false, child: saved != null ? PageList(children: [
      Panel(child: Column(children: [Icon(Icons.check_circle_outline, color: context.success, size: 64), gap16, const Heading('Request saved on this device', align: TextAlign.center), gap8, const Muted('Not sent to OXRO Support yet. A live support connection is required.', align: TextAlign.center), gap12, SelectableText(saved.id), gap12, const Tag('Local draft', tone: TagTone.amber)])), gap16,
      FilledButton(onPressed: () => Navigator.pop(context), child: const OxroText('Done')), gap8,
      OutlinedButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SupportHistoryScreen(controller: widget.controller))), child: const OxroText('View my requests')),
    ]) : Form(key: _form, child: PageList(children: [
      NavyPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.mail_outline, size: 30, color: Colors.white), gap12, Heading('Tell us what happened', size: 23, color: Colors.white), gap8, Muted('Describe your issue so support can understand your request.', color: Oxro.paleBlue)])), gap16,
      Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Muted('TO'), gap4, const Heading('OXRO Support Team', size: 17), gap8,
        const Tag('Offline demo · not connected', tone: TagTone.amber), gap12,
        const DetailRow('Partner ID', demoRiderId), DetailRow('Registered mobile', _setup.phone.isEmpty ? demoPhone : _setup.formattedPhone),
      ])), gap16,
      Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          DropdownButtonFormField<String>(initialValue: _category, isExpanded: true, decoration: const InputDecoration(label: OxroText('Category')), items: [for (final c in categories) DropdownMenuItem(value: c, child: OxroText(c, overflow: TextOverflow.ellipsis))], onChanged: _saving ? null : (v) { if (v != null) setState(() => _category = v); }), gap12,
          TextFormField(controller: _order, enabled: !_saving, maxLength: 80, decoration: const InputDecoration(label: OxroText('Order / reference ID (optional)'))), gap8,
        TextFormField(controller: _subject, enabled: !_saving, maxLength: 100, decoration: const InputDecoration(label: OxroText('Subject')), validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a subject.' : null), gap12,
        TextFormField(controller: _message, enabled: !_saving, minLines: 5, maxLines: 8, maxLength: 1500, textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(label: OxroText('Your message'), alignLabelWithHint: true, hint: OxroText('Describe the issue and when it happened.')), validator: (v) => (v ?? '').trim().length < 10 ? 'Enter at least 10 characters.' : null),
        const Muted('Do not include OTPs, passwords or full bank account details.'),
      ])), gap16,
      if (_error != null) ...[Muted(_error!, color: context.colors.error), gap8],
      FilledButton.icon(onPressed: _saving ? null : _save, icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.outgoing_mail), label: OxroText(_saving ? 'Saving...' : 'Save support request')),
      const Muted('This request is saved locally. It does not contact a support agent.', align: TextAlign.center),
      TextButton(onPressed: _saving ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SupportHistoryScreen(controller: widget.controller))), child: const OxroText('View existing requests')),
    ])))));
  }
}

class SupportHistoryScreen extends StatefulWidget {
  const SupportHistoryScreen({super.key, required this.controller});
  final PartnerController controller;
  @override
  State<SupportHistoryScreen> createState() => _SupportHistoryScreenState();
}

class _SupportHistoryScreenState extends State<SupportHistoryScreen> {
  late final _store = AccountSupportStore(widget.controller.snapshot!.riderSetup.supportHistoryKey);
  late Future<List<AccountSupportTicket>> _tickets = _store.load();
  bool _busy = false;
  Future<void> _withdraw(AccountSupportTicket ticket) async {
    if (_busy || !await confirm(context, 'Withdraw local request?', 'This removes the saved request from this device.', 'Withdraw') || !mounted) return;
    setState(() => _busy = true);
    try { await _store.withdraw(ticket.id); if (mounted) setState(() => _tickets = _store.load()); }
    catch (_) { if (mounted) notice(context, 'Could not withdraw the request.'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const OxroText('My support requests'), actions: [IconButton(tooltip: 'Refresh', onPressed: _busy ? null : () => setState(() => _tickets = _store.load()), icon: const Icon(Icons.refresh))]), body: SafeArea(top: false, child: FutureBuilder<List<AccountSupportTicket>>(future: _tickets, builder: (context, snapshot) {
    if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
    if (snapshot.hasError) return Center(child: OutlinedButton(onPressed: () => setState(() => _tickets = _store.load()), child: const OxroText('Could not load. Retry')));
    final tickets = snapshot.data ?? [];
    return PageList(children: [
      const Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Heading('Local request history', size: 18), gap8, Muted('These requests have not been sent. Review and approval status will be available when OXRO Support is connected.')])), gap16,
      if (tickets.isEmpty) const Panel(child: Column(children: [Icon(Icons.inbox_outlined, size: 40), gap12, Heading('No saved requests', size: 17), gap8, Muted('Your requests will appear here.')])),
      for (final ticket in tickets) ...[
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Muted(ticket.category)), const Tag('Local draft', tone: TagTone.amber)]), gap8,
          Heading(ticket.subject, size: 17), gap8, SelectableText(ticket.id), gap4, Muted(DateFormat('d MMM yyyy · h:mm a').format(ticket.createdAt)), gap12,
          if (ticket.orderId.isNotEmpty) DetailRow('Reference', ticket.orderId),
          if (ticket.isPhoneChange) DetailRow('Requested number', '+91 ${ticket.requestedPhone}'),
          OxroText(ticket.message), gap8,
          Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _busy ? null : () => _withdraw(ticket), child: const OxroText('Withdraw local request'))),
        ])), gap12,
      ],
    ]);
  })));
}
