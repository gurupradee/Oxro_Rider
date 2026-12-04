import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';
import 'package:flutter/services.dart';

import '../data/demo_catalog.dart';
import '../data/delivery_zones.dart';
import 'delivery_zones_screen.dart';
import '../data/models.dart';
import '../data/partner_controller.dart';
import '../ui/components.dart';
import '../ui/rider_avatar.dart';
import '../ui/theme.dart';
import 'account/bank_details_screen.dart';
import 'account/app_settings_screen.dart';
import 'account/digital_partner_id_screen.dart';
import 'account/documents_screen.dart';
import 'account/incentives_screen.dart';
import 'account/referral_screen.dart';
import 'account/edit_profile_screen.dart';
import 'account/help_support_screen.dart';
import 'account/partner_policy_screen.dart';
import 'rider_safety_screen.dart';
import 'rider_progress_screen.dart';
import '../data/rider_progress.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.controller, this.header});
  final PartnerController controller;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final state = controller.snapshot!;
    final setup = state.riderSetup;
    final progress = RiderProgress(state, controller.clock.value);
    void open(Widget screen) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
    return PageList(
      header: header,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [Oxro.navy, Oxro.orange]),
                    ),
                    child: RiderAvatar(setup.avatarPhoto, size: 72),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Heading(setup.name.isEmpty ? demoRider : setup.name, size: 23),
                        gap4,
                        Muted('Partner ID · $demoRiderId'),
                        gap4,
                        Muted(setup.phone.isEmpty ? demoPhone : setup.formattedPhone),
                        gap8,
                        const Tag('Demo rider', icon: Icons.verified_outlined, tone: TagTone.green),
                      ],
                    ),
                  ),
                ],
              ),
              gap16,
              Material(
                color: context.dark ? Oxro.navyLight : const Color(0xffeef3fc),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: context.colors.outlineVariant)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: controller.busy ? null : () => open(EditProfileScreen(controller: controller)),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Row(children: [
                      Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: context.colors.surfaceContainerLowest, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.edit_outlined, color: context.colors.primary, size: 20)),
                      const SizedBox(width: 12),
                      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Heading('Edit profile', size: 15), gap4, Muted('Manage your photo and personal details')])),
                      Icon(Icons.chevron_right_rounded, color: context.colors.primary),
                    ]),
                  ),
                ),
              ),
              const Divider(height: 28),
              Row(children: [
                Expanded(child: _ProfileStat('Completion', progress.completionRate == null ? '—' : '${(progress.completionRate! * 100).toStringAsFixed(0)}%')),
                Expanded(child: _ProfileStat('Deliveries', '${progress.completed}')),
              ]),
            ],
          ),
        ),
        gap24,
        const SectionTitle('Your progress'), gap8,
        Panel(padding: EdgeInsets.zero, child: Column(children: [
          IconTile(Icons.insights_outlined, 'Rider Performance', 'Delivery activity and completion rate', onTap: () => open(RiderPerformanceScreen(controller: controller))),
        ])), gap24,
        const SectionTitle('Work & Vehicle'),
        gap8,
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: switch (setup.vehicle) {
                  RiderVehicle.bike => const AssetPhoto(
                    'motorcycle',
                    size: 44,
                    fallback: Icons.two_wheeler,
                  ),
                  RiderVehicle.electric => const Icon(Icons.electric_moped),
                  RiderVehicle.bicycle => const Icon(Icons.pedal_bike),
                },
                title: const OxroText(
                  'Vehicle',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Muted(setup.vehicle.label),
              ),
              IconTile(
                Icons.location_on_outlined,
                'Delivery Zones',
                deliveryZoneSummary(setup.deliveryZones),
                onTap: () => open(DeliveryZonesScreen(controller: controller)),
              ),
              IconTile(
                Icons.account_balance_outlined,
                'Payout Account',
                state.account.label,
                onTap: () => open(BankDetailsScreen(controller: controller)),
              ),
            ],
          ),
        ),
        gap24,
        const SectionTitle('Account & Rewards'),
        gap8,
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              IconTile(
                Icons.badge_outlined,
                'Digital Partner ID',
                'View and share your demo identity card',
                onTap: () => open(DigitalPartnerIdScreen(controller: controller)),
              ),
              const Divider(height: 1, indent: 64),
              IconTile(
                Icons.badge_outlined,
                'Document Centre',
                '${setup.demoKyc.length} demo checks completed',
                onTap: () => open(DocumentsScreen(controller: controller)),
              ),
              IconTile(
                Icons.account_balance_outlined,
                'Bank Details',
                '${state.account.label} · Change or verify',
                onTap: () => open(BankDetailsScreen(controller: controller)),
              ),
              IconTile(
                Icons.emoji_events_outlined,
                'Incentives & Claims',
                'Weekly delivery targets',
                onTap: () => open(IncentivesScreen(controller: controller)),
              ),
              IconTile(
                Icons.group_add_outlined,
                'Refer a Friend',
                'Earn referral milestone rewards',
                onTap: () => open(const ReferralScreen()),
              ),
            ],
          ),
        ),
        gap24,
        const SectionTitle('Preferences'),
        gap8,
        Panel(
          padding: EdgeInsets.zero,
          child: IconTile(
            Icons.tune_rounded,
            'App Settings',
            'Theme, language and order alerts',
            onTap: () => open(AppSettingsScreen(controller: controller)),
          ),
        ),
        gap24,
        const SectionTitle('Support & More'),
        gap8,
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              IconTile(
                Icons.contact_phone_outlined,
                'Emergency Contact',
                state.emergencyContactConfigured ? '${state.emergencyContact} · ${state.emergencyPhone}' : 'Add a trusted contact',
                onTap: () => _editContact(context),
              ),
              IconTile(Icons.health_and_safety_outlined, 'Emergency SOS',
                'Call emergency services or share your situation',
                onTap: () => open(RiderSafetyScreen(controller: controller))),
              IconTile(
                Icons.headset_mic_outlined,
                'Help & Support',
                'Delivery help, account requests and more',
                onTap: () => open(HelpSupportScreen(controller: controller)),
              ),
            ],
          ),
        ),
        gap24,
        const SectionTitle('Policies & Guidelines'),
        gap8,
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              IconTile(
                Icons.description_outlined,
                'Terms & Conditions',
                'Partner terms, payments and responsibilities',
                onTap: () => open(PartnerTermsScreen(controller: controller)),
              ),
              const Divider(height: 1, indent: 64),
              IconTile(
                Icons.rule,
                'Do’s & Don’ts',
                'Delivery, payment and safety guidelines',
                onTap: () => open(PartnerConductScreen(controller: controller)),
              ),
            ],
          ),
        ),
        gap16,
        OutlinedButton.icon(
          onPressed: controller.busy ? null : () => _signOut(context),
          icon: const Icon(Icons.logout),
          label: const OxroText('Sign Out'),
        ),
      ],
    );
  }

  Future<void> _editContact(BuildContext context) async {
    final state = controller.snapshot!;
    final updated = await oxroSheet<(String, String)>(
      context,
      _ContactForm(state.emergencyContactConfigured ? state.emergencyContact : '', state.emergencyContactConfigured ? state.emergencyPhone : ''),
    );
    if (updated != null && context.mounted) {
      await runAction(
        context,
        controller,
        () => controller.repository.updateEmergencyContact(
          updated.$1,
          updated.$2,
        ),
        success: 'Emergency contact saved.',
      );
    }
  }

  Future<void> _signOut(BuildContext context) async {
    if (await confirm(
          context,
          'Sign out?',
          'Your demo progress stays on this device.',
          'Sign Out',
        ) &&
        context.mounted) {
      await runAction(
        context,
        controller,
        () => controller.repository.setSignedIn(false),
      );
    }
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Mono(value, color: context.success),
      gap4,
      Muted(label, align: TextAlign.center),
    ],
  );
}

class _ContactForm extends StatefulWidget {
  const _ContactForm(this.name, this.phone);
  final String name;
  final String phone;

  @override
  State<_ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends State<_ContactForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);
  late final _phone = TextEditingController(text: widget.phone);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Heading('Emergency Contact'),
        gap12,
        TextFormField(
          controller: _name,
          decoration: const InputDecoration(label: OxroText('Contact name')),
          validator: (value) =>
              value?.trim().isNotEmpty == true ? null : 'Enter a name.',
        ),
        gap12,
        TextFormField(
          controller: _phone,
          decoration: const InputDecoration(label: OxroText('Phone number')),
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[+0-9 ()-]')),
          ],
          validator: (value) {
            final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
            return digits.length >= 10 && digits.length <= 15
                ? null
                : 'Enter a phone number.';
          },
        ),
        gap16,
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate())
              Navigator.pop(context, (_name.text.trim(), _phone.text.trim()));
          },
          child: const OxroText('Save Contact'),
        ),
      ],
    ),
  );
}

