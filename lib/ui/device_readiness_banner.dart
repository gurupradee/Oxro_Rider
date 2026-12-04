import 'dart:async';

import 'package:flutter/material.dart';
import 'oxro_localization.dart';

import '../data/device_readiness.dart';
import '../data/partner_controller.dart';

/// Invisible listener. Returns the Navigator unchanged, with no banner,
/// SafeArea modification, extra card, or permanent layout space.
class DeviceReadinessMonitor extends StatefulWidget {
  const DeviceReadinessMonitor({super.key, required this.controller,
    required this.navigatorKey, required this.child});

  final PartnerController controller;
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  State<DeviceReadinessMonitor> createState() => _DeviceReadinessMonitorState();
}

class _DeviceReadinessMonitorState extends State<DeviceReadinessMonitor> {
  int _handledRevision = 0;
  bool _scheduled = false;
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_schedule);
    _schedule();
  }

  @override
  void didUpdateWidget(covariant DeviceReadinessMonitor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_schedule);
      _handledRevision = 0;
      widget.controller.addListener(_schedule);
    }
    _schedule();
  }

  void _schedule() {
    if (!mounted || _scheduled || _dialogOpen ||
        widget.controller.lowBatteryNoticeRevision == _handledRevision) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) unawaited(_showIfNeeded());
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _showIfNeeded() async {
    final controller = widget.controller;
    if (_dialogOpen || !controller.deviceForeground ||
        controller.lowBatteryNoticeRevision == _handledRevision) return;
    final reading = controller.deviceReadiness;
    if (reading == null) return; // Wait for a fresh foreground reading.
    final percent = reading.batteryPercent;
    if (controller.snapshot?.signedIn != true ||
        controller.snapshot?.riderSetup.complete != true || percent == null ||
        percent >= minimumDutyBattery) {
      _handledRevision = controller.lowBatteryNoticeRevision;
      return;
    }
    final overlay = widget.navigatorKey.currentState?.overlay;
    if (overlay == null || !overlay.mounted) return;
    _handledRevision = controller.lowBatteryNoticeRevision;
    _dialogOpen = true;
    try {
      await showDialog<void>(
        context: overlay.context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.battery_alert_rounded, size: 44, color: Color(0xffe56b19)),
          title: const OxroText('Low battery', textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w800)),
          content: OxroText('Your phone battery is at $percent%. Charge to at least '
            '$minimumDutyBattery% to go online or receive new orders.',
            textAlign: TextAlign.center),
          actions: [
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const OxroText('OK'),
            )),
          ],
        ),
      );
    } finally {
      _dialogOpen = false;
      // Coalesce duplicate events produced by the same blocked action.
      _handledRevision = controller.lowBatteryNoticeRevision;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_schedule);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
