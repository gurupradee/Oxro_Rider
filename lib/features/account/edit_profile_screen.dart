import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/demo_catalog.dart';
import '../../data/delivery_zones.dart';
import '../../data/demo_photos.dart';
import '../../data/models.dart';
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/rider_avatar.dart';
import '../../ui/theme.dart';
import 'help_support_screen.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.controller});
  final PartnerController controller;
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final _setup = widget.controller.snapshot!.riderSetup;
  late final _name = TextEditingController(text: _setup.name.isEmpty ? demoRider : _setup.name);
  late final _email = TextEditingController(text: _setup.email);
  late final _phone = TextEditingController(text: _setup.phone);
  late String _photo = _setup.avatarPhoto;
  bool _picking = false, _saving = false;
  String? _error;
  @override
  void dispose() { _name.dispose(); _email.dispose(); _phone.dispose(); super.dispose(); }

  Future<void> _pick(ImageSource source) async {
    setState(() { _picking = true; _error = null; });
    try {
      final result = await DemoPhotos().captureProfile(source);
      if (mounted && result != null) setState(() => _photo = result);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not select a photo. Check your permissions.');
    } finally { if (mounted) setState(() => _picking = false); }
  }

  Future<void> _save() async {
    if (_saving || _picking || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() { _saving = true; _error = null; });
    final ok = await widget.controller.run(() => widget.controller.repository.updateProfile(_name.text.trim(), _photo, email: _email.text.trim(), phone: _phone.text.isEmpty && _setup.phone.isEmpty ? null : _phone.text.trim()));
    if (!mounted) return;
    if (ok) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: OxroText('Profile updated successfully.')));
      Navigator.pop(context);
    } else {
      setState(() { _saving = false; _error = widget.controller.error ?? 'Please try again.'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final disabled = _saving || _picking;
    return PopScope(
      canPop: !disabled,
      child: Scaffold(
        appBar: AppBar(title: const OxroText('Edit Profile')),
        bottomNavigationBar: SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(onPressed: disabled ? null : _save,
            icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.check_rounded),
            label: OxroText(_saving ? 'Saving...' : 'Save changes')),
        )),
        body: SafeArea(top: false, child: Form(key: _form, child: PageList(children: [
          NavyPanel(child: Column(children: [
            const Muted('YOUR PARTNER PROFILE', color: Oxro.paleBlue), gap16,
            Stack(clipBehavior: Clip.none, children: [
              Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Colors.white, Oxro.orange])), child: RiderAvatar(_photo, size: 102)),
              Positioned(right: -2, bottom: 0, child: Material(color: Oxro.orange, shape: const CircleBorder(), child: IconButton(tooltip: 'Choose profile photo', onPressed: disabled ? null : () => _pick(ImageSource.gallery), icon: const Icon(Icons.camera_alt_outlined, color: Oxro.navy, size: 20)))),
            ]), gap12,
            Heading(_setup.name.isEmpty ? demoRider : _setup.name, size: 21, color: Colors.white, align: TextAlign.center), gap4,
            const Muted('Partner ID · $demoRiderId', color: Oxro.paleBlue), gap12,
            Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Oxro.paleBlue)), onPressed: disabled ? null : () => _pick(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined, size: 18), label: const OxroText('Gallery')),
              OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Oxro.paleBlue)), onPressed: disabled ? null : () => _pick(ImageSource.camera), icon: const Icon(Icons.camera_alt_outlined, size: 18), label: const OxroText('Camera')),
            ]),
            TextButton(onPressed: disabled ? null : () => setState(() => _photo = RiderSetup.demoSelfie), style: TextButton.styleFrom(foregroundColor: Oxro.paleBlue), child: const OxroText('Reset photo')),
            if (_picking) const LinearProgressIndicator(),
          ])), gap24,
          const SectionTitle('Personal information'), gap8,
          Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(controller: _name, enabled: !disabled, maxLength: 80, textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(label: OxroText('Full name'), prefixIcon: Icon(Icons.person_outline)),
              validator: (v) => v == null || v.trim().isEmpty ? 'Enter your full name.' : null), gap12,
            TextFormField(
              controller: _phone, enabled: !disabled,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
              decoration: const InputDecoration(label: OxroText('Mobile number'), prefixText: '+91 ', prefixIcon: Icon(Icons.phone_outlined), hint: OxroText('Enter 10-digit number')),
              validator: (v) {
                final value = (v ?? '').trim();
                if (value.isEmpty && _setup.phone.isEmpty) return null;
                return RiderSetup.validPhone(value) ? null : 'Enter a valid 10-digit mobile number.';
              },
            ), gap12,
            TextFormField(controller: _email, enabled: !disabled, maxLength: 120, keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(label: OxroText('Email address (optional)'), prefixIcon: Icon(Icons.mail_outline)),
              validator: (v) => (v ?? '').trim().isEmpty || RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v!.trim()) ? null : 'Enter a valid email address.'),
          ])), gap24,
          const SectionTitle('Partner details'), gap8,
          Panel(child: Column(children: [
            const DetailRow('Partner ID', demoRiderId),
            DetailRow('Delivery zones', deliveryZoneSummary(_setup.deliveryZones)),
            DetailRow('Vehicle', _setup.vehicle.label),
            DetailRow('App language', _setup.language.label),
            const Divider(), const Muted('Edit delivery zones from Profile → Delivery Zones. For vehicle or verification changes, contact Help & Support.'), gap8,
            OutlinedButton.icon(onPressed: disabled ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => HelpSupportScreen(controller: widget.controller))), icon: const Icon(Icons.headset_mic_outlined), label: const OxroText('Help & Support')),
          ])),
          if (_error != null) ...[gap12, Muted(_error!, color: context.colors.error)],
        ]))),
      ),
    );
  }
}
