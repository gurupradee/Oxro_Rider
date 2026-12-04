import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/alert_preferences.dart';
import '../../data/models.dart';
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';
import '../../utils/demo_alert_sound.dart';
import 'help_support_screen.dart';

class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({super.key, required this.controller});
  final PartnerController controller;

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  final _preferences = AlertPreferences();
  OrderAlertMode? _mode;
  bool _saving = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loadFailed = false; _mode = null; });
    try {
      final mode = await _preferences.load();
      if (mounted) setState(() => _mode = mode);
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _saveMode(OrderAlertMode mode) async {
    if (_saving || mode == _mode) return;
    setState(() => _saving = true);
    try {
      await _preferences.save(mode);
      if (mounted) setState(() => _mode = mode);
    } catch (_) {
      if (mounted) notice(context, 'Could not save alert settings. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final state = controller.snapshot;
      return Scaffold(
        appBar: AppBar(title: const OxroText('App Settings')),
        body: SafeArea(top: false, child: state == null
          ? const Center(child: CircularProgressIndicator())
          : PageList(children: [
            const SectionTitle('Appearance'), gap8,
            Panel(padding: EdgeInsets.zero, child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              secondary: Icon(Icons.dark_mode_outlined, color: context.colors.primary),
              title: const Heading('Night mode', size: 16),
              value: state.nightMode,
              onChanged: controller.busy ? null : (enabled) {
                runAction(context, controller, () => controller.repository.updatePreferences(nightMode: enabled));
              },
            )), gap24,
            const SectionTitle('Language'), gap8,
            Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Heading('Preferred language', size: 16), gap12,
              DropdownButtonFormField<RiderLanguage>(
                key: ValueKey(state.riderSetup.language),
                initialValue: state.riderSetup.language,
                isExpanded: true,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.language_outlined)),
                items: [for (final language in RiderLanguage.values) DropdownMenuItem(value: language, child: Text('${language.nativeName} · ${language.label}', overflow: TextOverflow.ellipsis))],
                onChanged: controller.busy ? null : (language) {
                  if (language != null && language != state.riderSetup.language) {
                    runAction(context, controller, () => controller.repository.updateRiderLanguage(language));
                  }
                },
              ), gap8,
              const Muted('Your language is saved on this device.'),
            ])), gap24,
            const SectionTitle('Order alerts'), gap8,
            Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Heading('Sound & vibration', size: 17), gap8,
              const Muted('Choose how new local order offers alert you. Visual order popups stay enabled in every mode.'), gap12,
              if (_loadFailed) OutlinedButton(onPressed: _load, child: const OxroText('Retry loading preferences'))
              else if (_mode == null) const Center(child: CircularProgressIndicator())
              else ...[
                for (final mode in OrderAlertMode.values)
                  ListTile(contentPadding: EdgeInsets.zero, enabled: !_saving,
                    leading: Icon(switch (mode) {
                      OrderAlertMode.soundAndVibration => Icons.notifications_active_outlined,
                      OrderAlertMode.soundOnly => Icons.volume_up_outlined,
                      OrderAlertMode.vibrationOnly => Icons.vibration,
                      OrderAlertMode.silent => Icons.notifications_off_outlined,
                    }),
                    title: OxroText(mode.label),
                    trailing: Icon(_mode == mode ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: _mode == mode ? context.colors.primary : context.colors.onSurfaceVariant),
                    onTap: _saving ? null : () => _saveMode(mode),
                  ), gap8,
                OutlinedButton.icon(onPressed: _saving || _mode == OrderAlertMode.silent ? null : playDemoOrderAlertSound, icon: const Icon(Icons.play_arrow_rounded), label: const OxroText('Preview order alert')),
              ], gap8,
              const Muted('Sound-only uses the system alert on native devices. Vibration depends on hardware and is unavailable in this web demo. Background push notifications are not connected.'),
            ])), gap24,
            const SectionTitle('Support'), gap8,
            Panel(padding: EdgeInsets.zero, child: IconTile(Icons.headset_mic_outlined, 'Help with app settings', 'Open existing Help & Support', onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => HelpSupportScreen(controller: controller))))), gap16,
            const Muted('Alert settings are saved on this device.', align: TextAlign.center),
          ])),
      );
    },
  );
}
