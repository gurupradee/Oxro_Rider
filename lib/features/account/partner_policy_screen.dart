import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/models.dart' show CityTier, DeliveryFarePolicy, rupees;
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';
import 'help_support_screen.dart';
import 'partner_terms_content.dart';

class _ConductSection {
  const _ConductSection(this.title, this.icon, this.dos, this.donts);
  final String title;
  final IconData icon;
  final List<String> dos, donts;
}

const _conduct = <_ConductSection>[
  _ConductSection('Before going online', Icons.calendar_month_outlined, [
    'Check your booked shift, fuel or battery, phone charge and internet connection.',
    'Carry required documents, a clean delivery bag and appropriate safety gear.',
  ], [
    'Do not share your account or allow someone else to deliver using your identity.',
    'Do not book overlapping slots or go online when you cannot work safely.',
  ]),
  _ConductSection('Restaurant pickup', Icons.restaurant_outlined, [
    'Confirm the order reference and number of packages with restaurant staff.',
    'Keep sealed food upright and use a clean insulated bag where appropriate.',
  ], [
    'Do not open, taste, tamper with or replace customer food.',
    'Do not confirm pickup before receiving the correct order.',
  ]),
  _ConductSection('On the road', Icons.two_wheeler, [
    'Follow traffic rules and wear suitable safety equipment.',
    'Park safely before checking directions, calling or updating the app.',
  ], [
    'Do not speed, use the phone while riding or drive under the influence.',
    'Do not risk your safety to meet a delivery or incentive target.',
  ]),
  _ConductSection('Customer handover', Icons.handshake_outlined, [
    'Speak politely, follow delivery instructions and verify the required OTP at handover.',
    'If the customer is unreachable or the address is unsafe, contact support.',
  ], [
    'Do not request tips, personal payments or unrelated personal information.',
    'Do not mark an order delivered before actual handover and required verification.',
  ]),
  _ConductSection('Cash & UPI payments', Icons.payments_outlined, [
    'Collect the exact outstanding amount; check both cash entries before confirmation.',
    'Use the authorized QR, confirm actual UPI receipt and reconcile collected cash in the COD ledger.',
  ], [
    'Do not collect again for prepaid orders or confirm a failed UPI payment.',
    'Do not use a personal QR, enter a false cash amount or keep unaccounted order cash.',
  ]),
  _ConductSection('Incentives & attendance', Icons.emoji_events_outlined, [
    'Check the current offer and track genuine completed orders and online time.',
    'Report missing earnings or incorrect attendance through Help & Support.',
  ], [
    'Do not use fake GPS, fake orders or another account to earn rewards.',
    'Do not manipulate shift, delivery or payment records.',
  ]),
  _ConductSection('Privacy & emergencies', Icons.shield_outlined, [
    'Keep customer and account information private. Report suspicious activity.',
    'Move to safety and contact emergency services when there is immediate danger.',
  ], [
    'Do not post customer details, share login OTPs or contact customers for personal reasons.',
    'Do not rely on a saved support draft for emergency assistance.',
  ]),
];

class PartnerTermsScreen extends StatelessWidget {
  const PartnerTermsScreen({super.key, required this.controller});

  final PartnerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Terms & Conditions')),
      body: SafeArea(
        top: false,
        child: SelectionArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: DefaultTextStyle.merge(
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface,
                    fontSize: 15,
                    height: 1.55,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${Oxro.appName} · Demo draft v0.2',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      gap8,
                      const Text(
                        'These rules are for the demo. The final agreement, '
                        'privacy notice and complaints process still need approval.',
                      ),
                      const SizedBox(height: 24),
                      Divider(height: 1, color: colors.outlineVariant),
                      for (final topic in partnerTermsTopics) ...[
                        const SizedBox(height: 26),
                        Semantics(
                          header: true,
                          child: Text(
                            topic.title,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        for (final (index, rule) in topic.rules.indexed) ...[
                          gap12,
                          Text(
                            rule.heading,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          gap4,
                          Text(rule.body),
                          if (topic.showFareTable && index == 0) ...[
                            gap12,
                            const _TermsFareTable(),
                          ],
                        ],
                      ],
                      const SizedBox(height: 28),
                      Divider(height: 1, color: colors.outlineVariant),
                      gap16,
                      const Text(
                        'Questions about the terms?',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      gap4,
                      const Text(
                        'Get help with an order, payment or account issue. Keep '
                        'the order ID or settlement reference handy if it applies.',
                      ),
                      gap8,
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  HelpSupportScreen(controller: controller),
                            ),
                          ),
                          child: const Text('Help & Support'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TermsFareTable extends StatelessWidget {
  const _TermsFareTable();

  static const _bands = [
    (0, 2),
    (2, 3),
    (3, 4),
    (4, 5),
    (5, 6),
    (6, 7),
    (7, 9),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tier1Limit = CityTier.tier1.maxDistanceMeters ~/ 1000;
    final tier2Limit = CityTier.tier2.maxDistanceMeters ~/ 1000;
    final baseFare = DeliveryFarePolicy.distancePay(9000, CityTier.tier1);
    final extraFare =
        DeliveryFarePolicy.distancePay(10000, CityTier.tier1) - baseFare;
    const bold = TextStyle(fontWeight: FontWeight.w700);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Tier 1 distance pay', style: bold),
        gap4,
        Table(
          columnWidths: const {1: IntrinsicColumnWidth()},
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          border: TableBorder(
            horizontalInside: BorderSide(color: colors.outlineVariant),
          ),
          children: [
            const TableRow(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Distance', style: bold),
                ),
                Text('Pay', textAlign: TextAlign.end, style: bold),
              ],
            ),
            for (final (from, to) in _bands)
              TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 8, 12, 8),
                    child: Text(
                      from == 0 ? 'Up to $to km' : 'Over $from km to $to km',
                    ),
                  ),
                  Text(
                    rupees(
                      DeliveryFarePolicy.distancePay(to * 1000, CityTier.tier1),
                    ),
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontFeatures: Oxro.numericFontFeatures,
                    ),
                  ),
                ],
              ),
          ],
        ),
        gap8,
        Text(
          'Over 9 km, start at ${rupees(baseFare)} and add '
          '${rupees(extraFare)} for each extra kilometre or part of one.',
        ),
        gap8,
        Text('Tier 1 distance limit is $tier1Limit km.'),
        Text('Tier 2 distance limit is $tier2Limit km.'),
        gap4,
        const Text(
          'You receive offers within the distance limit for your city tier.',
        ),
      ],
    );
  }
}

class PartnerConductScreen extends StatelessWidget {
  const PartnerConductScreen({super.key, required this.controller});
  final PartnerController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const OxroText('Do’s & Don’ts')),
    body: SafeArea(top: false, child: PageList(children: [
      const _PolicyHero(label: Oxro.appName, title: 'Ride safe. Deliver right.', subtitle: 'A practical guide for every stage of your delivery.', icon: Icons.health_and_safety_outlined),
      gap16,
      Panel(color: context.colors.surfaceContainerLow, child: Row(children: [
        Icon(Icons.info_outline, color: context.colors.primary), const SizedBox(width: 10),
        const Expanded(child: Muted('Your safety comes first. Never take a risk to complete an order or earn a reward.', size: 13)),
      ])),
      gap24,
      const SectionTitle('Your delivery checklist'), gap8,
      for (final section in _conduct) ...[
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [ _IconFrame(icon: section.icon), const SizedBox(width: 12), Expanded(child: Heading(section.title, size: 16)) ]),
          gap16,
          _RuleGroup(title: 'DO', points: section.dos, positive: true),
          gap12,
          _RuleGroup(title: 'DON’T', points: section.donts, positive: false),
        ])), gap12,
      ],
      const Muted('Demo operating guidance · Not a substitute for local safety requirements.', align: TextAlign.center),
      gap12,
      _SupportLink(controller: controller),
    ])),
  );
}

class _PolicyHero extends StatelessWidget {
  const _PolicyHero({required this.label, required this.title, required this.subtitle, required this.icon});
  final String label, title, subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) => NavyPanel(padding: const EdgeInsets.all(20), child: Row(children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Muted(label, color: Oxro.paleBlue, size: 11), gap8,
      Heading(title, color: Colors.white, size: 25), gap8,
      Muted(subtitle, color: Oxro.paleBlue, size: 13), gap12,
      Container(width: 38, height: 4, decoration: BoxDecoration(color: Oxro.orange, borderRadius: BorderRadius.circular(8))),
    ])),
    const SizedBox(width: 12),
    Container(width: 62, height: 62, decoration: BoxDecoration(color: Colors.white.withAlpha(25), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withAlpha(55))), child: Icon(icon, color: Colors.white, size: 32)),
  ]));
}

class _IconFrame extends StatelessWidget {
  const _IconFrame({required this.icon});
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(width: 40, height: 40, decoration: BoxDecoration(color: context.colors.surfaceContainerLow, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: context.colors.primary, size: 21));
}

class _RuleGroup extends StatelessWidget {
  const _RuleGroup({required this.title, required this.points, required this.positive});
  final String title;
  final List<String> points;
  final bool positive;
  @override
  Widget build(BuildContext context) {
    final color = positive ? context.success : context.colors.error;
    return Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: positive ? context.successFill : context.colors.errorContainer.withAlpha(context.dark ? 80 : 100), borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(positive ? Icons.check_circle_outline : Icons.cancel_outlined, color: color, size: 20), const SizedBox(width: 8), OxroText(title, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2))]),
      for (final point in points) ...[gap8, Row(crossAxisAlignment: CrossAxisAlignment.start, children: [OxroText('•', style: TextStyle(color: color, fontWeight: FontWeight.bold)), const SizedBox(width: 8), Expanded(child: OxroText(point, style: const TextStyle(fontSize: 13, height: 1.5)))])],
    ]));
  }
}

class _SupportLink extends StatelessWidget {
  const _SupportLink({required this.controller});
  final PartnerController controller;
  @override
  Widget build(BuildContext context) => FilledButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => HelpSupportScreen(controller: controller))), icon: const Icon(Icons.headset_mic_outlined), label: const OxroText('Help & Support'));
}
