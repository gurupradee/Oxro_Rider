import 'models.dart';

enum NoticeDestination {
  home('Orders'),
  activeDelivery('Orders'),
  receipt('Orders'),
  shifts('Shifts'),
  earnings('Wallet'),
  incentives('Incentives');

  const NoticeDestination(this.category);

  final String category;
}

class RiderNotice {
  const RiderNotice({
    required this.id,
    required this.destination,
    required this.title,
    required this.description,
    this.image,
    this.at,
    this.orderId,
  });

  final String id;
  final NoticeDestination destination;
  final String title;
  final String description;
  final String? image;
  final DateTime? at;
  final String? orderId;

  bool isReadBy(PartnerSnapshot state) =>
      state.readNotificationIds.contains(id) ||
      (state.notificationsRead && (id == 'dinner-surge' || id == 'book-shift'));
}

String? _orderPhoto(DeliveryOrder? order) =>
    order?.restaurantImage ?? order?.items.firstOrNull?.image ?? order?.image;

Iterable<RiderNotice> liveOfferNotices(List<DeliveryOffer> offers) sync* {
  for (final offer in offers.reversed) {
    final order = offer.order;
    yield RiderNotice(
      id: 'offer:${order.id}',
      destination: NoticeDestination.home,
      title: 'New delivery offer',
      description: '${order.restaurant} · ${rupees(order.payout)} payout',
      image: _orderPhoto(order),
      at: offer.opensAt,
    );
  }
}

List<RiderNotice> riderNotices(PartnerSnapshot state, DateTime now) {
  final delivery = state.active;
  final orders = <String, DeliveryOrder>{
    if (delivery != null) delivery.order.id: delivery.order,
  };
  final updates = <RiderNotice>[];
  for (final receipt in state.receipts) {
    if (receipt.order case final order?) {
      orders[receipt.id] = order;
      updates.add(
        RiderNotice(
          id: 'completed:${receipt.id}',
          destination: NoticeDestination.receipt,
          title: 'Delivery completed',
          description:
              '${receipt.restaurant} · ${rupees(receipt.payout)} earned',
          image: _orderPhoto(order),
          at: receipt.completedAt,
          orderId: receipt.id,
        ),
      );
    }
  }
  for (final entry in state.wallet.cashEntries) {
    final collected = entry.kind == CashEntryKind.collected;
    updates.add(
      RiderNotice(
        id: 'cash:${entry.kind.name}:${entry.reference}',
        destination: NoticeDestination.earnings,
        title: collected ? 'COD cash recorded' : 'Demo deposit confirmed',
        description: collected
            ? '${rupees(entry.amount)} added to COD cash owed for ${entry.reference}.'
            : '${rupees(entry.amount)} applied to your COD cash balance.',
        image: collected ? _orderPhoto(orders[entry.reference]) : null,
        at: entry.at,
      ),
    );
  }
  for (final settlement in state.wallet.settlements) {
    final (title, description) = switch (settlement.status) {
      PayoutStatus.pending => (
        'Demo payout pending',
        '${rupees(settlement.amounts.payout)} is awaiting payout.',
      ),
      PayoutStatus.paid => (
        'Demo payout marked paid',
        '${rupees(settlement.amounts.payout)} marked paid to ${settlement.destination}.',
      ),
      PayoutStatus.failed => (
        'Demo payout failed',
        'Open Earnings to retry the ${rupees(settlement.amounts.payout)} payout.',
      ),
      PayoutStatus.noPayout => (
        'Settlement recorded',
        '${rupees(settlement.amounts.cashOffset)} applied to COD cash · '
            '${rupees(settlement.amounts.cashCarried)} carried forward.',
      ),
    };
    updates.add(
      RiderNotice(
        id: 'settlement:${settlement.id}:${settlement.status.name}',
        destination: NoticeDestination.earnings,
        title: title,
        description: description,
        at: settlement.cutoff,
      ),
    );
  }
  updates.sort((a, b) {
    final order = b.at!.compareTo(a.at!);
    return order == 0 ? a.id.compareTo(b.id) : order;
  });

  final shift = state.openBookingAt(now) ?? state.nextBookingAfter(now);
  final open = shift?.isOpenAt(now) ?? false;
  return [
    if (delivery != null)
      RiderNotice(
        id: 'active:${delivery.order.id}',
        destination: NoticeDestination.activeDelivery,
        title: 'Delivery in progress',
        description: '${delivery.order.restaurant} · ${delivery.order.id}',
        image: _orderPhoto(delivery.order),
      ),
    ...updates,
    if (shift == null)
      const RiderNotice(
        id: 'book-shift',
        destination: NoticeDestination.shifts,
        title: 'Book your next shift',
        description: 'Choose a slot for today or the next two days.',
      )
    else
      RiderNotice(
        id: 'shift:${shift.id}:${open ? 'open' : 'upcoming'}',
        destination: NoticeDestination.shifts,
        title: open
            ? 'Your booked slot is open'
            : 'Your booked slot is coming up',
        description:
            '${shift.slot.name} · ${dateLabel(shift.startsAt)} · ${shift.slot.time}',
      ),
    const RiderNotice(
      id: 'dinner-surge',
      destination: NoticeDestination.shifts,
      title: 'Dinner peak slot',
      description: 'Book the 6 PM – 11 PM slot to work toward daily incentive eligibility.',
    ),
    if (state.wallet.settlements.isEmpty)
      const RiderNotice(
        id: 'weekly-payout-schedule',
        destination: NoticeDestination.earnings,
        title: 'Weekly payout schedule',
        description:
            'Your COD balance is reviewed at the Sunday night cutoff (IST).',
      ),
    const RiderNotice(
      id: 'daily-incentives-v2', destination: NoticeDestination.incentives,
      title: 'Daily incentives', description: 'Check part-time and full-time milestones and eligibility.',
    ),
  ];
}
