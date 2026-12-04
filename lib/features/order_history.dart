import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';
import 'package:flutter/services.dart';

import '../data/models.dart';
import '../ui/components.dart';
import '../ui/order_pay_breakdown.dart';
import '../ui/theme.dart';

enum _HistoryFilter { all, completed, prepaid, cod, cancelled, returned }

class _HistoryRow {
  const _HistoryRow.completed(OrderReceipt value)
      : receipt = value, cancellation = null;
  const _HistoryRow.cancelled(CancelledDelivery value)
      : receipt = null, cancellation = value;
  final OrderReceipt? receipt;
  final CancelledDelivery? cancellation;
  String get id => receipt?.id ?? cancellation!.orderId;
  String get restaurant => receipt?.restaurant ?? cancellation!.restaurant;
  DateTime get at => receipt?.completedAt ?? cancellation!.at;
  String get status =>
      receipt != null ? 'Completed' : cancellation!.returned ? 'Returned' : 'Cancelled';
  bool matches(_HistoryFilter filter) => switch (filter) {
        _HistoryFilter.all => true,
        _HistoryFilter.completed => receipt != null,
        _HistoryFilter.prepaid => receipt?.payment == PaymentMode.prepaid,
        _HistoryFilter.cod => receipt != null && receipt!.payment != PaymentMode.prepaid,
        _HistoryFilter.cancelled => cancellation != null && !cancellation!.returned,
        _HistoryFilter.returned => cancellation?.returned == true,
      };
}

class OrderHistory extends StatefulWidget {
  const OrderHistory({super.key, required this.snapshot, required this.now});
  final PartnerSnapshot snapshot;
  final DateTime now;
  @override
  State<OrderHistory> createState() => _OrderHistoryState();
}

class _OrderHistoryState extends State<OrderHistory> {
  _HistoryFilter _filter = _HistoryFilter.all;
  String _query = '';
  int _days = 0;

  @override
  Widget build(BuildContext context) {
    final today = walletDay(widget.now);
    final start = today.subtract(Duration(days: _days == 0 ? 0 : _days - 1));
    final entries = [
      for (final receipt in widget.snapshot.receipts) _HistoryRow.completed(receipt),
      for (final entry in widget.snapshot.cancelledDeliveries) _HistoryRow.cancelled(entry),
    ]..sort((a, b) => b.at.compareTo(a.at));
    final query = _query.trim().toLowerCase();
    final visible = entries.where((entry) {
      final day = walletDay(entry.at);
      return entry.matches(_filter) &&
          (_days == 0 || (!day.isBefore(start) && !day.isAfter(today))) &&
          '${entry.id} ${entry.restaurant}'.toLowerCase().contains(query);
    }).toList();
    final total = visible.fold<int>(0, (sum, e) => sum + (e.receipt?.payout ?? 0));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
          color: Oxro.navy,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Muted('RECORDED DELIVERY HISTORY', color: Oxro.paleBlue),
            gap8,
            Mono(rupees(total), size: 34, color: Colors.white),
            gap4,
            Muted('${visible.length} matching orders · Recorded delivery pay', color: Oxro.paleBlue),
            const Muted('Includes sample receipts. Excludes separate wallet credits.', color: Oxro.paleBlue),
          ])),
      gap16,
      TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hint: OxroText('Search order ID or restaurant'))),
      gap12,
      DropdownButtonFormField<int>(
          initialValue: _days,
          decoration: const InputDecoration(label: OxroText('Date range')),
          items: const [
            DropdownMenuItem(value: 0, child: OxroText('All dates')),
            DropdownMenuItem(value: 1, child: OxroText('Today')),
            DropdownMenuItem(value: 7, child: OxroText('Last 7 days')),
            DropdownMenuItem(value: 30, child: OxroText('Last 30 days')),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _days = value);
          }),
      gap12,
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final item in _HistoryFilter.values)
          ChoiceChip(
              label: OxroText(switch (item) {
                _HistoryFilter.all => 'All',
                _HistoryFilter.completed => 'Completed',
                _HistoryFilter.prepaid => 'Prepaid',
                _HistoryFilter.cod => 'COD',
                _HistoryFilter.cancelled => 'Cancelled',
                _HistoryFilter.returned => 'Returned',
              }),
              selected: _filter == item,
              onSelected: (_) => setState(() => _filter = item)),
      ]),
      gap16,
      if (visible.isEmpty) const EmptyPanel(Icons.receipt_long_outlined, 'No matching orders', 'Try another date or filter.'),
      for (var index = 0; index < visible.length; index++) ...[
        if (index == 0 || walletDay(visible[index - 1].at) != walletDay(visible[index].at)) ...[
          gap8,
          SectionTitle(dateLabel(walletIst(visible[index].at), 'EEE, d MMM yyyy')),
          gap8,
        ],
        _HistoryCard(entry: visible[index]),
        gap8,
      ],
    ]);
  }
}

class _HistoryRestaurantPhoto extends StatelessWidget {
  const _HistoryRestaurantPhoto({required this.order, this.size = 64});
  final DeliveryOrder? order;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photo = order?.restaurantImage;
    if (photo != null && photo.trim().isNotEmpty) {
      return AssetPhoto(photo, size: size, radius: 12, fallback: Icons.storefront_outlined);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Icon(Icons.storefront_outlined, size: size * .42, color: context.colors.primary),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.entry});
  final _HistoryRow entry;

  @override
  Widget build(BuildContext context) {
    final receipt = entry.receipt;
    final order = receipt?.order;
    return Panel(
      onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => _OrderDetails(entry: entry))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Tag(entry.status, tone: receipt != null ? TagTone.green : TagTone.amber),
          const Spacer(),
          Muted(dateLabel(walletIst(entry.at), 'h:mm a')),
        ]),
        gap12,
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _HistoryRestaurantPhoto(order: order),
          const SizedBox(width: 12),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Heading(entry.restaurant, size: 16),
            gap4,
            Muted('#${entry.id}'),
            if (receipt != null) ...[
              gap4,
              Muted('${receipt.payment.label} · ${receipt.distance.toStringAsFixed(1)} km${receipt.isSample ? ' · Sample' : ''}'),
              if (order != null) ...[
                gap4,
                Muted('${order.itemCount} ${order.itemCount == 1 ? 'item' : 'items'}'),
                if (order.pickupAddress.trim().isNotEmpty) ...[
                  gap4,
                  Muted(order.pickupAddress),
                ],
              ],
            ] else ...[
              gap4,
              Muted(entry.cancellation!.reason),
            ],
          ])),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right),
        ]),
        if (receipt != null) ...[
          gap8,
          const Divider(height: 16),
          Row(children: [
            const Expanded(child: Muted('Total earned')),
            Mono(rupees(receipt.payout), size: 19, color: context.success),
          ]),
        ],
      ]),
    );
  }
}

class _OrderDetails extends StatelessWidget {
  const _OrderDetails({required this.entry});
  final _HistoryRow entry;

  @override
  Widget build(BuildContext context) {
    final receipt = entry.receipt;
    final order = receipt?.order;
    return Scaffold(
      appBar: AppBar(
        title: const OxroText('Order Details'),
        actions: [
          TextButton.icon(
            onPressed: () => notice(context, 'Help & Support page-la support options available da.'),
            icon: const Icon(Icons.support_agent_outlined, size: 18),
            label: const OxroText('Support'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: PageList(children: [
          if (receipt != null && order != null) ...[
            _OrderHeaderCard(receipt: receipt, order: order),
            gap16,
            _BillSummaryCard(bill: order.bill),
            gap16,
            _CustomerPaymentCard(receipt: receipt, order: order),
            gap16,
            if (receipt.riderPay case final pay?)
              Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionTitle('Earnings breakdown'),
                gap8,
                OrderPayBreakdown(pay: pay),
                const Divider(),
                DetailRow('Total earned', rupees(receipt.payout), emphasis: true, color: context.success),
              ])),
            if (order.items.isNotEmpty) ...[
              gap16,
              Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionTitle('Order items'),
                gap8,
                for (final item in order.items)
                  DetailRow('${item.quantity} × ${item.name}', _money(item.price * 100)),
              ])),
            ],
          ] else ...[
            Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Heading(entry.status, size: 22),
              gap8,
              Muted('#${entry.id} · ${dateLabel(walletIst(entry.at), 'd MMM yyyy · h:mm a')}'),
              gap16,
              DetailRow('Restaurant', entry.restaurant),
              DetailRow('Reason', entry.cancellation?.reason ?? 'Not available'),
              DetailRow('Food returned', entry.cancellation?.returned == true ? 'Yes' : 'No'),
              const Divider(),
              const Muted('No completed delivery billing record is available for this order.'),
            ])),
          ],
        ]),
      ),
    );
  }
}

class _OrderHeaderCard extends StatelessWidget {
  const _OrderHeaderCard({required this.receipt, required this.order});
  final OrderReceipt receipt;
  final DeliveryOrder order;

  @override
  Widget build(BuildContext context) {
    final titleItem = order.items.isNotEmpty ? order.items.first : null;
    final remainingItems = order.items.length - 1;
    final itemLine = titleItem == null
        ? '${order.itemCount} ${order.itemCount == 1 ? 'item' : 'items'}'
        : remainingItems <= 0
            ? '${titleItem.quantity} × ${titleItem.name}'
            : '${titleItem.quantity} × ${titleItem.name} + $remainingItems more';
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _HistoryRestaurantPhoto(order: order, size: 56),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Heading(order.restaurant, size: 17),
                gap4,
                Muted(order.pickupAddress, size: 13),
              ]),
            ),
            const SizedBox(width: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: context.colors.outlineVariant),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.call_outlined),
                onPressed: () => notice(context, order.customerPhone?.trim().isNotEmpty == true ? 'Call option backend / dialer integration-ku ready pannanum.' : 'Phone number record aagala.'),
              ),
            )
          ]),
        ),
        Divider(height: 1, color: context.colors.outlineVariant),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(children: [
            Row(children: [
              Expanded(child: Heading('Order ID: #${receipt.id}', size: 16)),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: receipt.id));
                  if (context.mounted) notice(context, 'Order ID copied');
                },
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.content_copy_outlined, size: 18, color: context.colors.onSurfaceVariant),
                ),
              ),
            ]),
            gap12,
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.circle, size: 12, color: Color(0xff2ea44f)),
              const SizedBox(width: 10),
              Expanded(child: OxroText(itemLine, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
              const SizedBox(width: 10),
              OxroText(_money(order.total * 100), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _BillSummaryCard extends StatelessWidget {
  const _BillSummaryCard({required this.bill});
  final OrderBill bill;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: context.colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.receipt_long_outlined, color: context.colors.primary),
            ),
            const SizedBox(width: 12),
            const Heading('Bill Summary', size: 18),
          ]),
        ),
        Divider(height: 1, color: context.colors.outlineVariant),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(children: [
            _moneyRow(context, 'Item total', bill.itemTotalPaise),
            if (bill.totalGstPaise > 0)
              _moneyRow(context, 'GST (govt. taxes)', bill.totalGstPaise),
            if (bill.deliveryFeePaise > 0)
              _moneyRow(context, 'Delivery partner fee', bill.deliveryFeePaise),
            if (bill.platformFeePaise > 0)
              _moneyRow(context, 'Platform fee', bill.platformFeePaise),
            if (bill.payOnDeliveryFeePaise > 0)
              _moneyRow(context, 'Pay on delivery fee', bill.payOnDeliveryFeePaise),
            if (bill.roundOffPaise != 0) ...[
              _moneyRow(context, 'Grand total', bill.grandTotalPaise, emphasis: true),
              _moneyRow(context, 'Round off', bill.roundOffPaise),
            ],
            const Divider(height: 22),
            _moneyRow(context, 'Order total', bill.totalRupees * 100, emphasis: true, size: 18),
            if (bill.totalGstPaise > 0) ...[
              gap12,
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const OxroText('GST Calculation', style: TextStyle(fontWeight: FontWeight.w700)),
                  gap8,
                  Muted('Food GST · ${_money(bill.foodGstPaise)}', size: 12),
                  Muted('Delivery GST · ${_money(bill.deliveryGstPaise)}', size: 12),
                  Muted('Platform GST · ${_money(bill.platformGstPaise)}', size: 12),
                  if (bill.payOnDeliveryGstPaise > 0)
                    Muted('Pay on delivery GST · ${_money(bill.payOnDeliveryGstPaise)}', size: 12),
                ]),
              ),
            ],
          ]),
        ),
      ]),
    );
  }

  Widget _moneyRow(BuildContext context, String label, int paise, {bool emphasis = false, double size = 16}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Expanded(
          child: OxroText(
            label,
            style: TextStyle(
              fontSize: size,
              fontWeight: emphasis ? FontWeight.w700 : FontWeight.w500,
              color: emphasis ? null : context.colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 10),
        OxroText(
          _money(paise),
          style: TextStyle(fontSize: size, fontWeight: emphasis ? FontWeight.w800 : FontWeight.w600),
        ),
      ]),
    );
  }
}

class _CustomerPaymentCard extends StatelessWidget {
  const _CustomerPaymentCard({required this.receipt, required this.order});
  final OrderReceipt receipt;
  final DeliveryOrder order;

  @override
  Widget build(BuildContext context) {
    final paymentMethod = switch (receipt.payment) {
      PaymentMode.prepaid => 'Paid via: Prepaid online',
      PaymentMode.cash => 'Paid via: Pay on delivery',
      PaymentMode.upi => 'Paid via: Pay on delivery (UPI)',
    };
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Row(children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: context.colors.surfaceContainerLow,
              child: Icon(Icons.person, color: context.colors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Heading(receipt.customer.isEmpty ? order.customer : receipt.customer, size: 16),
                gap4,
                Muted(_maskPhone(order.customerPhone)),
              ]),
            ),
          ]),
        ),
        Divider(height: 1, color: context.colors.outlineVariant),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(children: [
            _infoRow(
              context,
              icon: Icons.account_balance_wallet_outlined,
              title: 'Payment method',
              subtitle: paymentMethod,
            ),
            const SizedBox(height: 18),
            _infoRow(
              context,
              icon: Icons.location_on_outlined,
              title: 'Delivery address',
              subtitle: order.dropAddress,
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _infoRow(BuildContext context, {required IconData icon, required String title, required String subtitle}) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: context.colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: context.colors.primary),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          OxroText(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          gap4,
          OxroText(subtitle, style: TextStyle(fontSize: 15, color: context.colors.onSurfaceVariant, height: 1.35)),
        ]),
      )
    ]);
  }
}

String _maskPhone(String? input) {
  final digits = (input ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return 'Phone number not available';
  if (digits.length <= 4) return digits;
  final prefix = digits.substring(0, digits.length >= 5 ? 5 : digits.length - 4);
  final suffix = digits.substring(digits.length - 4);
  final hidden = 'X' * (digits.length - prefix.length - suffix.length);
  return '$prefix$hidden$suffix';
}

String _money(int paise) {
  final amount = paise.abs();
  final fraction = (amount % 100).toString().padLeft(2, '0');
  return '${paise < 0 ? '−' : ''}${rupees(amount ~/ 100)}.$fraction';
}
