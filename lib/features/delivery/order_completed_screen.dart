import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/models.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';

/// Premium completion UI adapted from oxro_rider's green success screen.
class OrderCompletedScreen extends StatefulWidget {
  const OrderCompletedScreen({
    super.key,
    required this.receipt,
    required this.state,
    required this.onHome,
    required this.onEarnings,
  });

  final OrderReceipt receipt;
  final PartnerSnapshot state;
  final VoidCallback onHome;
  final VoidCallback onEarnings;

  @override
  State<OrderCompletedScreen> createState() => _OrderCompletedScreenState();
}

class _OrderCompletedScreenState extends State<OrderCompletedScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reveal;

  static const _deepGreen = Color(0xff075e36);
  static const _forestGreen = Color(0xff087947);
  static const _ink = Color(0xff193228);
  static const _secondaryInk = Color(0xff63766c);

  @override
  void initState() {
    super.initState();
    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final receipt = widget.receipt;
    final order = receipt.order;
    final progress = widget.state.dailyBonusProgress(receipt.completedAt);
    final milestoneCredit = widget.state
        .dailyBonusesFor(receipt.completedAt)
        .where((credit) => credit.at.isAtSameMomentAs(receipt.completedAt))
        .fold<int>(0, (sum, credit) => sum + credit.amount);
    final target = progress.nextTier?.deliveries ?? progress.preferredTiers.last.deliveries;
    final completed = progress.completed.clamp(0, target);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onHome();
      },
      child: Scaffold(
        backgroundColor: _deepGreen,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    const BrandLogo(),
                    const SizedBox(width: 9),
                    const Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: OxroText(
                          Oxro.appName,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: Colors.white.withValues(alpha: .22)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded, size: 16, color: Colors.white),
                          SizedBox(width: 5),
                          OxroText('ORDER COMPLETED',
                            style: TextStyle(color: Colors.white,
                              fontSize: 10, fontWeight: FontWeight.w800,
                              letterSpacing: .6),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  child: Column(
                    children: [
                      AnimatedBuilder(
                        animation: _reveal,
                        builder: (context, _) {
                          final start = Curves.easeOutBack.transform(
                            (_reveal.value / .68).clamp(0.0, 1.0));
                          return SizedBox(
                            height: 138,
                            width: 230,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CustomPaint(
                                  size: const Size(230, 138),
                                  painter: _SuccessBurstPainter(_reveal.value),
                                ),
                                Transform.scale(
                                  scale: .50 + .50 * start,
                                  child: Container(
                                    width: 98,
                                    height: 98,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withValues(alpha: .15),
                                      border: Border.all(color: Colors.white.withValues(alpha: .25), width: 2),
                                    ),
                                    padding: const EdgeInsets.all(10),
                                    child: Container(
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white,
                                      ),
                                      child: const Icon(Icons.check_rounded,
                                        color: _forestGreen, size: 44),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 2),
                      const OxroText('Trip completed!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 23, fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      TweenAnimationBuilder<int>(
                        tween: IntTween(begin: 0, end: receipt.payout),
                        duration: const Duration(milliseconds: 1100),
                        curve: Curves.easeOutCubic,
                        builder: (context, amount, _) => OxroText(
                          '+${rupees(amount)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                            fontSize: 39, fontWeight: FontWeight.w700,
                            letterSpacing: -.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      OxroText(
                        'Earnings Wallet · ${rupees(widget.state.walletBalance)}',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withValues(alpha: .84),
                          fontSize: 12.5, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 23),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (context, t, child) => Opacity(
                          opacity: t,
                          child: Transform.translate(offset: Offset(0, 26 * (1 - t)), child: child),
                        ),
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(23),
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .12),
                              blurRadius: 22, offset: const Offset(0, 10))],
                          ),
                          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const OxroText('TRIP DETAILS',
                                          style: TextStyle(color: _secondaryInk,
                                            fontSize: 10, fontWeight: FontWeight.w800,
                                            letterSpacing: 1.5),
                                        ),
                                        const SizedBox(height: 5),
                                        OxroText('Order #${receipt.id}',
                                          style: const TextStyle(
                                            color: _ink,
                                            fontSize: 19, fontWeight: FontWeight.w800),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                                    decoration: BoxDecoration(color: const Color(0xfffff2de),
                                      borderRadius: BorderRadius.circular(20)),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.star_rounded, color: Color(0xffcf8610), size: 15),
                                        const SizedBox(width: 3),
                                        OxroText(receipt.rating,
                                          style: const TextStyle(color: Color(0xff825b1d),
                                            fontWeight: FontWeight.w800, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 28),
                              _detail(
                                Icons.storefront_outlined,
                                'PICKUP',
                                receipt.restaurant,
                                address: order?.pickupAddress,
                                photo: order?.restaurantImage,
                                subtitle: order == null
                                    ? receipt.payment.label
                                    : '${order.itemCount} ${order.itemCount == 1 ? 'item' : 'items'} · ${receipt.payment.label}',
                                largePhoto: true,
                              ),
                              if (receipt.customer.isNotEmpty) ...[
                                const SizedBox(height: 13),
                                _detail(Icons.location_on_outlined, 'DROP-OFF', receipt.customer,
                                  address: order?.dropAddress),
                              ],
                              if (order != null) ...[
                                const SizedBox(height: 13),
                                _detail(Icons.shopping_bag_outlined, 'ITEMS', order.itemSummary),
                              ],
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xfff4f8f4),
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Column(
                                  children: [
                                    if (receipt.riderPay case final pay?) ...[
                                      _moneyRow(
                                        'Distance Pay · ${pay.distanceLabel}',
                                        rupees(pay.distancePay),
                                      ),
                                      if (pay.incentivePay > 0) ...[
                                        const SizedBox(height: 10),
                                        _moneyRow(
                                          pay.incentiveLabel ?? 'Order Bonus',
                                          '+${rupees(pay.incentivePay)}',
                                          highlight: true,
                                        ),
                                      ],
                                      if (pay.tip > 0) ...[
                                        const SizedBox(height: 10),
                                        _moneyRow(
                                          'Customer Tip',
                                          '+${rupees(pay.tip)}',
                                          highlight: true,
                                        ),
                                      ],
                                    ] else ...[
                                      _moneyRow('Base Pay', rupees(receipt.payout - receipt.extra)),
                                      if (receipt.extra > 0) ...[
                                        const SizedBox(height: 10),
                                        _moneyRow('Surge', '+${rupees(receipt.extra)}',
                                          highlight: true),
                                      ],
                                    ],
                                    const Divider(height: 22),
                                    _moneyRow('Total Earned', rupees(receipt.payout),
                                      highlight: true, isTotal: true),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  const Icon(Icons.route_rounded, size: 16, color: _secondaryInk),
                                  const SizedBox(width: 5),
                                  Expanded(child: OxroText(
                                    '${receipt.distance.toStringAsFixed(1)} km  ·  ${receipt.payment.label}',
                                    style: const TextStyle(fontSize: 12,
                                      color: _secondaryInk, fontWeight: FontWeight.w600),
                                  )),
                                  const Icon(Icons.check_circle_rounded, color: _forestGreen, size: 17),
                                  const SizedBox(width: 4),
                                  const OxroText('Completed',
                                    style: TextStyle(color: _forestGreen,
                                      fontSize: 11, fontWeight: FontWeight.w800)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .13),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: Colors.white.withValues(alpha: .15)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.emoji_events_outlined,
                              color: Color(0xffffd777), size: 25),
                            const SizedBox(width: 11),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const OxroText('Daily bonus progress',
                                  style: TextStyle(color: Colors.white,
                                    fontWeight: FontWeight.w800, fontSize: 12.5)),
                                const SizedBox(height: 2),
                                OxroText(
                                  milestoneCredit == 0
                                      ? '$completed / $target deliveries'
                                      : '+${rupees(milestoneCredit)} credited to earnings',
                                  style: TextStyle(color: Colors.white.withValues(alpha: .76),
                                    fontSize: 11.5),
                                ),
                              ],
                            )),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .17),
                                borderRadius: BorderRadius.circular(12)),
                              child: OxroText('${rupees(progress.payable?.credit ?? 0)} provisional',
                                style: const TextStyle(color: Colors.white, fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(
                  color: _deepGreen,
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .10),
                    blurRadius: 12, offset: const Offset(0, -8))],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: widget.onHome,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _forestGreen,
                        minimumSize: const Size(0, 51),
                      ),
                      icon: const Icon(Icons.radar_rounded),
                      label: const OxroText('Find Next Order'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: widget.onEarnings,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 44),
                        side: BorderSide(color: Colors.white.withValues(alpha: .36)),
                      ),
                      icon: const Icon(Icons.account_balance_wallet_outlined),
                      label: const OxroText('View Earnings Breakdown'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detail(
    IconData icon,
    String label,
    String value, {
    String? address,
    String? photo,
    String? subtitle,
    bool largePhoto = false,
  }) {
    final size = largePhoto ? 68.0 : 34.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (photo != null && photo.trim().isNotEmpty)
          AssetPhoto(
            photo,
            size: size,
            radius: 12,
            fallback: icon,
          )
        else
          Container(
            height: size,
            width: size,
            decoration: BoxDecoration(
              color: const Color(0xffeaf7ee),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: largePhoto ? 28 : 18, color: _forestGreen),
          ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OxroText(label, style: const TextStyle(color: _secondaryInk,
                fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
              const SizedBox(height: 3),
              OxroText(value, style: TextStyle(color: _ink,
                fontSize: largePhoto ? 15 : 13.5, fontWeight: FontWeight.w700)),
              if (subtitle != null && subtitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                OxroText(subtitle, style: const TextStyle(
                  color: _secondaryInk,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                )),
              ],
              if (address != null) ...[
                const SizedBox(height: 3),
                OxroText(address, style: const TextStyle(color: _secondaryInk,
                  fontSize: 11.5)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _moneyRow(String label, String amount, {
    bool highlight = false, bool isTotal = false,
  }) => Row(
    children: [
      Expanded(child: OxroText(label, style: TextStyle(
        color: isTotal ? _ink : _secondaryInk,
        fontSize: isTotal ? 14 : 12,
        fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
      ))),
      OxroText(amount, style: TextStyle(
        fontFeatures: const [FontFeature.tabularFigures()],
        color: highlight ? _forestGreen : _ink,
        fontSize: isTotal ? 19 : 12.5,
        fontWeight: FontWeight.w800,
      )),
    ],
  );
}

/// Small one-time particles and expanding rings; no animation dependencies.
class _SuccessBurstPainter extends CustomPainter {
  const _SuccessBurstPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ringProgress = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    for (var i = 0; i < 2; i++) {
      final radius = 49 + (i * 13) + ringProgress * (22 + i * 17);
      final opacity = (1 - progress * (0.86 + i * .09)).clamp(0.0, 1.0);
      canvas.drawCircle(
        center, radius,
        Paint()
          ..color = Colors.white.withValues(alpha: opacity * .33)
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == 0 ? 3 : 1.6,
      );
    }
    final fly = Curves.easeOutQuad.transform(progress.clamp(0.0, 1.0));
    for (var i = 0; i < 20; i++) {
      final angle = math.pi * 2 * i / 20;
      final radius = 42 + fly * (35 + (i % 4) * 8);
      final centerDot = Offset(center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius * .72);
      final alpha = (1 - (progress - .45).clamp(0.0, .55) / .55).clamp(0.0, 1.0);
      final colors = [Colors.white, const Color(0xffffd777), const Color(0xffb2f8cc)];
      canvas.save();
      canvas.translate(centerDot.dx, centerDot.dy);
      canvas.rotate(angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero,
          width: i.isEven ? 5 : 3.4, height: i.isEven ? 9 : 5.5),
          const Radius.circular(2)),
        Paint()..color = colors[i % colors.length].withValues(alpha: alpha * .9),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SuccessBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
