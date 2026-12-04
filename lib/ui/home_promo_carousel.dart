import 'dart:async';

import 'package:flutter/material.dart';
import 'oxro_localization.dart';

/// The three in-app promotions replace the old Home incentive detail cards.
/// No payout, order, shift or referral business logic is changed here.
class HomePromoCarousel extends StatefulWidget {
  const HomePromoCarousel({
    super.key,
    required this.isActive,
    required this.onIncentives,
    required this.onReferral,
    required this.onEarnings,
  });

  final bool isActive;
  final Future<void> Function() onIncentives;
  final Future<void> Function() onReferral;
  final VoidCallback onEarnings;

  @override
  State<HomePromoCarousel> createState() => _HomePromoCarouselState();
}

class _HomePromoCarouselState extends State<HomePromoCarousel>
    with WidgetsBindingObserver {
  static const _interval = Duration(seconds: 5);
  static const _firstPage = 3000;
  final _pages = PageController(initialPage: _firstPage, keepPage: false);
  Timer? _timer;
  int _index = 0;
  bool _scrolling = false;
  bool _opening = false;
  bool _foreground = true;
  ModalRoute<dynamic>? _route;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    _schedule();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    _schedule();
  }

  @override
  void didUpdateWidget(covariant HomePromoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (!widget.isActive || !_foreground || _scrolling || _opening) return;
    _timer = Timer(_interval, () {
      if (!mounted) return;
      if (_route?.isCurrent == false || !_pages.hasClients) {
        _schedule();
        return;
      }
      // A virtual sequence lets the third slide roll naturally into the first.
      _pages.nextPage(duration: const Duration(milliseconds: 420),
          curve: Curves.easeInOutCubic).whenComplete(() {
        if (mounted) _schedule();
      });
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.horizontal) {
      return false;
    }
    if (notification is ScrollStartNotification) {
      _scrolling = true;
      _timer?.cancel();
    } else if (notification is ScrollEndNotification) {
      _scrolling = false;
      _schedule();
    }
    return false;
  }

  Future<void> _open(int index) async {
    if (_opening) return;
    _opening = true;
    _timer?.cancel();
    try {
      switch (index) {
        case 0:
          await widget.onIncentives();
          break;
        case 1:
          await widget.onReferral();
          break;
        case 2:
          widget.onEarnings();
          break;
      }
    } finally {
      _opening = false;
      if (mounted) _schedule();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return Column(
      children: [
        SizedBox(
          height: 166.0 + (scale - 1).clamp(0.0, 2.0).toDouble() * 105.0,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: PageView.builder(
              controller: _pages,
              onPageChanged: (page) => setState(() => _index = page % 3),
              itemBuilder: (context, page) {
                final index = page % 3;
                return _PromoBanner(index: index, onTap: () => _open(index));
              },
            ),
          ),
        ),
        const SizedBox(height: 9),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (i) => AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: i == _index ? 19 : 6,
            height: 6,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: i == _index ? const Color(0xffff781f)
                  : Theme.of(context).colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(8),
            ),
          )),
        ),
      ],
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.index, required this.onTap});
  final int index;
  final VoidCallback onTap;

  static const _titles = ['Incentives', 'Refer a Friend', 'Earnings'];
  static const _subtitles = [
    'Deliver more. Unlock bonus rewards.',
    'Invite your friends and earn rewards.',
    'Track your earnings and weekly payouts.',
  ];
  static const _labels = ['EXPLORE REWARDS', 'INVITE & EARN', 'YOUR MONEY'];
  static const _actions = ['View incentives', 'Invite now', 'View earnings'];
  static const _accents = [Color(0xffb9500b), Color(0xff3d54b5), Color(0xff087c65)];
  static const _backgrounds = [
    [Color(0xfffff8ed), Color(0xffffdfb6)],
    [Color(0xfff5f6ff), Color(0xffd7e0ff)],
    [Color(0xffeffbf7), Color(0xffcceee6)],
  ];

  @override
  Widget build(BuildContext context) {
    final accent = _accents[index];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
      child: Material(
        color: Colors.transparent,
        elevation: 2,
        shadowColor: accent.withValues(alpha: .20),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: _backgrounds[index],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: .85)),
          ),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                Positioned.fill(child: IgnorePointer(child: CustomPaint(
                  painter: _BannerDecoration(accent),
                ))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(15, 11, 7, 11),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 6,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OxroText(_labels[index], maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: accent, fontSize: 9,
                                letterSpacing: .8, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            OxroText(_titles[index], maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Color(0xff002046),
                                fontSize: 21, height: 1.08, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 6),
                            OxroText(_subtitles[index], maxLines: 3, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Color(0xff39475b), fontSize: 12,
                                height: 1.25, fontWeight: FontWeight.w500)),
                            const SizedBox(height: 9),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(color: accent.withValues(alpha: .10),
                                borderRadius: BorderRadius.circular(20)),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Flexible(child: OxroText(_actions[index], maxLines: 1,
                                  overflow: TextOverflow.ellipsis, style: TextStyle(color: accent,
                                    fontSize: 11, fontWeight: FontWeight.w700))),
                                const SizedBox(width: 3),
                                Icon(Icons.arrow_forward_rounded, color: accent, size: 14),
                              ]),
                            ),
                          ],
                        ),
                      ),
                      Expanded(flex: 4, child: _PromoArtwork(index: index, accent: accent)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerDecoration extends CustomPainter {
  const _BannerDecoration(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: .37);
    canvas.drawCircle(Offset(size.width * .92, size.height * .27), size.height * .72, p);
    p..color = color.withValues(alpha: .07)..style = PaintingStyle.stroke..strokeWidth = 1.2;
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(Offset(size.width * .88, size.height * .65), size.height * (.45 + i * .12), p);
    }
    p..style = PaintingStyle.fill..color = color.withValues(alpha: .10);
    final wave = Path()..moveTo(0, size.height)..quadraticBezierTo(size.width * .55, size.height * .90, size.width, size.height * .75)..lineTo(size.width, size.height)..close();
    canvas.drawPath(wave, p);
  }
  @override
  bool shouldRepaint(covariant _BannerDecoration oldDelegate) => oldDelegate.color != color;
}

class _PromoArtwork extends StatelessWidget {
  const _PromoArtwork({required this.index, required this.accent});
  final int index;
  final Color accent;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.contain,
    child: SizedBox(width: 130, height: 134, child: Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Container(width: 106, height: 106, decoration: BoxDecoration(
          shape: BoxShape.circle, gradient: LinearGradient(
            colors: [Colors.white.withValues(alpha: .88), accent.withValues(alpha: .12)],
            begin: Alignment.topLeft, end: Alignment.bottomRight))),
        if (index == 0) ...[
          Positioned(top: 5, right: 7, child: Transform.rotate(angle: .18,
            child: const Icon(Icons.card_giftcard_rounded, size: 49, color: Color(0xffed871c)))),
          Positioned(left: 0, bottom: 3, child: Image.asset('assets/images/oxro_promo_rider.png',
            width: 117, height: 115, fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.delivery_dining_rounded, size: 95, color: Color(0xff31542a)))),
          const Positioned(left: 1, top: 6, child: _Coin(size: 27)),
          const Positioned(right: 0, bottom: 17, child: _Coin(size: 23)),
        ] else if (index == 1) ...[
          Positioned(top: 25, left: 7, child: Transform.rotate(angle: -.13,
            child: _ArtTile(icon: Icons.person_rounded, color: accent, size: 57))),
          Positioned(bottom: 16, right: 8, child: Transform.rotate(angle: .10,
            child: _ArtTile(icon: Icons.person_add_alt_1_rounded, color: const Color(0xff6979de), size: 68))),
          const Positioned(top: 2, right: 3, child: _Coin(size: 31)),
          const Positioned(bottom: 6, left: 0, child: Icon(Icons.auto_awesome, color: Color(0xff6473ce), size: 23)),
        ] else ...[
          Positioned(top: 8, right: 7, child: Transform.rotate(angle: .10,
            child: const _ArtTile(icon: Icons.trending_up_rounded, color: Color(0xff1f9f84), size: 67))),
          Positioned(bottom: 17, left: 9, child: Transform.rotate(angle: -.09,
            child: const _ArtTile(icon: Icons.account_balance_wallet_rounded, color: Color(0xff075e58), size: 79))),
          const Positioned(top: 12, left: 4, child: _Coin(size: 27)),
          const Positioned(bottom: 8, right: 2, child: _Coin(size: 30)),
        ],
      ],
    )),
  );
}

class _ArtTile extends StatelessWidget {
  const _ArtTile({required this.icon, required this.color, required this.size});
  final IconData icon;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * .25),
      gradient: LinearGradient(colors: [Color.lerp(color, Colors.white, .23)!, color],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
      border: Border.all(color: Colors.white.withValues(alpha: .6), width: 1.5),
      boxShadow: [BoxShadow(color: color.withValues(alpha: .27), blurRadius: 10, offset: const Offset(0, 5))],
    ),
    child: Icon(icon, color: Colors.white, size: size * .62),
  );
}

class _Coin extends StatelessWidget {
  const _Coin({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Transform.rotate(angle: -.19,
    child: Container(width: size, height: size, alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle,
        gradient: const LinearGradient(colors: [Color(0xffffecaa), Color(0xffe6a021)],
          begin: Alignment.topLeft, end: Alignment.bottomRight),
        border: Border.all(color: const Color(0xfff9c34f), width: 2),
        boxShadow: const [BoxShadow(color: Color(0x3379470c), blurRadius: 4, offset: Offset(0, 2))]),
      child: OxroText('₹', style: TextStyle(color: const Color(0xff8a510a), fontSize: size * .60,
        height: 1, fontWeight: FontWeight.w900)),
    ),
  );
}
