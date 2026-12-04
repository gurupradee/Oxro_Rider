import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:oxro_partner/data/demo_partner_repository.dart';
import 'package:oxro_partner/data/models.dart';

// Only the two preference operations used by the demo repository are needed.
class _MemoryPreferences implements SharedPreferencesAsync {
  final Map<String, String> values = {};
  @override
  Future<String?> getString(String key) async => values[key];
  @override
  Future<void> setString(String key, String value) async { values[key] = value; }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const requested = PayoutAccount(bank: 'Sample Bank', lastFour: '4321',
    ifsc: 'TEST0001234', upi: '', holder: 'Sample Rider');
  test('Only review approval activates new payout account; history persists', () async {
    final prefs = _MemoryPreferences();
    final repo = DemoPartnerRepository(preferences: prefs);
    await repo.load();
    final initial = await repo.setSignedIn(true);
    final old = initial.account.label;
    final pending = await repo.requestBankChange(requested, 'New sample payout account');
    final first = pending.bankChangeRequests.first;
    expect(pending.account.label, old);
    expect(first.status, BankChangeStatus.pending);
    await expectLater(repo.requestBankChange(requested, 'Duplicate sample request'), throwsA(isA<PartnerIssue>()));

    final reopened = DemoPartnerRepository(preferences: prefs);
    final loaded = await reopened.load();
    expect(loaded.account.label, old);
    expect(loaded.bankChangeRequests.first.id, first.id);
    final rejected = await reopened.reviewDemoBankChange(first.id, approved: false, note: 'Sample review rejected');
    expect(rejected.account.label, old);
    expect(rejected.bankChangeRequests.first.status, BankChangeStatus.rejected);
    await expectLater(reopened.reviewDemoBankChange(first.id, approved: true), throwsA(isA<PartnerIssue>()));

    final second = await reopened.requestBankChange(requested, 'Another sample request');
    final withdrawn = await reopened.withdrawBankChange(second.bankChangeRequests.first.id);
    expect(withdrawn.account.label, old);
    expect(withdrawn.bankChangeRequests.first.status, BankChangeStatus.withdrawn);
    await expectLater(reopened.reviewDemoBankChange(second.bankChangeRequests.first.id, approved: true), throwsA(isA<PartnerIssue>()));

    final third = await reopened.requestBankChange(requested, 'Final sample request');
    final approved = await reopened.reviewDemoBankChange(third.bankChangeRequests.first.id, approved: true);
    expect(approved.account.label, requested.label);
    expect(approved.bankChangeRequests.first.status, BankChangeStatus.approved);
    final persisted = await DemoPartnerRepository(preferences: prefs).load();
    expect(persisted.account.label, requested.label);
    expect(persisted.bankChangeRequests.length, 3);
  });
}
