import 'package:flutter/material.dart';
import 'oxro_localization.dart';
import 'theme.dart';

abstract final class FinanceColors {
  static const navy = Oxro.navy;
}

Color financeBackground(BuildContext context) => context.dark
    ? context.colors.surface
    : const Color(0xfff5f6f8);

Color financeTint(BuildContext context, Color accent, {double strength = .10}) =>
    Color.alphaBlend(context.colors.primary.withValues(alpha: strength), context.colors.surfaceContainerLowest);

Color _ink(BuildContext context, Color accent) => context.colors.primary;

class FinanceIcon extends StatelessWidget {
  const FinanceIcon({super.key, required this.icon, required this.accent});
  final IconData icon;
  final Color accent;
  @override
  Widget build(BuildContext context) => Container(
    width: 38, height: 38,
    decoration: BoxDecoration(color: financeTint(context, accent, strength: .065), borderRadius: BorderRadius.circular(12)),
    child: Icon(icon, color: _ink(context, accent), size: 20),
  );
}

class FinanceHero extends StatelessWidget {
  const FinanceHero({super.key, required this.colors, required this.icon, required this.label, required this.amount, required this.subtitle, required this.footer});
  final List<Color> colors;
  final IconData icon;
  final String label, amount, subtitle;
  final Widget footer;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [BoxShadow(color: colors.last.withValues(alpha: .18), blurRadius: 18, offset: const Offset(0, 7))],
    ),
    child: ClipRRect(borderRadius: BorderRadius.circular(24), child: Stack(children: [
      Positioned(right: -40, top: -56, child: Container(width: 180, height: 180, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: .08), width: 27)))),
      Positioned(right: 12, top: 15, child: Icon(icon, size: 100, color: Colors.white.withValues(alpha: .075))),
      Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [Icon(icon, color: const Color(0xffd9e5f5), size: 21), const SizedBox(width: 9), Expanded(child: OxroText(label, style: const TextStyle(color: Color(0xffe1f1ff), fontWeight: FontWeight.w600, fontSize: 15)))]),
        const SizedBox(height: 10),
        Align(alignment: Alignment.centerLeft, child: FittedBox(fit: BoxFit.scaleDown, child: OxroText(amount, style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800, fontFeatures: Oxro.numericFontFeatures)))),
        const SizedBox(height: 5),
        OxroText(subtitle, style: const TextStyle(color: Color(0xffc7e0ee), fontSize: 12)),
        const SizedBox(height: 18),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .10), borderRadius: BorderRadius.circular(13)), child: footer),
      ])),
    ])),
  );
}

class FinanceMetric extends StatelessWidget {
  const FinanceMetric({super.key, required this.label, required this.amount, required this.icon, required this.accent});
  final String label, amount;
  final IconData icon;
  final Color accent;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: context.colors.surfaceContainerLowest,
      border: Border.all(color: context.colors.outlineVariant),
      borderRadius: BorderRadius.circular(17),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      FinanceIcon(icon: icon, accent: accent),
      const SizedBox(height: 9),
      OxroText(label, style: TextStyle(color: context.colors.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w600)),
      const SizedBox(height: 5),
      Align(alignment: Alignment.centerLeft, child: FittedBox(fit: BoxFit.scaleDown, child: OxroText(amount, style: TextStyle(color: _ink(context, accent), fontWeight: FontWeight.w800, fontSize: 25, fontFeatures: Oxro.numericFontFeatures)))),
    ]),
  );
}
