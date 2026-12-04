import 'api_client.dart';
import 'demo_catalog.dart';
import 'models.dart';
import 'partner_repository.dart';
import 'server_snapshot.dart';

/// Express-backed implementation of [PartnerRepository].
///
/// Every mutation returns the server's authoritative snapshot, which is
/// decoded with the same models used by the offline demo repository.
class HttpPartnerRepository implements PartnerRepository {
  HttpPartnerRepository({
    required String baseUrl,
    ApiClient? apiClient,
    DateTime Function()? clock,
    CityTier cityTier = demoCityTier,
  })  : _api = apiClient ?? ApiClient(baseUrl),
        _clock = clock ?? DateTime.now,
        _cityTier = cityTier;

  final ApiClient _api;
  final DateTime Function() _clock;
  final CityTier _cityTier;

  Future<PartnerSnapshot> _call(
    String method,
    String path, {
    Object? body,
  }) async {
    final decoded = await _api.request(method, path, body: body);
    final data = decoded['snapshot'] as Map<String, dynamic>?;
    if (data == null) {
      throw const PartnerIssue('The server did not return a session snapshot.');
    }
    return decodeSnapshot(data, clock: _clock, cityTier: _cityTier);
  }

  @override
  Future<PartnerSnapshot> load() => _call('GET', '/rider/session');

  @override
  Future<PartnerSnapshot> setSignedIn(bool value) =>
      _call('POST', '/auth/session', body: {'signedIn': value});

  @override
  Future<PartnerSnapshot> verifyDemoLogin(String phone, String otp) =>
      _call('POST', '/auth/otp/verify', body: {'phone': phone, 'otp': otp});

  @override
  Future<PartnerSnapshot> openDemoGuestSession() =>
      _call('POST', '/auth/guest');

  @override
  Future<PartnerSnapshot> openDemoEmailSession(String email,
          {required bool register}) =>
      _call('POST', '/auth/email', body: {'email': email, 'register': register});

  @override
  Future<PartnerSnapshot> skipDemoRiderSetup() =>
      _call('POST', '/rider/setup/skip');

  @override
  Future<PartnerSnapshot> saveRiderSetup(RiderSetup setup) =>
      _call('PUT', '/rider/setup', body: {'setup': setup.toJson()});

  @override
  Future<PartnerSnapshot> updateDeliveryZones(List<String> zoneIds) =>
      _call('PUT', '/rider/zones', body: {'zoneIds': zoneIds});

  @override
  Future<PartnerSnapshot> updateRiderLanguage(RiderLanguage language) =>
      _call('PATCH', '/rider/preferences',
          body: {'language': language.code});

  @override
  Future<PartnerSnapshot> setDuty(bool online, {String? bookingId}) => _call(
        'POST',
        '/duty',
        body: {
          'online': online,
          if (bookingId != null) 'bookingId': bookingId,
        },
      );

  @override
  Future<PartnerSnapshot> updateProfile(
    String name,
    String selfie, {
    String? email,
    String? phone,
  }) =>
      _call('PATCH', '/rider/profile', body: {
        'name': name,
        'selfie': selfie,
        if (email != null) 'email': email,
        if (phone != null) 'phone': phone,
      });

  @override
  Future<PartnerSnapshot> bookSlots(String day, List<String> slotIds) =>
      _call('POST', '/shifts/bookings', body: {'day': day, 'slotIds': slotIds});

  @override
  Future<PartnerSnapshot> setBooking(String day, String slotId, bool booked) =>
      _call('PUT', '/shifts/bookings/$day/$slotId', body: {'booked': booked});

  @override
  Future<PartnerSnapshot> refreshOffers() =>
      _call('POST', '/offers/refresh');

  @override
  Future<PartnerSnapshot> respondToOffer(
    String orderId, {
    required bool accept,
  }) =>
      _call('POST', '/offers/$orderId/respond', body: {'accept': accept});

  @override
  Future<PartnerSnapshot> advanceDelivery(
    String orderId,
    DeliveryStage expectedStage,
  ) =>
      _call('POST', '/deliveries/$orderId/advance',
          body: {'expectedStage': expectedStage.name});

  @override
  Future<PartnerSnapshot> sendDeliveryMessage(
    String orderId,
    DeliveryChatRecipient recipient,
    String text,
  ) =>
      _call('POST', '/deliveries/$orderId/messages', body: {
        'recipient': recipient.name,
        'text': text,
      });

  @override
  Future<PartnerSnapshot> submitDeliverySupportRequest(
    String orderId,
    DeliveryStage stage,
    DeliverySupportIssue issue, {
    String note = '',
    int? waitMinutes,
  }) =>
      _call('POST', '/deliveries/$orderId/support-requests', body: {
        'stage': stage.name,
        'issue': issue.name,
        'note': note,
        if (waitMinutes != null) 'waitMinutes': waitMinutes,
      });

  @override
  Future<PartnerSnapshot> reportCustomerUnavailable(
    String orderId,
    DeliveryStage stage,
    DeliverySupportIssue issue, {
    String note = '',
  }) =>
      _call('POST', '/deliveries/$orderId/customer-unavailable', body: {
        'stage': stage.name,
        'issue': issue.name,
        'note': note,
      });

  @override
  Future<PartnerSnapshot> resolveCustomerWait(
    String orderId,
    DeliveryStage stage,
  ) =>
      _call('POST', '/deliveries/$orderId/customer-wait/resolve',
          body: {'stage': stage.name});

  @override
  Future<PartnerSnapshot> cancelOrReturnDelivery(
    String orderId,
    DeliveryStage stage,
    String reason, {
    String note = '',
  }) =>
      _call('POST', '/deliveries/$orderId/cancel-or-return', body: {
        'stage': stage.name,
        'reason': reason,
        'note': note,
      });

  @override
  Future<PartnerSnapshot> confirmRestaurantReturn(String orderId) =>
      _call('POST', '/deliveries/$orderId/return/confirm');

  @override
  Future<PartnerSnapshot> verifyDelivery(String orderId, String pin) =>
      _call('POST', '/deliveries/$orderId/verify', body: {'pin': pin});

  @override
  Future<PartnerSnapshot> confirmPayment(
    String orderId,
    PaymentMode mode, {
    int? collectedAmount,
  }) =>
      _call('POST', '/deliveries/$orderId/payment', body: {
        'mode': mode.name,
        if (collectedAmount != null) 'collectedAmount': collectedAmount,
      });

  @override
  Future<PartnerSnapshot> completeDelivery(String orderId) =>
      _call('POST', '/deliveries/$orderId/complete');

  @override
  Future<PartnerSnapshot> claimLunchBonus() =>
      _call('POST', '/incentives/claim');

  @override
  Future<PartnerSnapshot> refreshWallet() => _call('GET', '/wallet');

  @override
  Future<PartnerSnapshot> recordDemoCashDeposit(int amount, String reference) =>
      _call('POST', '/wallet/cod-deposits',
          body: {'amount': amount, 'reference': reference});

  @override
  Future<PartnerSnapshot> closeDemoWalletCycle() =>
      _call('POST', '/wallet/close-cycle');

  @override
  Future<PartnerSnapshot> updateDemoPayout(
    String settlementId,
    PayoutStatus status,
  ) =>
      _call('PATCH', '/wallet/settlements/$settlementId',
          body: {'status': status.name});

  @override
  Future<PartnerSnapshot> requestBankChange(
    PayoutAccount account,
    String reason,
  ) =>
      _call('POST', '/rider/bank-change-requests', body: {
        'account': account.toJson(),
        'reason': reason,
      });

  @override
  Future<PartnerSnapshot> withdrawBankChange(String requestId) =>
      _call('DELETE', '/rider/bank-change-requests/$requestId');

  @override
  Future<PartnerSnapshot> submitInsuranceDemo() =>
      _call('POST', '/rider/documents/insurance');

  @override
  Future<PartnerSnapshot> updateEmergencyContact(String name, String phone) =>
      _call('PUT', '/rider/emergency-contact', body: {'name': name, 'phone': phone});

  @override
  Future<PartnerSnapshot> updatePreferences({bool? nightMode}) => _call(
        'PATCH',
        '/rider/preferences',
        body: {if (nightMode != null) 'nightMode': nightMode},
      );

  @override
  Future<PartnerSnapshot> markNotificationsRead(Set<String> ids) =>
      _call('POST', '/notifications/read', body: {'ids': ids.toList()});

  Future<void> signOut() => _api.clearToken();
}
