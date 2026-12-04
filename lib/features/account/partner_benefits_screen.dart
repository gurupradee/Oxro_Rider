import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';
import '../rider_safety_screen.dart';
import 'documents_screen.dart';
import 'help_support_screen.dart';

class _Benefit {
  const _Benefit(this.title, this.subtitle, this.icon, this.color, this.description, this.questions);
  final String title, subtitle, description;
  final IconData icon;
  final Color color;
  final List<String> questions;
}

const _benefits = [
  _Benefit('Accident & health cover', 'Insurance and claims information', Icons.health_and_safety_outlined, Color(0xff1b8069), 'Explore possible delivery-partner insurance support. No OXRO policy or coverage limit has been configured here.', ['Insurer and policy details', 'Eligibility and coverage limits', 'Claim documents and claim process']),
  _Benefit('Fuel & charging', 'Petrol and EV support', Icons.local_gas_station_outlined, Color(0xffb36c22), 'Find out whether fuel or EV charging programmes are available in your selected delivery zone. No discounts are active in this demo.', ['Participating locations', 'Discount eligibility', 'Payment and redemption terms']),
  _Benefit('Vehicle maintenance', 'Service, tyres and repairs', Icons.build_outlined, Color(0xff4269a8), 'Ask about future vehicle servicing and maintenance partnerships. No workshop partnership has been confirmed.', ['Service providers', 'Supported vehicles', 'Pricing and appointment process']),
  _Benefit('Rider kit & safety gear', 'Helmet, delivery bag and rainwear', Icons.delivery_dining, Color(0xff925ca9), 'Ask support about replacement delivery equipment and available safety gear. Availability and charges must be confirmed first.', ['Replacement kit availability', 'Size and equipment requirements', 'Collection and applicable charges']),
];

class PartnerBenefitsScreen extends StatelessWidget {
  const PartnerBenefitsScreen({super.key, required this.controller});
  final PartnerController controller;

  @override
  Widget build(BuildContext context) {
    void open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    return Scaffold(appBar: AppBar(title: const OxroText('Partner Benefits')), body: SafeArea(top: false, child: PageList(children: [
      const NavyPanel(child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Muted('OXRO / PARTNER CARE', color: Oxro.paleBlue), gap8,
          Heading('Beyond the delivery.', color: Colors.white, size: 26), gap8,
          Muted('Explore support for you, your ride and your everyday work.', color: Oxro.paleBlue, size: 13), gap12,
          Tag('Information only', tone: TagTone.neutral),
        ])), SizedBox(width: 12), Icon(Icons.card_giftcard_rounded, color: Oxro.orange, size: 52),
      ])), gap16,
      const Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Heading('Availability', size: 17), gap8,
        Muted('No OXRO benefit plans or partner offers have been activated in this demo. Confirm availability and terms with support before making a purchase or relying on coverage.', size: 13),
      ])), gap24,
      const SectionTitle('Explore benefits'), gap8,
      for (final benefit in _benefits) ...[
        Panel(onTap: () => open(_BenefitDetails(controller: controller, benefit: benefit)), child: Row(children: [
          Container(width: 52, height: 52, decoration: BoxDecoration(color: benefit.color.withValues(alpha: .12), borderRadius: BorderRadius.circular(15)), child: Icon(benefit.icon, color: context.dark ? context.colors.primary : benefit.color, size: 27)),
          const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Heading(benefit.title, size: 16), gap4, Muted(benefit.subtitle), gap8, const Muted('View information', size: 11)])), const Icon(Icons.chevron_right_rounded),
        ])), gap8,
      ], gap16,
      const SectionTitle('Useful links'), gap8,
      Panel(padding: EdgeInsets.zero, child: Column(children: [
        IconTile(Icons.folder_outlined, 'Document Centre', 'Manage your existing vehicle and insurance records', onTap: () => open(DocumentsScreen(controller: controller))),
        const Divider(height: 1, indent: 64),
        IconTile(Icons.health_and_safety_outlined, 'Emergency assistance', 'Open existing SOS and safety contacts', onTap: () => open(RiderSafetyScreen(controller: controller))),
        const Divider(height: 1, indent: 64),
        IconTile(Icons.headset_mic_outlined, 'Help & Support', 'Questions about partner benefits', onTap: () => open(HelpSupportScreen(controller: controller))),
      ])),
    ])));
  }
}

class _BenefitDetails extends StatelessWidget {
  const _BenefitDetails({required this.controller, required this.benefit});
  final PartnerController controller;
  final _Benefit benefit;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: OxroText(benefit.title)), body: SafeArea(top: false, child: PageList(children: [
    NavyPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(benefit.icon, size: 40, color: Oxro.orange), gap12, Heading(benefit.title, size: 24, color: Colors.white), gap8,
      const Muted('Availability not confirmed', color: Oxro.paleBlue),
    ])), gap16,
    Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Heading('About this benefit', size: 18), gap12, OxroText(benefit.description, style: const TextStyle(height: 1.5))])), gap12,
    Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Heading('What to ask support', size: 18), gap12, for (final question in benefit.questions) Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.check_circle_outline, color: context.colors.primary, size: 18), const SizedBox(width: 8), Expanded(child: OxroText(question))]))])), gap16,
    FilledButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SupportRequestScreen(controller: controller, initialSubject: benefit.title))), icon: const Icon(Icons.mail_outline), label: const OxroText('Write a benefits enquiry')), gap8,
    const Muted('Enquiries are saved locally until live OXRO support is connected.', align: TextAlign.center),
  ])));
}
