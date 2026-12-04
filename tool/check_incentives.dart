import '../lib/data/daily_bonus.dart';
import '../lib/data/demo_catalog.dart';
import '../lib/data/models.dart' show ShiftBooking, RiderSetup;

void check(bool condition, String name) {
  if (!condition) throw StateError('FAILED: $name');
  print('PASS: $name');
}

DailyBonusProgress progress(int orders, {int lunch = 225, int dinner = 270, int cancelled = 0, int incomplete = 0, int rejected = 0}) => DailyBonusProgress(completed: orders, credited: 0, lunchMinutes: lunch, dinnerMinutes: dinner, cancelled: cancelled, incomplete: incomplete, rejected: rejected);

void main() {
  check(progress(8).payable == null, 'No payout before threshold');
  check(progress(9).payable?.credit == 155, 'Part-time first tier');
  check(progress(13).payable?.credit == 250, 'Part-time highest tier');
  check(progress(23).payable?.credit == 480, 'Full-time first tier');
  check(progress(31).payable?.credit == 710, 'Full-time second tier');
  check(progress(35).payable?.credit == 790, 'Full-time top tier, not cumulative');
  check(progress(35, lunch: 224).payable?.credit == 250, 'Full-time fails lunch, part-time still qualifies');
  check(progress(35, dinner: 269).payable == null, 'Dinner minimum enforced');
  check(progress(35, cancelled: 2).payable == null, 'Cancellation limit');
  check(progress(35, incomplete: 2).payable == null, 'Incomplete shift limit');
  check(progress(35, rejected: 2).payable == null, 'Order rejection limit');
  check(progress(35, cancelled: 1, incomplete: 1, rejected: 1).payable?.credit == 790, 'One of each allowed');
  final lunch = ShiftBooking(shiftSlots.firstWhere((s) => s.id == 'lunch-v2'), '2026-11-26');
  final short = ShiftBooking(shiftSlots.firstWhere((s) => s.id == 'lunch-12-v2'), '2026-11-26');
  final snack = ShiftBooking(shiftSlots.firstWhere((s) => s.id == 'snacks-v2'), '2026-11-26');
  check(lunch.overlaps(short), 'Nested lunch slot overlap');
  check(!lunch.overlaps(snack), 'Adjacent shifts are permitted');
  final a = DateTime.utc(2026, 11, 26, 5);
  final b = a.add(const Duration(hours: 3));
  check(IncentiveSession(a, b).overlap(a.add(const Duration(hours: 1)), b.add(const Duration(hours: 1))) == const Duration(hours: 2), 'Online window intersection');
  const rider = RiderSetup(name: 'Original', selfie: 'kyc-photo');
  final edited = RiderSetup.fromJson(rider.copyWith(name: 'Edited', profilePhoto: 'new-photo').toJson());
  check(edited.name == 'Edited' && edited.avatarPhoto == 'new-photo' && edited.selfie == 'kyc-photo', 'Profile changes persist independently of onboarding photo');
}
