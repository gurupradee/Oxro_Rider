import 'dart:async';

import 'package:flutter/material.dart';
import 'ui/oxro_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/models.dart';
import 'data/partner_controller.dart';
import 'data/partner_repository.dart';
import 'data/rider_notifications.dart';
import 'features/account/bank_details_screen.dart';
import 'features/account/incentives_screen.dart';
import 'features/delivery/delivery_flow.dart';
import 'features/delivery/delivery_help.dart';
import 'features/delivery/order_completed_screen.dart';
import 'features/earnings_screen.dart';
import 'features/home_screen.dart';
import 'features/incoming_order_alert.dart';
import 'features/notifications_screen.dart';
import 'features/onboarding/rider_setup_screen.dart';
import 'features/orders_screen.dart';
import 'features/profile_screen.dart';
import 'features/shift_screen.dart';
import 'features/splash_screen.dart';
import 'ui/components.dart';
import 'ui/device_readiness_banner.dart';
import 'ui/rider_avatar.dart';
import 'ui/theme.dart';

class OxroPartnerApp extends StatefulWidget {
  const OxroPartnerApp({super.key, required this.repository});
  final PartnerRepository repository;

  @override
  State<OxroPartnerApp> createState() => _OxroPartnerAppState();
}

class _OxroPartnerAppState extends State<OxroPartnerApp> {
  late final PartnerController _controller;
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AppLifecycleListener _deviceLifecycle;

  @override
  void initState() {
    super.initState();
    _controller = PartnerController(widget.repository);
    _deviceLifecycle = AppLifecycleListener(onStateChange: (state) {
      // inactive includes permission dialogs; only suspend on hide/pause.
      if (state == AppLifecycleState.resumed) _controller.setDeviceForeground(true);
      if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused ||
          state == AppLifecycleState.detached) _controller.setDeviceForeground(false);
    });
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _deviceLifecycle.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) => MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: Oxro.appName,
      theme: Oxro.theme(Brightness.light),
      darkTheme: Oxro.theme(Brightness.dark),
      themeMode: _controller.snapshot?.nightMode == true
          ? ThemeMode.dark
          : ThemeMode.light,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      locale: Locale(
        _controller.snapshot?.riderSetup.language.code ?? 'en',
        'IN',
      ),
      supportedLocales: [
        for (final language in RiderLanguage.values)
          Locale(language.code, 'IN'),
      ],
      builder: (context, child) =>
          DeliveryHelpScope(controller: _controller, child: DeviceReadinessMonitor(controller: _controller, navigatorKey: _navigatorKey, child: child!)),
      home: _StartupGate(controller: _controller),
    ),
  );
}

/// Show the launch animation before the saved session gate.
class _StartupGate extends StatefulWidget {
  const _StartupGate({required this.controller});
  final PartnerController controller;

  @override
  State<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<_StartupGate> {
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _showSplash = false);
    });
  }

  @override
  Widget build(BuildContext context) => _showSplash
      ? const OxroSplashScreen()
      : _AppGate(controller: widget.controller);
}

class _AppGate extends StatelessWidget {
  const _AppGate({required this.controller});
  final PartnerController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.snapshot;
    if (state != null) {
      return state.signedIn && state.riderSetup.complete
          ? _PartnerShell(controller: controller)
          : RiderSetupScreen(controller: controller);
    }
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Panel(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandLogo(size: 88),
                  gap16,
                  const Heading(Oxro.appName, size: 27),
                  gap8,
                  Muted(
                    controller.error ?? 'Opening rider workspace…',
                    align: TextAlign.center,
                  ),
                  gap16,
                  if (controller.busy || controller.error == null)
                    const CircularProgressIndicator()
                  else
                    FilledButton(
                      onPressed: controller.load,
                      child: const OxroText('Try Again'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PartnerShell extends StatefulWidget {
  const _PartnerShell({required this.controller});
  final PartnerController controller;

  @override
  State<_PartnerShell> createState() => _PartnerShellState();
}

class _PartnerShellState extends State<_PartnerShell> {
  int _tab = 0;
  bool _deliveryOpen = false;
  PartnerController get _controller => widget.controller;

  void _select(int index) => setState(() => _tab = index);

  @override
  Widget build(BuildContext context) {
    final state = _controller.snapshot!;
    return Scaffold(
      // The rider header belongs to each tab's scroll content, not a fixed appBar.
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  IndexedStack(
                    index: _tab,
                    sizing: StackFit.expand,
                    children: [
                      HomeScreen(
                        isActive: _tab == 0,
                        controller: _controller,
                        header: _scrollingHeader(
                          state.riderSetup.name,
                          state,
                        ),
                        onShifts: () => _select(2),
                        onDelivery: _openDelivery,
                        onEarnings: () => _select(3),
                      ),
                      OrdersScreen(
                        header: _scrollingHeader(
                          'Orders',
                          state,
                        ),
                        controller: _controller,
                        onHome: () => _select(0),
                        onDelivery: _openDelivery,
                        onReceipt: _openReceipt,
                      ),
                      ShiftScreen(
                        controller: _controller,
                        header: _scrollingHeader('Shift', state),
                      ),
                      EarningsScreen(
                        header: _scrollingHeader(
                          'Earnings',
                          state,
                        ),
                        controller: _controller,
                        onBank: () =>
                            _open(BankDetailsScreen(controller: _controller)),
                        onIncentives: () =>
                            _open(IncentivesScreen(controller: _controller)),
                      ),
                      ProfileScreen(
                        controller: _controller,
                        header: _scrollingHeader(
                          'Profile',
                          state,
                        ),
                      ),
                    ],
                  ),
                  Visibility(
                    visible: _tab != 1,
                    maintainState: true,
                    child: IncomingDemoOrderAlert(
                      controller: _controller,
                      onAccepted: _openDelivery,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _select,
        height: 65,
        backgroundColor: context.colors.surfaceContainerLowest,
        indicatorColor: context.colors.secondaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: Theme.of(context).textTheme.labelMedium?.fontFamily,
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: oxroTr(context, 'Home'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: state.active != null,
              label: const OxroText('1'),
              child: const Icon(Icons.receipt_long_outlined),
            ),
            label: oxroTr(context, 'Orders'),
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: oxroTr(context, 'Shift'),
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            label: oxroTr(context, 'Earnings'),
          ),
          NavigationDestination(
            icon: RiderAvatar(state.riderSetup.avatarPhoto, size: 24),
            label: oxroTr(context, 'Profile'),
          ),
        ],
      ),
    );
  }

  // Keep the same logo, duty control and notification button on each tab.
  // The text changes with the selected page and the bar scrolls with its list.
  Widget _scrollingHeader(String title, PartnerSnapshot state) =>
      ValueListenableBuilder<DateTime>(
        valueListenable: _controller.clock,
        builder: (context, now, _) => _RiderBar(
          title: title,
          riderSetup: state.riderSetup,
          online: state.onlineAt(now),
          canToggle: !_controller.busy,
          onDuty: _toggleDuty,
          unread:
              liveOfferNotices(_controller.availableOffers(now))
                  .any((notice) => !notice.isReadBy(state)) ||
              riderNotices(state, now).any((notice) => !notice.isReadBy(state)),
          onAlerts: _alerts,
        ),
      );

  void _open(Widget screen) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _openDelivery() async {
    final id = _controller.snapshot?.active?.order.id;
    if (id == null || _deliveryOpen) return;
    _deliveryOpen = true;
    final route = MaterialPageRoute<DeliveryExit>(
      builder: (_) => DeliveryFlow(controller: _controller, orderId: id),
    );
    final exit = await Navigator.of(context).push<DeliveryExit>(route);
    if (mounted && exit != null) _select(exit == DeliveryExit.home ? 0 : 3);
    // Navigator.push resolves before the reverse transition finishes.
    // Wait until the completion page has fully disappeared.
    await route.completed;
    _deliveryOpen = false;
  }

  void _openReceipt(OrderReceipt receipt) {
    Navigator.of(context)
        .push<DeliveryExit>(
          MaterialPageRoute(
            builder: (context) => OrderCompletedScreen(
              receipt: receipt,
              state: _controller.snapshot!,
              onHome: () => Navigator.pop(context, DeliveryExit.home),
              onEarnings: () => Navigator.pop(context, DeliveryExit.earnings),
            ),
          ),
        )
        .then((exit) {
          if (mounted && exit != null)
            _select(exit == DeliveryExit.home ? 0 : 3);
        });
  }

  Future<void> _toggleDuty() async {
    final state = _controller.snapshot!;
    final now = DateTime.now();
    if (state.onlineAt(now)) {
      await runAction(
        context,
        _controller,
        () => _controller.setDuty(false),
      );
      return;
    }
    final openBooking = state.openBookingAt(now);
    if (openBooking != null) {
      await runAction(
        context,
        _controller,
        () => _controller.setDuty(true),
      );
      return;
    }
    if (state.bookings.isEmpty) {
      // Stay OFFLINE and open a compact bottom sheet before starting duty.
      final go = await oxroSheet<bool>(
        context,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 6),
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                color: context.warningFill,
                shape: BoxShape.circle,
                border: Border.all(color: Oxro.orange, width: 2),
              ),
              child: Icon(
                Icons.calendar_month_rounded,
                size: 43,
                color: context.warning,
              ),
            ),
            gap16,
            const Heading(
              'First, book your slots',
              size: 22,
              align: TextAlign.center,
            ),
            gap8,
            const Muted(
              'Book a shift to go online during its scheduled time.',
              size: 13,
              align: TextAlign.center,
            ),
            gap24,
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(true),
                icon: const Icon(Icons.event_available_outlined),
                label: const OxroText('Book Slots'),
              ),
            ),
            gap8,
          ],
        ),
      );
      if (mounted && go == true) _select(2);
      return;
    }
    final nextBooking = state.nextBookingAfter(now);
    notice(
      context,
      nextBooking == null
          ? 'Your booked slots have ended. Book a new slot to go online.'
          : 'Your next slot opens ${dateLabel(nextBooking.startsAt, 'EEE, d MMM · h:mm a')}.',
    );
  }

  Future<void> _alerts() async {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final notice = await Navigator.of(context).push<RiderNotice>(
      MaterialPageRoute(
        builder: (_) => NotificationsScreen(controller: _controller),
      ),
    );
    if (!mounted || notice == null) return;
    switch (notice.destination) {
      case NoticeDestination.home:
        _select(0);
      case NoticeDestination.activeDelivery:
        await _openDelivery();
      case NoticeDestination.receipt:
        final receipt = _controller.snapshot!.receipts
            .where((item) => item.id == notice.orderId)
            .firstOrNull;
        if (receipt == null) {
          _select(1);
        } else {
          _openReceipt(receipt);
        }
      case NoticeDestination.shifts:
        _select(2);
      case NoticeDestination.earnings:
        _select(3);
      case NoticeDestination.incentives:
        _open(IncentivesScreen(controller: _controller));
    }
  }
}

class _RiderBar extends StatelessWidget {
  const _RiderBar({
    required this.title,
    required this.riderSetup,
    required this.online,
    required this.canToggle,
    required this.onDuty,
    required this.unread,
    required this.onAlerts,
  });
  final String title;
  final RiderSetup riderSetup;
  final bool online;
  final bool canToggle;
  final VoidCallback onDuty;
  final bool unread;
  final VoidCallback onAlerts;

  String _areaLabel(BuildContext context) {
    final district = riderSetup.district.trim();
    return district.isEmpty ? oxroTr(context, 'Select district') : district;
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: SystemUiOverlayStyle.light,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Oxro.navy, Oxro.navyLight]),
        border: Border(bottom: BorderSide(color: Oxro.orange, width: 4)),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580, minHeight: 96),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const BrandLogo(),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 3,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                OxroText(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                Tag(
                                  online ? 'ONLINE' : 'OFFLINE',
                                  tone: online
                                      ? TagTone.green
                                      : TagTone.neutral,
                                ),
                              ],
                            ),
                            gap4,
                            OxroText(
                              '${Oxro.appName} · ${_areaLabel(context)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Oxro.paleBlue,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Semantics(
                        label: 'Online duty',
                        child: Switch(
                          value: online,
                          onChanged: canToggle ? (_) => onDuty() : null,
                          activeTrackColor: Oxro.green,
                          thumbColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? Colors.white
                                : Oxro.paleBlue,
                          ),
                          inactiveTrackColor: Oxro.navyLight,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Rider notifications',
                        onPressed: onAlerts,
                        icon: Badge(
                          isLabelVisible: unread,
                          backgroundColor: Oxro.orange,
                          child: const Icon(
                            Icons.notifications_none,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
