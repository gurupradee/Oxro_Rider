import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models.dart';
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';

class _DocumentSpec {
  const _DocumentSpec(this.key, this.title, this.description, this.icon, {this.expiring = false, this.vehicle = false});
  final String key, title, description;
  final IconData icon;
  final bool expiring, vehicle;
}

const _documents = [
  _DocumentSpec('aadhaar', 'Aadhaar Card', 'Identity document', Icons.badge_outlined),
  _DocumentSpec('pan', 'PAN Card', 'Tax and payout identity', Icons.account_balance_wallet_outlined),
  _DocumentSpec('dl', 'Driving Licence', 'Driving eligibility', Icons.credit_card_outlined, expiring: true, vehicle: true),
  _DocumentSpec('rc', 'Vehicle RC', 'Vehicle registration', Icons.two_wheeler_outlined, expiring: true, vehicle: true),
  _DocumentSpec('insurance', 'Vehicle Insurance', 'Policy renewal', Icons.shield_outlined, expiring: true, vehicle: true),
];

String _expiryKey(RiderSetup setup, _DocumentSpec doc) => 'oxro.demo.document.expiry.v1.${setup.supportHistoryKey}.${doc.key}';
int? _daysLeft(DateTime? date, DateTime now) => date == null ? null : DateTime.utc(date.year, date.month, date.day).difference(walletDay(now)).inDays;
String _status(PartnerSnapshot state, _DocumentSpec doc) => doc.key == 'insurance'
    ? (state.insuranceSubmitted ? 'Demo review pending' : 'No policy verified')
    : (state.riderSetup.demoKyc.contains(doc.key) ? 'Demo check recorded' : 'Not verified');

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key, required this.controller});
  final PartnerController controller;
  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  final _expiry = <String, DateTime?>{};
  bool _loading = true, _failed = false;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final setup = widget.controller.snapshot!.riderSetup;
    try {
      final values = <String, DateTime?>{};
      final prefs = SharedPreferencesAsync();
      for (final doc in _documents.where((d) => d.expiring)) {
        values[doc.key] = DateTime.tryParse(await prefs.getString(_expiryKey(setup, doc)) ?? '');
      }
      if (mounted) setState(() { _expiry..clear()..addAll(values); _loading = false; _failed = false; });
    } catch (_) { if (mounted) setState(() { _failed = true; _loading = false; }); }
  }

  Future<void> _open(_DocumentSpec doc) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => _DocumentDetails(controller: widget.controller, doc: doc, initialExpiry: _expiry[doc.key])));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: widget.controller, builder: (context, _) {
    final state = widget.controller.snapshot!;
    final setup = state.riderSetup;
    final docs = _documents.where((d) => !d.vehicle || setup.vehicle != RiderVehicle.bicycle).toList();
    final due = docs.where((d) { final days = _daysLeft(_expiry[d.key], widget.controller.clock.value); return days != null && days <= 30; }).length;
    return Scaffold(appBar: AppBar(title: const OxroText('Document Centre')), body: SafeArea(top: false, child: PageList(children: [
      Panel(color: Oxro.navy, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Muted('${Oxro.appName} documents', color: Oxro.paleBlue), gap8,
        const Heading('Keep your documents up to date', size: 24, color: Colors.white), gap8,
        Muted('${setup.name.isEmpty ? 'Delivery partner' : setup.name} · ${setup.vehicle.label}', color: Oxro.paleBlue),
        const Divider(color: Oxro.navyLight),
        DetailRow('Applicable document categories', '${docs.length}', color: Colors.white),
        if (!_loading && !_failed) Muted('$due expiry dates need attention (within 30 days or expired)', color: Oxro.paleBlue),
        gap8, const Muted('Demo checklist only. Do not submit real identity or bank documents here.', color: Oxro.paleBlue),
      ])), gap16,
      if (_loading) const LinearProgressIndicator(),
      if (_failed) OutlinedButton(onPressed: _load, child: const OxroText('Retry loading expiry dates')),
      const SectionTitle('Your documents'), gap8,
      for (final doc in docs) ...[
        Panel(onTap: _loading || _failed ? null : () => _open(doc), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: context.colors.surfaceContainerLow, borderRadius: BorderRadius.circular(12)), child: Icon(doc.icon, color: context.colors.primary)), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Heading(doc.title, size: 16), gap4, Muted(doc.description), gap8,
            Tag(_status(state, doc), tone: TagTone.amber),
            if (doc.expiring && !_loading && !_failed) ...[gap8, _ExpiryLabel(expiry: _expiry[doc.key], now: widget.controller.clock.value)],
          ])), const Icon(Icons.chevron_right),
        ])), gap8,
      ], gap12,
      const Muted('Dates entered here are local reminders, not proof of validity. Vehicle document categories are a demo checklist and are not a legal classification.'),
    ])));
  });
}

class _ExpiryLabel extends StatelessWidget {
  const _ExpiryLabel({required this.expiry, required this.now});
  final DateTime? expiry;
  final DateTime now;
  @override
  Widget build(BuildContext context) {
    final days = _daysLeft(expiry, now);
    if (days == null) return const Muted('Expiry date not recorded');
    final status = days < 0 ? 'Expired' : days == 0 ? 'Expires today' : days <= 30 ? 'Due in $days days' : 'Expires ${dateLabel(expiry!, 'd MMM yyyy')}';
    return OxroText(status, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: days <= 30 ? context.colors.error : context.colors.onSurface));
  }
}

class _DocumentDetails extends StatefulWidget {
  const _DocumentDetails({required this.controller, required this.doc, required this.initialExpiry});
  final PartnerController controller;
  final _DocumentSpec doc;
  final DateTime? initialExpiry;
  @override
  State<_DocumentDetails> createState() => _DocumentDetailsState();
}
class _DocumentDetailsState extends State<_DocumentDetails> {
  DateTime? _date;
  bool _saving = false;
  @override
  void initState() { super.initState(); _date = widget.initialExpiry; }
  Future<void> _pick() async {
    final now = walletDay(widget.controller.clock.value);
    final first = DateTime(2000), last = DateTime(now.year + 30, 12, 31);
    final value = _date ?? now;
    final result = await showDatePicker(context: context, initialDate: value.isBefore(first) || value.isAfter(last) ? now : value, firstDate: first, lastDate: last);
    if (mounted && result != null) setState(() => _date = result);
  }
  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final prefs = SharedPreferencesAsync();
      final key = _expiryKey(widget.controller.snapshot!.riderSetup, widget.doc);
      if (_date == null) { await prefs.remove(key); } else { await prefs.setString(key, dayKey(_date!)); }
      if (mounted) { notice(context, 'Local expiry reminder saved.'); Navigator.pop(context); }
    } catch (_) { if (mounted) notice(context, 'Could not save the date. Try again.'); }
    finally { if (mounted) setState(() => _saving = false); }
  }
  Future<void> _sampleRenewal() async {
    final yes = await confirm(context, 'Record demo renewal?', 'This saves the existing sample insurance review flag only. No file is uploaded or sent to support.', 'Record sample');
    if (!mounted || !yes) return;
    await runAction(context, widget.controller, widget.controller.repository.submitInsuranceDemo, success: 'Sample renewal recorded locally.');
  }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: widget.controller, builder: (context, _) {
    final state = widget.controller.snapshot!;
    final doc = widget.doc;
    return Scaffold(appBar: AppBar(title: OxroText(doc.title)), body: SafeArea(top: false, child: PageList(children: [
      Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(doc.icon, size: 36, color: context.colors.primary), gap12, Heading(doc.title, size: 24), gap4, Muted(doc.description), gap12, Tag(_status(state, doc), tone: TagTone.amber), gap8, const Muted('No real document number or image is stored in this demo centre. Verification requires the secure OXRO backend.') ])), gap16,
      if (doc.expiring) ...[
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const SectionTitle('Expiry reminder'), gap8, _ExpiryLabel(expiry: _date, now: widget.controller.clock.value), gap8,
          OutlinedButton.icon(onPressed: _saving ? null : _pick, icon: const Icon(Icons.calendar_today_outlined), label: OxroText(_date == null ? 'Set expiry date' : dateLabel(_date!, 'd MMM yyyy'))),
          TextButton(onPressed: _saving || _date == null ? null : () => setState(() => _date = null), child: const OxroText('Remove date')), gap8,
          FilledButton(onPressed: _saving ? null : _save, child: OxroText(_saving ? 'Saving...' : 'Save reminder')),
        ])), gap16,
      ],
      if (doc.key == 'insurance' && !state.insuranceSubmitted) ...[
        OutlinedButton(onPressed: widget.controller.busy ? null : _sampleRenewal, child: const OxroText('Record sample insurance renewal')), gap8,
      ],
      const Muted('Real uploads, expiry verification, approval decisions and notifications are not connected. Existing onboarding and duty rules are unchanged.'),
    ])));
  });
}
