/// Initial demo catalogue: real town/locality names, NOT verified OXRO coverage.
/// Production should replace this with dispatch's stable IDs and service polygons.
class DeliveryZone {
  const DeliveryZone(this.district, this.name);
  final String district;
  final String name;
  String get id => '$district/$name';
}

const deliveryZoneCatalog = <String, List<String>>{
  'Ariyalur': ['Ariyalur', 'Jayankondam', 'Udayarpalayam', 'Andimadam'],
  'Chengalpattu': ['Chengalpattu', 'Tambaram', 'Pallavaram', 'Madurantakam', 'Mamallapuram', 'Guduvancheri', 'Kelambakkam'],
  'Chennai': ['Anna Nagar', 'T Nagar', 'Adyar', 'Velachery', 'Mylapore', 'Kodambakkam', 'Ambattur', 'Porur', 'Perambur', 'Royapuram', 'Thiruvanmiyur', 'Sholinganallur', 'Thiruvottiyur', 'Guindy', 'Central Chennai'],
  'Coimbatore': ['Coimbatore', 'Gandhipuram', 'RS Puram', 'Peelamedu', 'Saravanampatti', 'Singanallur', 'Pollachi', 'Mettupalayam', 'Sulur', 'Valparai'],
  'Cuddalore': ['Cuddalore', 'Chidambaram', 'Panruti', 'Virudhachalam', 'Neyveli', 'Bhuvanagiri', 'Parangipettai'],
  'Dharmapuri': ['Dharmapuri', 'Harur', 'Palacode', 'Pennagaram', 'Pappireddipatti'],
  'Dindigul': ['Dindigul', 'Palani', 'Oddanchatram', 'Kodaikanal', 'Batlagundu', 'Nilakottai'],
  'Erode': ['Erode', 'Bhavani', 'Gobichettipalayam', 'Sathyamangalam', 'Perundurai', 'Anthiyur', 'Chennimalai'],
  'Kallakurichi': ['Kallakurichi', 'Ulundurpet', 'Tirukkoilur', 'Sankarapuram', 'Chinnasalem'],
  'Kancheepuram': ['Kancheepuram', 'Sriperumbudur', 'Kundrathur', 'Walajabad', 'Uthiramerur', 'Mangadu'],
  'Kanniyakumari': ['Nagercoil', 'Kanniyakumari', 'Colachel', 'Padmanabhapuram', 'Marthandam', 'Kuzhithurai'],
  'Karur': ['Karur', 'Kulithalai', 'Aravakurichi', 'Pallapatti', 'Krishnarayapuram'],
  'Krishnagiri': ['Krishnagiri', 'Hosur', 'Bargur', 'Uthangarai', 'Denkanikottai', 'Kaveripattinam'],
  'Madurai': ['Madurai', 'Anna Nagar', 'KK Nagar', 'Thirupparankundram', 'Melur', 'Usilampatti', 'Tirumangalam', 'Vadipatti'],
  'Mayiladuthurai': ['Mayiladuthurai', 'Sirkazhi', 'Tharangambadi', 'Kuthalam', 'Manalmedu'],
  'Nagapattinam': ['Nagapattinam', 'Velankanni', 'Vedaranyam', 'Kilvelur', 'Thittacheri'],
  'Namakkal': ['Namakkal', 'Rasipuram', 'Tiruchengode', 'Kumarapalayam', 'Pallipalayam', 'Paramathi Velur', 'Mohanur', 'Senthamangalam', 'Erumaipatti', 'Mallasamudram'],
  'Nilgiris': ['Ooty', 'Coonoor', 'Gudalur', 'Kotagiri', 'Wellington', 'Pandalur'],
  'Perambalur': ['Perambalur', 'Arumbavur', 'Kurumbalur', 'Labbaikudikadu', 'Poolambadi'],
  'Pudukkottai': ['Pudukkottai', 'Aranthangi', 'Alangudi', 'Illuppur', 'Keeranur', 'Viralimalai'],
  'Ramanathapuram': ['Ramanathapuram', 'Paramakudi', 'Rameswaram', 'Kilakarai', 'Kamuthi', 'Mudukulathur'],
  'Ranipet': ['Ranipet', 'Arcot', 'Arakkonam', 'Walajapet', 'Sholinghur', 'Melvisharam'],
  'Salem': ['Salem', 'Five Roads', 'Ammapet', 'Suramangalam', 'Attur', 'Mettur', 'Edappadi', 'Omalur', 'Yercaud', 'Sankari'],
  'Sivaganga': ['Sivaganga', 'Karaikudi', 'Devakottai', 'Manamadurai', 'Tirupathur', 'Ilayangudi'],
  'Tenkasi': ['Tenkasi', 'Sankarankovil', 'Kadayanallur', 'Puliyangudi', 'Shenkottai', 'Alangulam', 'Surandai'],
  'Thanjavur': ['Thanjavur', 'Kumbakonam', 'Pattukkottai', 'Orathanadu', 'Papanasam', 'Peravurani'],
  'Theni': ['Theni', 'Bodinayakanur', 'Periyakulam', 'Cumbum', 'Chinnamanur', 'Uthamapalayam', 'Andipatti'],
  'Thoothukudi': ['Thoothukudi', 'Kovilpatti', 'Tiruchendur', 'Kayalpattinam', 'Srivaikuntam', 'Sathankulam'],
  'Tiruchirappalli': ['Tiruchirappalli', 'Srirangam', 'Thillai Nagar', 'KK Nagar', 'Manapparai', 'Thuraiyur', 'Musiri', 'Lalgudi', 'Thuvakudi'],
  'Tirunelveli': ['Tirunelveli', 'Palayamkottai', 'Ambasamudram', 'Vikramasingapuram', 'Nanguneri', 'Valliyur'],
  'Tirupathur': ['Tirupathur', 'Ambur', 'Vaniyambadi', 'Jolarpet', 'Natrampalli'],
  'Tiruppur': ['Tiruppur', 'Avinashi', 'Palladam', 'Dharapuram', 'Udumalaipettai', 'Kangeyam', 'Vellakoil'],
  'Tiruvallur': ['Tiruvallur', 'Avadi', 'Poonamallee', 'Tiruttani', 'Ponneri', 'Gummidipoondi', 'Minjur'],
  'Tiruvannamalai': ['Tiruvannamalai', 'Arani', 'Cheyyar', 'Vandavasi', 'Polur', 'Chengam'],
  'Tiruvarur': ['Tiruvarur', 'Mannargudi', 'Thiruthuraipoondi', 'Koothanallur', 'Nannilam', 'Muthupet'],
  'Vellore': ['Vellore', 'Katpadi', 'Bagayam', 'Gudiyatham', 'Pernambut', 'Anaicut'],
  'Viluppuram': ['Viluppuram', 'Tindivanam', 'Gingee', 'Vikravandi', 'Vanur', 'Marakkanam'],
  'Virudhunagar': ['Virudhunagar', 'Sivakasi', 'Rajapalayam', 'Srivilliputhur', 'Aruppukkottai', 'Sattur', 'Kariapatti'],
};

final allDeliveryZones = List<DeliveryZone>.unmodifiable([
  for (final district in deliveryZoneCatalog.entries)
    for (final town in district.value) DeliveryZone(district.key, town),
]);
final deliveryZonesById = Map<String, DeliveryZone>.unmodifiable({
  for (final zone in allDeliveryZones) zone.id: zone,
});

/// Null denotes an older profile with no explicit selection. Empty is a saved
/// choice and must not silently restore the original district on restart.
List<DeliveryZone> resolveDeliveryZones(String district, List<String>? ids) {
  if (ids != null) {
    return [for (final id in ids.toSet()) if (deliveryZonesById[id] case final zone?) zone];
  }
  final towns = deliveryZoneCatalog[district];
  if (towns == null || towns.isEmpty) return [];
  // Legacy Chennai/Kanniyakumari/Nilgiris profiles are not specific enough to
  // infer a locality. Let the rider choose instead of guessing.
  if (!towns.contains(district)) return [];
  return [DeliveryZone(district, district)];
}

String deliveryZoneSummary(List<DeliveryZone> zones) {
  if (zones.isEmpty) return 'Choose your delivery zones';
  final first = zones.first;
  return zones.length == 1
      ? (first.name == first.district ? '${first.name}, Tamil Nadu' : '${first.name} · ${first.district}')
      : '${first.name} + ${zones.length - 1} more zones';
}

String _searchKey(String value) => value.toLowerCase().replaceAll(RegExp(r'[\s._-]+'), '');
const _searchAliases = <String, String>{
  'Tiruchirappalli': 'Trichy Trichi Tiruchi',
  'Viluppuram': 'Villupuram',
  'Kanniyakumari': 'Kanyakumari',
  'Kancheepuram': 'Kanchipuram',
  'Nilgiris': 'The Nilgiris Ootacamund',
  'Thoothukudi': 'Tuticorin',
  'Tiruvallur': 'Thiruvallur',
  'Tiruvannamalai': 'Thiruvannamalai',
  'Tirupathur': 'Tirupattur Thirupathur',
  'Coimbatore': 'Kovai',
  'Chennai': 'Madras',
};

bool deliveryZoneMatches(DeliveryZone zone, String query) {
  final haystack = _searchKey('${zone.name} ${zone.district} ${_searchAliases[zone.district] ?? ''}');
  return query.trim().split(RegExp(r'\s+')).every((word) => haystack.contains(_searchKey(word)));
}
