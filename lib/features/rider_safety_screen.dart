import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/account_support_store.dart';
import '../data/partner_controller.dart';
import '../ui/components.dart';
import '../ui/theme.dart';

/// The emergency dialer is real where supported. OXRO reporting remains local.
class RiderSafetyScreen extends StatefulWidget {
  const RiderSafetyScreen({super.key, required this.controller});
  final PartnerController controller;
  @override
  State<RiderSafetyScreen> createState() => _RiderSafetyScreenState();
}

class _RiderSafetyScreenState extends State<RiderSafetyScreen> {
  static const _issues = ['Accident or injury', 'Unsafe location or harassment', 'Vehicle breakdown', 'Other safety concern'];
  String _issue = _issues.first;
  final _location = TextEditingController();
  final _note = TextEditingController();
  bool _saving = false;
  String? _savedId;

  @override
  void dispose() { _location.dispose(); _note.dispose(); super.dispose(); }

  Future<void> _dial(String raw) async {
    final phone = raw.trim().replaceAll(RegExp(r'[^+0-9]'), '');
    if (phone.isEmpty) return;
    try {
      if (await launchUrl(Uri(scheme: 'tel', path: phone), mode: LaunchMode.platformDefault)) return;
    } catch (_) { /* Display a manual fallback. */ }
    if (mounted) notice(context, 'Dialer unavailable. Dial $phone from your phone directly.');
  }

  Future<void> _openMaps() async {
    try {
      if (await launchUrl(Uri.parse('https://www.google.com/maps'), mode: LaunchMode.externalApplication)) return;
      if (await launchUrl(Uri.parse('https://www.google.com/maps'))) return;
    } catch (_) { /* Manual landmark entry remains available. */ }
    if (mounted) notice(context, 'Maps unavailable. Enter your nearest landmark manually.');
  }

  String _message() {
    final state = widget.controller.snapshot!;
    return 'OXRO rider safety alert: $_issue\n'
      'Rider: ${state.riderSetup.name}\n'
      'Location supplied by rider: ${_location.text.trim().isEmpty ? 'Not provided' : _location.text.trim()}\n'
      '${_note.text.trim().isEmpty ? '' : 'Details: ${_note.text.trim()}\n'}'
      'Please contact me if you can safely assist.';
  }

  Future<void> _share(BuildContext shareContext) async {
    final box = shareContext.findRenderObject() as RenderBox?;
    try {
      await Share.share(_message(), sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size);
    } catch (_) {
      if (mounted) notice(context, 'Sharing unavailable. Use Copy alert instead.');
    }
  }

  Future<void> _save() async {
    if (_saving || _savedId != null) return;
    final state = widget.controller.snapshot!;
    if (!state.signedIn) { notice(context, 'Sign in before saving a report.'); return; }
    setState(() => _saving = true);
    try {
      final ticket = await AccountSupportStore(state.riderSetup.supportHistoryKey).save(
        category: 'Safety & emergency', subject: _issue,
        message: _message(), orderId: state.active?.order.id ?? '',
      );
      if (mounted) setState(() => _savedId = ticket.id);
    } catch (_) {
      if (mounted) notice(context, 'Could not save the local report. Contact emergency services directly if needed.');
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final state = widget.controller.snapshot!;
      return Scaffold(appBar: AppBar(title: const OxroText('Emergency SOS')),
        body: SafeArea(top: false, child: PageList(children: [
          Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Icon(Icons.health_and_safety_outlined, color: context.colors.error, size: 48), gap12,
            const Heading('Your safety comes first', size: 24), gap8,
            const OxroText('If you are in immediate danger or need urgent medical help, stop in a safe place if possible and call emergency services.'), gap16,
            FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: const Color(0xffb42328), foregroundColor: Colors.white),
              onPressed: () => _dial('112'), icon: const Icon(Icons.phone_in_talk), label: const OxroText('Call 112 · Emergency services')),
            gap4, const Muted('India: police, fire and medical emergencies. Opens your phone dialer. If unavailable, dial 112 manually.'),
          ])), gap12,
          Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Heading('Trusted contact', size: 18), gap8,
            if (state.emergencyContactConfigured) ...[
              OxroText(state.emergencyContact), SelectableText(state.emergencyPhone), gap12,
              OutlinedButton.icon(onPressed: () => _dial(state.emergencyPhone), icon: const Icon(Icons.call_outlined), label: const OxroText('Call emergency contact')),
            ] else const Muted('No trusted contact saved. Set one in Profile → Emergency Contact.'),
          ])), gap16,
          const SectionTitle('Share your situation'), gap8,
          Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            DropdownButtonFormField<String>(initialValue: _issue, isExpanded: true,
              decoration: const InputDecoration(label: OxroText('What happened?')),
              items: [for (final issue in _issues) DropdownMenuItem(value: issue, child: OxroText(issue))],
              onChanged: _saving || _savedId != null ? null : (v) { if (v != null) setState(() => _issue = v); }), gap12,
            TextField(controller: _location, enabled: !_saving && _savedId == null, maxLength: 300,
              decoration: const InputDecoration(label: OxroText('Current landmark or Maps link'), hint: OxroText('Enter where you are (optional)'))), gap4,
            const Muted('Location is entered manually. This demo does not track or automatically transmit GPS.'), gap8,
            OutlinedButton.icon(onPressed: _openMaps, icon: const Icon(Icons.map_outlined), label: const OxroText('Open Maps to find my location')), gap8,
            TextField(controller: _note, enabled: !_saving && _savedId == null, maxLength: 500, minLines: 2, maxLines: 4,
              decoration: const InputDecoration(label: OxroText('Additional details (optional)'))), gap8,
            Builder(builder: (shareContext) => FilledButton.icon(onPressed: () => _share(shareContext), icon: const Icon(Icons.share_outlined), label: const OxroText('Share alert with someone I trust'))),
            OutlinedButton.icon(onPressed: () async { await Clipboard.setData(ClipboardData(text: _message())); if (context.mounted) notice(context, 'Alert copied. Send it to someone you trust.'); }, icon: const Icon(Icons.copy_outlined), label: const OxroText('Copy alert')),
          ])), gap16,
          Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Heading('OXRO incident report', size: 18), gap8,
            const Muted('For non-urgent follow-up only. No live OXRO agent or emergency dispatch is connected. Saving a report does not contact anyone.'), gap12,
            if (_savedId != null) ...[
              const Tag('Saved locally', tone: TagTone.green), gap8, SelectableText(_savedId!), gap8,
              OutlinedButton(onPressed: () => setState(() { _savedId = null; _note.clear(); _location.clear(); }), child: const OxroText('New report')),
            ] else OutlinedButton.icon(onPressed: _saving ? null : _save, icon: const Icon(Icons.description_outlined), label: OxroText(_saving ? 'Saving…' : 'Save incident report')),
          ])),
        ])),
      );
    },
  );
}
