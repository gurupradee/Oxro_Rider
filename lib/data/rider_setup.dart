import 'delivery_zones.dart';

enum RiderSetupStep {
  login,
  language,
  district,
  profile,
  vehicle,
  kyc,
  kit,
  done,
}

enum RiderLanguage {
  english('English', 'English', 'en'),
  tamil('தமிழ்', 'Tamil', 'ta'),
  kannada('ಕನ್ನಡ', 'Kannada', 'kn'),
  hindi('हिन्दी', 'Hindi', 'hi'),
  telugu('తెలుగు', 'Telugu', 'te'),
  malayalam('മലയാളം', 'Malayalam', 'ml');

  const RiderLanguage(this.nativeName, this.label, this.code);
  final String nativeName;
  final String label;
  final String code;
}

enum RiderVehicle {
  bike('Petrol Motorcycle'),
  electric('Electric Vehicle'),
  bicycle('Bicycle');

  const RiderVehicle(this.label);
  final String label;
}

enum KitPlan { weekly, upfront }

const riderKitSizes = {
  'S': 'Chest 36″ · Slim Fit',
  'M': 'Chest 38″ · Regular Fit',
  'L': 'Chest 40″ · Regular Fit',
  'XL': 'Chest 42″ · Comfort Fit',
  'XXL': 'Chest 44″ · Relaxed Fit',
};

const tamilNaduDistricts = [
  'Ariyalur',
  'Chengalpattu',
  'Chennai',
  'Coimbatore',
  'Cuddalore',
  'Dharmapuri',
  'Dindigul',
  'Erode',
  'Kallakurichi',
  'Kancheepuram',
  'Kanniyakumari',
  'Karur',
  'Krishnagiri',
  'Madurai',
  'Mayiladuthurai',
  'Nagapattinam',
  'Namakkal',
  'Nilgiris',
  'Perambalur',
  'Pudukkottai',
  'Ramanathapuram',
  'Ranipet',
  'Salem',
  'Sivaganga',
  'Tenkasi',
  'Thanjavur',
  'Theni',
  'Thoothukudi',
  'Tiruchirappalli',
  'Tirunelveli',
  'Tirupathur',
  'Tiruppur',
  'Tiruvallur',
  'Tiruvannamalai',
  'Tiruvarur',
  'Vellore',
  'Viluppuram',
  'Virudhunagar',
];

class RiderSetup {
  const RiderSetup({
    this.step = RiderSetupStep.login,
    this.phone = '',
    this.supportHistoryPhone,
    this.language = RiderLanguage.english,
    this.district = '',
    this.selectedZoneIds,
    this.name = '',
    this.email = '',
    this.selfie = '',
    this.profilePhoto = '',
    this.vehicle = RiderVehicle.bike,
    this.demoKyc = const {},
    this.kitSize = 'XXL',
    this.plan = KitPlan.weekly,
  });

  static const demoOtp = '1234';
  static const demoSelfie = 'demo-selfie';
  static bool validPhone(String number) => RegExp(r'^\d{10}$').hasMatch(number);

  final RiderSetupStep step;
  final String phone;
  // Keep existing local support history attached to this demo rider.
  final String? supportHistoryPhone;
  String get supportHistoryKey => supportHistoryPhone ?? phone;
  final RiderLanguage language;
  final String district;
  final List<String>? selectedZoneIds;
  List<DeliveryZone> get deliveryZones => resolveDeliveryZones(district, selectedZoneIds);
  final String name;
  final String email;
  final String selfie;
  final String profilePhoto;
  String get avatarPhoto => profilePhoto.isEmpty ? selfie : profilePhoto;
  final RiderVehicle vehicle;
  final Set<String> demoKyc;
  final String kitSize;
  final KitPlan plan;

  bool get complete => step == RiderSetupStep.done;
  String get formattedPhone => '+91 $phone';

  RiderSetup copyWith({
    RiderSetupStep? step,
    String? phone,
    String? supportHistoryPhone,
    RiderLanguage? language,
    String? district,
    List<String>? selectedZoneIds,
    String? name,
    String? email,
    String? selfie,
    String? profilePhoto,
    RiderVehicle? vehicle,
    Set<String>? demoKyc,
    String? kitSize,
    KitPlan? plan,
  }) => RiderSetup(
    step: step ?? this.step,
    phone: phone ?? this.phone,
    supportHistoryPhone: supportHistoryPhone ?? this.supportHistoryPhone,
    language: language ?? this.language,
    district: district ?? this.district,
    selectedZoneIds: selectedZoneIds ?? this.selectedZoneIds,
    name: name ?? this.name,
    email: email ?? this.email,
    selfie: selfie ?? this.selfie,
    profilePhoto: profilePhoto ?? this.profilePhoto,
    vehicle: vehicle ?? this.vehicle,
    demoKyc: demoKyc ?? this.demoKyc,
    kitSize: kitSize ?? this.kitSize,
    plan: plan ?? this.plan,
  );

  factory RiderSetup.fromJson(Map<String, dynamic> data) {
    T readEnum<T extends Enum>(List<T> values, String key, T fallback) =>
        values.where((value) => value.name == data[key]).firstOrNull ??
        fallback;
    return RiderSetup(
      step: readEnum(RiderSetupStep.values, 'step', RiderSetupStep.login),
      phone: data['phone'] as String? ?? '',
      supportHistoryPhone: data['support_history_phone'] as String?,
      language: readEnum(
        RiderLanguage.values,
        'language',
        RiderLanguage.english,
      ),
      district: data['district'] as String? ?? '',
      selectedZoneIds: data['selected_zone_ids'] is List
          ? (data['selected_zone_ids'] as List).whereType<String>().toList()
          : null,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      selfie: data['selfie'] as String? ?? '',
      profilePhoto: data['profile_photo'] as String? ?? '',
      vehicle: readEnum(RiderVehicle.values, 'vehicle', RiderVehicle.bike),
      demoKyc: (data['demo_kyc'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toSet(),
      kitSize: data['kit_size'] as String? ?? 'XXL',
      plan: readEnum(KitPlan.values, 'kit_plan', KitPlan.weekly),
    );
  }

  Map<String, Object> toJson() => {
    'step': step.name,
    'phone': phone,
    if (supportHistoryPhone != null) 'support_history_phone': supportHistoryPhone!,
    'language': language.name,
    'district': district,
    if (selectedZoneIds != null) 'selected_zone_ids': selectedZoneIds!,
    'name': name,
    'email': email,
    'selfie': selfie,
    'profile_photo': profilePhoto,
    'vehicle': vehicle.name,
    'demo_kyc': demoKyc.toList(),
    'kit_size': kitSize,
    'kit_plan': plan.name,
  };
}
