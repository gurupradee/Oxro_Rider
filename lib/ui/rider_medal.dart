import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'oxro_localization.dart';
import '../data/rider_progress.dart';

Color riderMedalColor(RiderLevel level) => switch (level.name) {
  'Bronze' => const Color(0xffd28c60),
  'Silver' => const Color(0xffc4d2e2),
  'Gold' => const Color(0xffffc84d),
  _ => const Color(0xff82cfff),
};

class RiderMedal extends StatelessWidget {
  const RiderMedal({super.key, required this.level, required this.size,
    this.locked = false});
  final RiderLevel level;
  final double size;
  final bool locked;
  @override
  Widget build(BuildContext context) => Opacity(
    opacity: locked ? .45 : 1,
    child: Image.asset('assets/images/oxro_medal_${level.name.toLowerCase()}.png',
      width: size, height: size, fit: BoxFit.contain,
      semanticLabel: '${level.name} medal',
      errorBuilder: (_, _, _) => Icon(Icons.workspace_premium_rounded,
        size: size, color: riderMedalColor(level))),
  );
}

/// A recognition event, not an incentive or payment.
RiderLevel? medalAtDeliveryCount(int count) {
  if (count == 1) return RiderLevel.all.first;
  for (final level in RiderLevel.all.skip(1)) {
    if (count == level.target) return level;
  }
  return null;
}

class MedalCelebration extends StatefulWidget {
  const MedalCelebration({super.key, required this.level, required this.count});
  final RiderLevel level;
  final int count;
  @override
  State<MedalCelebration> createState() => _MedalCelebrationState();
}

class _MedalCelebrationState extends State<MedalCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(vsync: this,
    duration: const Duration(milliseconds: 1800));
  @override
  void initState() { super.initState(); _animation.forward(); }
  @override
  void dispose() { _animation.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final color = riderMedalColor(widget.level);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Dialog(
      backgroundColor: const Color(0xff061b38),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: color.withValues(alpha: .6))),
      child: SingleChildScrollView(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          OxroText('LEVEL UNLOCKED', style: TextStyle(color: color,
            fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 3)),
          const SizedBox(height: 12),
          AnimatedBuilder(animation: _animation, builder: (_, child) {
            final t = reduced ? 1.0 : _animation.value;
            final reveal = Curves.easeOutBack.transform((t / .55).clamp(0.0, 1.0).toDouble());
            final turn = math.pi * 2 * Curves.easeOutCubic.transform((t / .8).clamp(0.0, 1.0).toDouble());
            return SizedBox(height: 208, width: 230, child: Stack(alignment: Alignment.center, children: [
              Positioned.fill(child: CustomPaint(painter: _MedalBurst(t, color))),
              Container(width: 155, height: 155, decoration: BoxDecoration(shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: color.withValues(alpha: .34), blurRadius: 38, spreadRadius: 12)])),
              Transform.scale(scale: .25 + .75 * reveal,
                child: Transform(transform: Matrix4.identity()..setEntry(3, 2, .002)..rotateY(turn),
                  alignment: Alignment.center, child: child)),
            ]));
          }, child: RiderMedal(level: widget.level, size: 176)),
          OxroText('${widget.level.name} Partner', textAlign: TextAlign.center,
            style: TextStyle(color: color, fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          OxroText('${widget.count} completed ${widget.count == 1 ? 'delivery' : 'deliveries'}',
            style: const TextStyle(color: Colors.white70, fontSize: 15)),
          const SizedBox(height: 12),
          const OxroText('Your medal is now displayed on your profile.', textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 22),
          SizedBox(width: double.infinity, child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: const Color(0xff061b38)),
            onPressed: () => Navigator.of(context).pop(), child: const OxroText('Continue'))),
        ]),
      )),
    );
  }
}

class _MedalBurst extends CustomPainter {
  const _MedalBurst(this.t, this.color);
  final double t;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    for (var i = 0; i < 26; i++) {
      final a = i * math.pi * 2 / 26;
      final radius = 42 + Curves.easeOutCubic.transform(t) * (35 + i % 5 * 8);
      final p = center + Offset(math.cos(a) * radius, math.sin(a) * radius * .85);
      final opacity = (1 - t * .82).clamp(0.0, 1.0).toDouble();
      final paint = Paint()..color = (i.isEven ? color : Colors.white).withValues(alpha: opacity)
        ..strokeWidth = 1.7 ..strokeCap = StrokeCap.round;
      canvas.drawLine(p - const Offset(3, 0), p + const Offset(3, 0), paint);
      canvas.drawLine(p - const Offset(0, 3), p + const Offset(0, 3), paint);
    }
  }
  @override
  bool shouldRepaint(covariant _MedalBurst oldDelegate) => oldDelegate.t != t || oldDelegate.color != color;
}
