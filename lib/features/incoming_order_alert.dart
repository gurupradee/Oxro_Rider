import 'dart:async';

import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';

import '../data/models.dart';
import '../data/partner_controller.dart';
import '../ui/components.dart';
import '../ui/order_pay_breakdown.dart';
import '../ui/theme.dart';
import '../utils/demo_alert_sound.dart';
import 'orders_screen.dart';

/// A visual/audio alert for offers from the existing local three-order queue.
/// This does not request notifications permission or call a backend.
class IncomingDemoOrderAlert extends StatefulWidget {
  const IncomingDemoOrderAlert({
    super.key,
    required this.controller,
    required this.onAccepted,
  });

  final PartnerController controller;
  final VoidCallback onAccepted;

  @override
  State<IncomingDemoOrderAlert> createState() => _IncomingDemoOrderAlertState();
}

class _IncomingDemoOrderAlertState extends State<IncomingDemoOrderAlert>
    with SingleTickerProviderStateMixin {
  final Set<String> _alerted = <String>{};
  DeliveryOffer? _offer;
  bool _checkScheduled = false;
  bool _isCurrentRoute = true;
  late final AnimationController _animation;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _lifecycle = AppLifecycleListener(onResume: _scheduleCheck);
    widget.controller.clock.addListener(_scheduleCheck);
    widget.controller.addListener(_scheduleCheck);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isCurrentRoute = ModalRoute.isCurrentOf(context) ?? true;
    _scheduleCheck();
  }

  @override
  void didUpdateWidget(covariant IncomingDemoOrderAlert oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.clock.removeListener(_scheduleCheck);
      oldWidget.controller.removeListener(_scheduleCheck);
      widget.controller.clock.addListener(_scheduleCheck);
      widget.controller.addListener(_scheduleCheck);
      _offer = null;
      _alerted.clear();
      _scheduleCheck();
    }
  }

  @override
  void dispose() {
    widget.controller.clock.removeListener(_scheduleCheck);
    widget.controller.removeListener(_scheduleCheck);
    _lifecycle.dispose();
    _animation.dispose();
    super.dispose();
  }

  // PartnerController notifies during its own updates/builds. Defer setState
  // until the next frame to avoid modifying the widget tree mid-build.
  void _scheduleCheck() {
    if (_checkScheduled || !mounted) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      if (mounted) _checkNewOffers();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _checkNewOffers() {
    final controller = widget.controller;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (!_isCurrentRoute ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed) ||
        controller.busy) {
      return;
    }

    final state = controller.snapshot;
    final now = controller.clock.value;
    if (state == null || !state.signedIn || !state.onlineAt(now) ||
        state.active != null || state.offers.isEmpty) {
      _alerted.clear();
      if (_offer != null) setState(() => _offer = null);
      return;
    }

    final visible = controller.availableOffers(now);
    final shown = _offer;
    final current = shown != null &&
            visible.any((offer) => offer.order.id == shown.order.id)
        ? shown
        : null;
    // Every replay has distinct order IDs, even if declining an offer or
    // changing cash preferences changes which order is first in the list.
    final fresh = visible.where(
      (offer) => !_alerted.contains(offer.order.id) &&
          (current == null || offer.opensAt.isAfter(current.opensAt)),
    );
    if (fresh.isNotEmpty) {
      final next = fresh.last;
      _alerted.add(next.order.id);
      setState(() => _offer = next);
      _animation.forward(from: 0);
      unawaited(playDemoOrderAlertSound());
    } else if (shown != null && current == null) {
      setState(() => _offer = null);
    }
  }

  void _dismiss(DeliveryOffer offer) {
    if (_offer != offer) return;
    setState(() => _offer = null);
    _scheduleCheck();
  }

  Future<void> _respond(DeliveryOffer offer, bool accept) async {
    if (_offer != offer || widget.controller.busy) return;
    final success = await runAction(
      context,
      widget.controller,
      () => widget.controller.respondToOffer(
        offer.order.id,
        accept: accept,
      ),
    );
    if (!mounted || !success) return;
    _dismiss(offer);
    if (accept) widget.onAccepted();
  }

  @override
  Widget build(BuildContext context) {
    final offer = _offer;
    return IgnorePointer(
      ignoring: offer == null,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: offer == null
            ? const SizedBox.shrink(key: ValueKey('hidden'))
            : Stack(
                key: ValueKey(offer.order.id),
                children: [
                  const Positioned.fill(
                    child: ColoredBox(color: Color(0xAA001327)),
                  ),
                  Positioned.fill(
                    child: SafeArea(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: FadeTransition(
                              opacity: CurvedAnimation(
                                parent: _animation,
                                curve: Curves.easeOut,
                              ),
                              child: ScaleTransition(
                                scale: Tween<double>(begin: 0.88, end: 1)
                                    .animate(CurvedAnimation(
                                  parent: _animation,
                                  curve: Curves.easeOutBack,
                                )),
                                child: _OfferAlertCard(
                                  offer: offer,
                                  clock: widget.controller.clock,
                                  busy: widget.controller.busy,
                                  onClose: () => _dismiss(offer),
                                  onAccept: () => _respond(offer, true),
                                  onDecline: () => _respond(offer, false),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _OfferAlertCard extends StatelessWidget {
  const _OfferAlertCard({
    required this.offer,
    required this.clock,
    required this.busy,
    required this.onClose,
    required this.onAccept,
    required this.onDecline,
  });

  final DeliveryOffer offer;
  final ValueNotifier<DateTime> clock;
  final bool busy;
  final VoidCallback onClose;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final order = offer.order;
    return Material(
      color: context.colors.surfaceContainerLowest,
      elevation: 20,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 13, 10, 13),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Oxro.navy, Oxro.navyLight]),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.notifications_active_rounded,
                  color: Oxro.orange,
                  size: 27,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OxroText('NEW DELIVERY OFFER',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: .6,
                            fontSize: 14,
                          )),
                      OxroText('OXRO · Demo order alert',
                          style: TextStyle(color: Oxro.paleBlue, fontSize: 11)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'View offer later on Home',
                  onPressed: busy ? null : onClose,
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OrderHeading(order: order, stage: 'NEW ORDER'),
                if (order.riderPay case final pay?) ...[
                  gap8,
                  OrderPayBreakdown(pay: pay, compact: true),
                ],
                gap16,
                OrderStops(order),
                gap12,
                ValueListenableBuilder<DateTime>(
                  valueListenable: clock,
                  builder: (context, now, _) {
                    final remaining = offer.expiresAt.difference(now);
                    final seconds = remaining.inSeconds.clamp(0, 60);
                    return Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.timer_outlined,
                              size: 17,
                              color: context.warningAccent,
                            ),
                            const SizedBox(width: 5),
                            Expanded(child: Muted('Accept before time runs out',
                                color: context.warning)),
                            Mono('${seconds}s', color: context.warning, size: 17),
                          ],
                        ),
                        gap8,
                        LinearProgressIndicator(
                          value: (remaining.inMilliseconds / 60000)
                              .clamp(0.0, 1.0).toDouble(),
                          borderRadius: BorderRadius.circular(5),
                          color: context.warningAccent,
                          backgroundColor: context.warningFill,
                        ),
                      ],
                    );
                  },
                ),
                gap16,
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy ? null : onDecline,
                        child: const OxroText('Decline'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: busy ? null : onAccept,
                        icon: const Icon(Icons.check_circle_outline_rounded,
                            size: 19),
                        label: const OxroText('Accept Order'),
                      ),
                    ),
                  ],
                ),
                gap8,
                const Muted(
                  'Demo only · No real restaurant or customer is contacted.',
                  align: TextAlign.center,
                  size: 10,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
