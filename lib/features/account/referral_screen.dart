import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/demo_catalog.dart';
import '../../data/models.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';

const _referralTargets = <(String, String, int, IconData)>[
  ('New rider registers', 'Registration milestone', 50, Icons.person_add_alt_1_outlined),
  ('25 deliveries', 'First delivery milestone', 150, Icons.flag_outlined),
  ('50 deliveries', 'Delivery milestone', 300, Icons.two_wheeler),
  ('100 deliveries', 'Delivery milestone', 500, Icons.emoji_events_outlined),
];

class ReferralScreen extends StatelessWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const OxroText('Refer a Friend')),
    body: SafeArea(top: false, child: PageList(children: [
      NavyPanel(padding: const EdgeInsets.all(20), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Muted('${Oxro.appName} referrals', color: Oxro.paleBlue), gap12,
          Row(children: [
            const Expanded(child: Heading('Invite a friend.\nEarn together.', size: 26, color: Colors.white)),
            const SizedBox(width: 12),
            Container(width: 68, height: 68, decoration: BoxDecoration(
              color: Colors.white12, borderRadius: BorderRadius.circular(18)),
              child: const Icon(Icons.group_add_outlined, size: 37, color: Colors.white)),
          ]), gap8,
          const Muted('Earn milestone rewards as your referred rider registers and completes deliveries.',
            color: Oxro.paleBlue, size: 13),
        ],
      )), gap12,
      Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Row(children: [Expanded(child: Heading('Your referral code', size: 16)), Tag('Demo', tone: TagTone.neutral)]), gap12,
        Container(padding: const EdgeInsets.fromLTRB(14, 4, 4, 4), decoration: BoxDecoration(
          color: context.colors.surfaceContainerLow, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.colors.outlineVariant)),
          child: Row(children: [
            const Expanded(child: Mono(demoReferralCode, size: 19)),
            IconButton(tooltip: 'Copy referral code', icon: const Icon(Icons.copy_outlined),
              onPressed: () async {
                await Clipboard.setData(const ClipboardData(text: demoReferralCode));
                if (context.mounted) notice(context, 'Referral code copied.');
              }),
          ])), gap12,
        Builder(builder: (shareContext) => FilledButton.icon(
          icon: const Icon(Icons.share_outlined), label: const OxroText('Share invite link'),
          onPressed: () async {
            final box = shareContext.findRenderObject() as RenderBox?;
            try {
              await Share.share('Try the ${Oxro.appName} demo · Code $demoReferralCode\n$demoReferralLink',
                sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size);
            } catch (_) {
              if (shareContext.mounted) notice(shareContext, 'Sharing is unavailable. Copy the code to share it.');
            }
          },
        )),
      ])), gap24,
      const SectionTitle('Referral incentives'), gap4,
      const Muted('Rewards for each referred rider’s achievements.'), gap12,
      for (final (index, milestone) in _referralTargets.indexed) ...[
        Panel(child: Row(children: [
          Container(width: 44, height: 44, decoration: BoxDecoration(
            color: context.colors.surfaceContainerLow, borderRadius: BorderRadius.circular(12)),
            child: Icon(milestone.$4, color: context.colors.primary, size: 23)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Muted('MILESTONE ${index + 1}', size: 10), gap4,
            Heading(milestone.$1, size: 15), gap4, Muted(milestone.$2),
          ])), const SizedBox(width: 8),
          Mono(rupees(milestone.$3), size: 20),
        ])), gap8,
      ], gap16,
      const SectionTitle('How it works'), gap8,
      const Panel(padding: EdgeInsets.zero, child: Column(children: [
        IconTile(Icons.share_outlined, 'Share your invite', 'Send your referral code to a new rider.'),
        Divider(height: 1),
        IconTile(Icons.person_add_alt_1_outlined, 'Friend registers', 'Their registration must be linked to your code.'),
        Divider(height: 1),
        IconTile(Icons.two_wheeler, 'Complete deliveries', 'Follow their delivery milestones once tracking is connected.'),
      ])), gap24,
      const SectionTitle('Your referrals'), gap8,
      const EmptyPanel(Icons.people_outline, 'Referral tracking not connected',
        'Live referral activity and verified rewards will appear here after backend integration.'), gap12,
      const Muted('The invite code and link are for demo use. No referral rewards are credited from this page.'),
    ])),
  );
}
