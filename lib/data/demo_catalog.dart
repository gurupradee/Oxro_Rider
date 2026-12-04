import 'models.dart';

const demoRider = 'Arjun Kumar';
const demoZone = 'Namakkal';
// Explicit test configuration only; not an official classification of Namakkal.
// Production dispatch must provide the actual service-zone tier for each order.
const demoCityTier = CityTier.tier1;
const demoRiderId = 'ZR-88412';
const demoPhone = '+91 98450 21904';
const demoReferralCode = 'OXRO-ARJUN10';
const demoReferralLink = 'https://example.com/oxro/join?ref=$demoReferralCode';

const demoChatReplies = {
  DeliveryChatRecipient.restaurant: {
    'Is the order ready?': 'We’ll check with the kitchen and let you know.',
    'I’m at the pickup counter.': 'Please show your pickup ID to our staff.',
    'Where should I pick up?': 'Please follow the pickup directions above.',
  },
  DeliveryChatRecipient.customer: {
    'I’m on my way.': 'Thanks for the update.',
    'I’ve reached your location.':
        'Thanks. Please check my delivery instructions before handing over the order.',
    'Can you share a landmark?':
        'Please check the delivery address and note for the closest landmark.',
  },
};

const demoBank = PayoutAccount(
  bank: 'HDFC',
  lastFour: '4829',
  ifsc: 'HDFC0001204',
  upi: 'arjunkumar@okhdfc',
  holder: demoRider,
);

// Keep historical IDs so existing bookings retain their original timing.
const legacyShiftSlots = [
  ShiftSlot('morning', 'Morning Breakfast', 7, 0, 3),
  ShiftSlot('lunch', 'Lunch Peak', 11, 0, 4, 15),
  ShiftSlot('evening', 'Evening Snacks', 15, 0, 6),
  ShiftSlot('dinner', 'Dinner Peak', 19, 0, 4, 25),
  ShiftSlot('latenight', 'Late Night', 23, 0, 4, 30),
];
const shiftSlots = [
  ShiftSlot('breakfast-v2', 'Breakfast', 7, 0, 3),
  ShiftSlot('lunch-v2', 'Lunch', 11, 0, 4, 15),
  ShiftSlot('lunch-12-v2', 'Lunch', 12, 0, 4, 15, Duration(hours: 2)),
  ShiftSlot('lunch-14-v2', 'Lunch', 14, 0, 4, 0, Duration(hours: 1)),
  ShiftSlot('snacks-v2', 'Snacks', 15, 0, 6, 0, Duration(hours: 3)),
  ShiftSlot('dinner-v2', 'Dinner', 18, 0, 4, 25, Duration(hours: 5)),
  ShiftSlot('night-v2', 'Late Night', 23, 0, 4, 30),
];

// Demo pickup and drop pins use public landmarks in Namakkal.
const _oldBusStand = GeoPoint(11.22007, 78.16804);
const _newBusStand = GeoPoint(11.25664, 78.17126);
const _mohanurRoad = GeoPoint(11.21631, 78.16796);
const _anjaneyarTemple = GeoPoint(11.22222, 78.16250);

// These fixture amounts also restore orders accepted before quotes were saved.
const _legacyDemoOrders = [
  DeliveryOrder(
    id: 'ZMT-4821',
    pickupCode: '4821',
    demoCustomerPin: '4821',
    restaurant: 'OXRO Demo Kitchen · Old Bus Stand',
    pickupAddress:
        'Old Bus Stand, Tiruchengode Road, Namakkal, Tamil Nadu, India',
    dropAddress: 'New Bus Stand, Mudalaipatti, Namakkal, Tamil Nadu, India',
    pickupPoint: _oldBusStand,
    dropPoint: _newBusStand,
    customer: 'Rohan Sharma',
    customerPhone: '+91 00000 04821',
    rating: '4.6',
    pickupKm: 1.2,
    totalKm: 2.4,
    pickupMinutes: 4,
    dropMinutes: 6,
    payout: 84,
    surge: 25,
    image: 'biryani',
    restaurantImage: 'restaurant_kitchen',
    deliveryInstructions: [
      DeliveryInstruction.leaveAtDoor,
      DeliveryInstruction.dontRingBell,
      DeliveryInstruction.avoidCalling,
    ],
    deliveryNote: 'Second floor. Use the stairs next to the blue main gate.',
    customerMessages: [
      'The gate is open. Please take the stairs on the left.',
      'I’ll be near the door when you arrive.',
    ],
    restaurantMessages: [
      'Please use the pickup counter next to the entrance.',
      'Show your pickup ID to the staff at the counter.',
    ],
    items: [
      MenuItem(
        2,
        'Chicken Boneless Biryani',
        'Medium spice · Raita included',
        580,
        'biryani',
      ),
      MenuItem(1, 'Paneer 65', 'Crispy starter · Mint chutney', 240, 'paneer'),
    ],
  ),
  DeliveryOrder(
    id: 'ZMT-4829',
    pickupCode: '4829',
    demoCustomerPin: '4829',
    restaurant: 'OXRO Demo Meals · Mohanur Road',
    pickupAddress: 'Mohanur Road, Namakkal, Tamil Nadu, India',
    dropAddress: 'Namakkal Anjaneyar Temple, Namakkal, Tamil Nadu, India',
    pickupPoint: _mohanurRoad,
    dropPoint: _anjaneyarTemple,
    customer: 'Ananya Rao',
    customerPhone: '+91 00000 04829',
    rating: '4.8',
    pickupKm: 0.9,
    totalKm: 2.8,
    pickupMinutes: 3,
    dropMinutes: 8,
    payout: 96,
    surge: 30,
    image: 'burger',
    restaurantImage: 'restaurant_meals',
    deliveryInstructions: [
      DeliveryInstruction.leaveWithGuard,
      DeliveryInstruction.bewareOfDog,
    ],
    deliveryNote: 'Ask the guard at the main entrance for the reception desk.',
    restaurantMessages: ['Pickup is at the takeaway window on Mohanur Road.'],
    items: [
      MenuItem(1, 'Classic Chicken Burger', 'With fries', 310, 'burger'),
      MenuItem(1, 'Chocolate Shake', 'Regular size', 175, 'burger'),
    ],
  ),
  DeliveryOrder(
    id: 'ZMT-4834',
    pickupCode: '4834',
    demoCustomerPin: '4834',
    restaurant: 'OXRO Demo Biryani · Old Bus Stand',
    pickupAddress:
        'Old Bus Stand, Tiruchengode Road, Namakkal, Tamil Nadu, India',
    dropAddress: 'Namakkal Anjaneyar Temple, Namakkal, Tamil Nadu, India',
    pickupPoint: _oldBusStand,
    dropPoint: _anjaneyarTemple,
    customer: 'Vikram N.',
    customerPhone: '+91 00000 04834',
    rating: '4.5',
    pickupKm: 1.5,
    totalKm: 2.1,
    pickupMinutes: 5,
    dropMinutes: 4,
    payout: 78,
    surge: 20,
    image: 'biryani',
    restaurantImage: 'restaurant_biryani',
    prepaid: false,
    deliveryInstructions: [DeliveryInstruction.callOnArrival],
    deliveryNote: 'Meet me near the main gate facing the road.',
    customerMessages: ['I’m by the main gate. Please call when you arrive.'],
    restaurantMessages: [
      'The order has two bags. Please collect both from the pickup counter.',
    ],
    items: [
      MenuItem(2, 'Andhra Meal', 'Rice, dal and sides', 300, 'biryani'),
      MenuItem(2, 'Paneer 65', 'Starter portions', 120, 'paneer'),
    ],
  ),
];

const _demoPayExtras = [
  (incentive: OrderIncentive.peak, tip: 20),
  (incentive: OrderIncentive.rain, tip: 10),
  (incentive: OrderIncentive.lateNight, tip: 0),
];

List<DeliveryOrder> demoOrdersForTier(CityTier tier) => List<DeliveryOrder>.unmodifiable([
  for (final (index, order) in _legacyDemoOrders.indexed)
    if (tier.allowsDistance(order.dropDistanceMeters))
      order.copyWith(
        riderPay: OrderPay.quote(
          distanceMeters: order.dropDistanceMeters,
          cityTier: tier,
          incentive: _demoPayExtras[index].incentive,
          tip: _demoPayExtras[index].tip,
        ),
      ),
]);

final demoOrders = demoOrdersForTier(demoCityTier);

// Replay rounds keep distinct order IDs and receipts.
DeliveryOrder _orderForRound(DeliveryOrder template, int round) {
  if (round == 0) return template;
  final number = int.parse(template.id.split('-').last) + round * 100;
  final pin = (number % 10000).toString().padLeft(4, '0');
  return template.copyWith(
    id: 'ZMT-$number',
    pickupCode: pin,
    demoCustomerPin: pin,
  );
}

Iterable<DeliveryOrder> demoOffers(int round, {CityTier cityTier = demoCityTier}) =>
    demoOrdersForTier(cityTier).map((order) => _orderForRound(order, round));

DeliveryOrder restoreDemoOrder(String id, {OrderPay? riderPay}) {
  final number = int.parse(id.split('-').last);
  final round = (number - 4800) ~/ 100;
  final order = _legacyDemoOrders
      .map((template) => _orderForRound(template, round))
      .firstWhere((order) => order.id == id);
  return riderPay == null ? order : order.copyWith(riderPay: riderPay);
}

List<OrderReceipt> seedReceipts(DateTime reference) {
  final day = calendarDay(reference);
  final elapsedMinutes = reference.difference(day).inMinutes;
  const rows = [
    ('ZMT-4816', 'Truffles · Indiranagar', 96, 3.1, '5.0', PaymentMode.prepaid),
    ('ZMT-4809', 'Empire Restaurant', 72, 2.2, '5.0', PaymentMode.prepaid),
    ('ZMT-4798', 'Third Wave Coffee', 58, 1.6, '4.0', PaymentMode.prepaid),
    ('ZMT-4784', 'A2B Veg · Domlur', 78, 2.8, '5.0', PaymentMode.cash),
    ('ZMT-4778', 'Meghana Foods', 149, 3.4, '4.9', PaymentMode.prepaid),
    ('ZMT-4770', 'Nandhana Palace', 174, 4.5, '4.8', PaymentMode.cash),
    ('ZMT-4765', 'Truffles · Domlur', 182, 4.1, '5.0', PaymentMode.prepaid),
    ('ZMT-4759', 'Empire Restaurant', 331, 5.2, '4.8', PaymentMode.upi),
  ];
  return [
    for (final (index, row) in rows.indexed)
      OrderReceipt(
        id: row.$1,
        restaurant: row.$2,
        customer: '',
        payout: row.$3,
        distance: row.$4,
        rating: row.$5,
        payment: row.$6,
        isSample: true,
        completedAt: day.add(
          Duration(
            minutes: (elapsedMinutes - 5 - index * 25).clamp(0, elapsedMinutes),
          ),
        ),
      ),
  ];
}

List<PastEarnings> demoPastEarnings(DateTime seedDay) {
  const previous = [920, 1100, 920, 1360, 1420, 1680];
  const previousTrips = [5, 7, 6, 8, 9, 11];
  return List.generate(previous.length, (index) {
    final amount = previous[index];
    return PastEarnings(
      calendarDay(seedDay, index - 6),
      amount,
      previousTrips[index],
      amount ~/ 5,
    );
  });
}
