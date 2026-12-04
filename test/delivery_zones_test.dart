import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:oxro_partner/data/delivery_zones.dart';
import 'package:oxro_partner/data/demo_partner_repository.dart';
import 'package:oxro_partner/data/models.dart';

class _MemoryPreferences implements SharedPreferencesAsync {
  final values = <String, String>{};
  @override
  Future<String?> getString(String key) async => values[key];
  @override
  Future<void> setString(String key, String value) async { values[key] = value; }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('All onboarding districts have selectable demo zones and unique IDs', () {
    expect(deliveryZoneCatalog.keys.toSet(), tamilNaduDistricts.toSet());
    expect(allDeliveryZones.length, deliveryZonesById.length);
    expect(allDeliveryZones.where((z) => deliveryZoneMatches(z, 'rasipuram')).single.id, 'Namakkal/Rasipuram');
    expect(allDeliveryZones.where((z) => deliveryZoneMatches(z, 'Trichy')).every((z) => z.district == 'Tiruchirappalli'), isTrue);
    expect(deliveryZoneMatches(deliveryZonesById['Chennai/T Nagar']!, 't nagar chennai'), isTrue);
    expect(deliveryZoneMatches(deliveryZonesById['Namakkal/Namakkal']!, 'சேலம்'), isFalse);
  });

  test('Legacy profile and explicitly cleared selection remain distinct', () {
    final legacy = RiderSetup.fromJson({'district': 'Namakkal'});
    expect(legacy.deliveryZones.single.id, 'Namakkal/Namakkal');
    final cleared = RiderSetup.fromJson(Map<String, dynamic>.from(legacy.copyWith(selectedZoneIds: []).toJson()));
    expect(cleared.deliveryZones, isEmpty);
    expect(cleared.copyWith(name: 'Rider').deliveryZones, isEmpty);
  });

  test('Selections persist, deduplicate, validate and control demo offers', () async {
    final prefs = _MemoryPreferences();
    final now = DateTime(2026, 11, 27, 8);
    final repo = DemoPartnerRepository(preferences: prefs, clock: () => now);
    await repo.load();
    await repo.skipDemoRiderSetup();
    final selected = await repo.updateDeliveryZones(['Namakkal/Rasipuram', 'Salem/Salem', 'Salem/Salem']);
    expect(selected.riderSetup.deliveryZones.map((z) => z.id), ['Namakkal/Rasipuram', 'Salem/Salem']);
    await expectLater(repo.updateDeliveryZones(['Unknown']), throwsA(isA<PartnerIssue>()));
    final reopened = DemoPartnerRepository(preferences: prefs, clock: () => now);
    final loaded = await reopened.load();
    expect(loaded.riderSetup.deliveryZones.length, 2);
    await reopened.bookSlots(dayKey(now), ['breakfast-v2']);
    final online = await reopened.setDuty(true);
    expect(online.offers, isEmpty);
    await expectLater(reopened.updateDeliveryZones(['Namakkal/Namakkal']), throwsA(isA<PartnerIssue>()));
    await reopened.setDuty(false);
    await reopened.updateDeliveryZones(['Namakkal/Namakkal']);
    final demoOnline = await reopened.setDuty(true);
    expect(demoOnline.offers, isNotEmpty);
    await reopened.setDuty(false);
    await reopened.updateDeliveryZones([]);
    await expectLater(reopened.setDuty(true), throwsA(isA<PartnerIssue>()));
    final cleared = await DemoPartnerRepository(preferences: prefs, clock: () => now).load();
    expect(cleared.riderSetup.deliveryZones, isEmpty);
  });
}
