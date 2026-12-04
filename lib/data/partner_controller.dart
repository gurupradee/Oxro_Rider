import 'dart:async';

import 'package:flutter/foundation.dart';

import 'models.dart';
import 'device_readiness.dart';
import 'partner_repository.dart';

// The app-wide battery dialog handles this particular failure.
class _LowBatteryBlocked implements Exception {
  const _LowBatteryBlocked();
}

class PartnerController extends ChangeNotifier {
  PartnerController(this.repository, {DeviceReadinessProbe? deviceProbe})
      : _deviceProbe = deviceProbe ?? const DeviceReadinessProbe() {
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  final PartnerRepository repository;
  final clock = ValueNotifier(DateTime.now());
  late final Timer _ticker;
  PartnerSnapshot? snapshot;
  String? error;
  bool busy = false;
  bool _disposed = false;
  DateTime? _lastCheckedWalletDay;
  final DeviceReadinessProbe _deviceProbe;
  DeviceReadiness? deviceReadiness;
  Future<DeviceReadiness>? _deviceCheck;
  DateTime? _lastDeviceCheck;
  bool _foreground = true;
  int _deviceEpoch = 0;
  LowBatteryNoticeGate _batteryNoticeGate = LowBatteryNoticeGate();
  int lowBatteryNoticeRevision = 0;
  bool get deviceForeground => _foreground;

  void _observeBattery(DeviceReadiness reading, {bool explicitAttempt = false}) {
    if (!_shouldMonitor || !_foreground || _disposed) return;
    if (_batteryNoticeGate.observe(reading, explicitAttempt: explicitAttempt)) {
      lowBatteryNoticeRevision++;
    }
  }

  bool get canReceiveOffers => _foreground && deviceReadiness?.ready == true;
  bool get checkingDevice => _deviceCheck != null;

  List<DeliveryOffer> availableOffers(DateTime now) => canReceiveOffers
      ? snapshot?.visibleOffers(now) ?? const <DeliveryOffer>[]
      : const <DeliveryOffer>[];

  void setDeviceForeground(bool foreground) {
    if (_disposed || _foreground == foreground) return;
    _foreground = foreground;
    _deviceEpoch++;
    _lastDeviceCheck = null;
    deviceReadiness = null; // Never trust a pre-background reading.
    notifyListeners();
    if (foreground && _shouldMonitor) unawaited(checkDevice());
  }

  bool get _shouldMonitor {
    final current = snapshot;
    return current != null && current.signedIn && current.riderSetup.complete;
  }

  Future<DeviceReadiness> checkDevice({bool requestPermission = false}) async {
    // Serialize probes; a user action waits for any passive check and then
    // obtains a fresh sample (and can ask for permission).
    final pending = _deviceCheck;
    if (pending != null) {
      final result = await pending;
      if (!requestPermission) return result;
      if (_disposed) return result;
    }
    final epoch = _deviceEpoch;
    final task = _deviceProbe.read(requestPermission: requestPermission);
    _deviceCheck = task;
    if (!_disposed) notifyListeners();
    try {
      final result = await task;
      if (!_disposed && epoch == _deviceEpoch && _foreground) {
        deviceReadiness = result;
        _lastDeviceCheck = DateTime.now();
        _observeBattery(result);
      }
      return result;
    } finally {
      if (identical(_deviceCheck, task)) _deviceCheck = null;
      if (!_disposed) notifyListeners();
    }
  }

  Future<DeviceReadiness> _checkForegroundDevice({
    bool requestPermission = false,
  }) async {
    const retry = PartnerIssue('Open OXRO and check your device again.');
    if (_disposed || !_foreground) throw retry;
    await checkDevice(requestPermission: requestPermission);
    // A probe started before a trip to device settings may have been discarded.
    if (_foreground && !_disposed && deviceReadiness == null) {
      await checkDevice();
    }
    final reading = deviceReadiness;
    if (_disposed || !_foreground || reading == null) throw retry;
    return reading;
  }

  Future<void> _requireDevice({bool requestPermission = false}) async {
    var result = await _checkForegroundDevice();
    if (!result.lowBattery && result.internet && requestPermission &&
        result.location == LocationReadiness.permissionRequired) {
      result = await _checkForegroundDevice(requestPermission: true);
    }
    if (result.lowBattery) {
      _observeBattery(result, explicitAttempt: true);
      if (!_disposed) notifyListeners();
      throw const _LowBatteryBlocked();
    }
    final problem = result.problems.firstOrNull;
    if (problem != null) throw PartnerIssue(problem);
  }

  Future<PartnerSnapshot> setDuty(bool online, {String? bookingId}) async {
    if (online) await _requireDevice(requestPermission: true);
    return repository.setDuty(online, bookingId: bookingId);
  }

  Future<PartnerSnapshot> respondToOffer(String orderId, {required bool accept}) async {
    if (accept) await _requireDevice();
    return repository.respondToOffer(orderId, accept: accept);
  }

  Future<PartnerSnapshot> refreshOffers() async {
    await _requireDevice();
    return repository.refreshOffers();
  }


  Future<void> load() async {
    await run(repository.load);
  }

  Future<bool> run(Future<PartnerSnapshot> Function() action) async {
    if (busy || _disposed) return false;
    busy = true;
    error = null;
    notifyListeners();
    final actionDay = walletDay(DateTime.now());
    try {
      final next = await action();
      if (_disposed) return false;
      snapshot = next;
      if (!_shouldMonitor) {
        _batteryNoticeGate = LowBatteryNoticeGate();
        deviceReadiness = null;
        _lastDeviceCheck = null;
        _deviceEpoch++;
      }
      if (_foreground && _shouldMonitor && deviceReadiness == null && !checkingDevice) {
        unawaited(checkDevice());
      }
      _lastCheckedWalletDay = actionDay;
      clock.value = DateTime.now();
      return true;
    } on _LowBatteryBlocked {
      // The app-wide dialog is already listening for this event.
    } on PartnerIssue catch (issue) {
      error = issue.message;
    } catch (exception) {
      if (kDebugMode)
        debugPrint('OXRO demo operation failed: ${exception.runtimeType}');
      error = 'Could not save the change. Try again.';
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
    return false;
  }

  void _tick() {
    final now = DateTime.now();
    final dayChanged =
        calendarDay(clock.value) != calendarDay(now) ||
        walletDay(clock.value) != walletDay(now);
    clock.value = now;
    if (dayChanged) notifyListeners();
    if (_foreground && _shouldMonitor && !checkingDevice && !busy &&
        (_lastDeviceCheck == null || now.difference(_lastDeviceCheck!) >= const Duration(seconds: 10))) {
      unawaited(checkDevice());
    }
    final current = snapshot;
    if (current == null || busy) return;
    final closedThrough = current.wallet.closedThrough;
    if (_lastCheckedWalletDay != walletDay(now) || (closedThrough != null && walletWeekStart(now).isAfter(closedThrough))) {
      unawaited(run(repository.refreshWallet));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker.cancel();
    clock.dispose();
    super.dispose();
  }
}
