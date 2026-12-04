import 'models.dart';

/// Widgets use this contract through PartnerController. A production adapter
/// can return the same models from Supabase Auth, Postgres, Storage and RPCs.
abstract interface class PartnerRepository {
  Future<PartnerSnapshot> load();
  Future<PartnerSnapshot> setSignedIn(bool value);
  Future<PartnerSnapshot> verifyDemoLogin(String phone, String otp);
  /// Opens the local preview only; never an authenticated production session.
  Future<PartnerSnapshot> openDemoGuestSession();
  Future<PartnerSnapshot> openDemoEmailSession(String email, {required bool register});
  Future<PartnerSnapshot> skipDemoRiderSetup();
  Future<PartnerSnapshot> saveRiderSetup(RiderSetup setup);
  Future<PartnerSnapshot> updateDeliveryZones(List<String> zoneIds);
  Future<PartnerSnapshot> updateRiderLanguage(RiderLanguage language);
  Future<PartnerSnapshot> setDuty(bool online, {String? bookingId});
  Future<PartnerSnapshot> updateProfile(String name, String selfie, {String? email, String? phone});
  Future<PartnerSnapshot> bookSlots(String day, List<String> slotIds);
  Future<PartnerSnapshot> setBooking(String day, String slotId, bool booked);
  Future<PartnerSnapshot> refreshOffers();
  Future<PartnerSnapshot> respondToOffer(
    String orderId, {
    required bool accept,
  });
  Future<PartnerSnapshot> advanceDelivery(
    String orderId,
    DeliveryStage expectedStage,
  );
  Future<PartnerSnapshot> sendDeliveryMessage(
    String orderId,
    DeliveryChatRecipient recipient,
    String text,
  );
  Future<PartnerSnapshot> submitDeliverySupportRequest(
    String orderId,
    DeliveryStage stage,
    DeliverySupportIssue issue, {
    String note = '',
    int? waitMinutes,
  });
  Future<PartnerSnapshot> reportCustomerUnavailable(String orderId, DeliveryStage stage, DeliverySupportIssue issue, {String note = ''});
  Future<PartnerSnapshot> resolveCustomerWait(String orderId, DeliveryStage stage);
  Future<PartnerSnapshot> cancelOrReturnDelivery(String orderId, DeliveryStage stage, String reason, {String note = ''});
  Future<PartnerSnapshot> confirmRestaurantReturn(String orderId);
  Future<PartnerSnapshot> verifyDelivery(String orderId, String pin);
  Future<PartnerSnapshot> confirmPayment(
    String orderId, PaymentMode mode, {int? collectedAmount});
  Future<PartnerSnapshot> completeDelivery(String orderId);
  Future<PartnerSnapshot> claimLunchBonus();
  Future<PartnerSnapshot> refreshWallet();
  Future<PartnerSnapshot> recordDemoCashDeposit(int amount, String reference);
  Future<PartnerSnapshot> closeDemoWalletCycle();
  Future<PartnerSnapshot> updateDemoPayout(
    String settlementId,
    PayoutStatus status,
  );
  Future<PartnerSnapshot> requestBankChange(PayoutAccount account, String reason);
  Future<PartnerSnapshot> withdrawBankChange(String requestId);
  Future<PartnerSnapshot> submitInsuranceDemo();
  Future<PartnerSnapshot> updateEmergencyContact(String name, String phone);
  Future<PartnerSnapshot> updatePreferences({bool? nightMode});
  Future<PartnerSnapshot> markNotificationsRead(Set<String> ids);
}
