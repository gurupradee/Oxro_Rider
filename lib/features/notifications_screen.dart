import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';

import '../data/models.dart';
import '../data/partner_controller.dart';
import '../data/rider_notifications.dart';
import '../ui/components.dart';
import '../ui/theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.controller});

  final PartnerController controller;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _unreadOnly = false;
  String? _category;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.controller, widget.controller.clock]),
    builder: (context, _) {
      final controller = widget.controller;
      final state = controller.snapshot!;
      final now = controller.clock.value;
      final notices = [
        ...liveOfferNotices(controller.availableOffers(now)),
        ...riderNotices(state, now),
      ];
      final unread = notices.where((n) => !n.isReadBy(state)).toList();
      final visible = (_unreadOnly ? unread : notices)
          .where((n) => _category == null || n.destination.category == _category)
          .toList();
      final background = context.dark ? context.colors.surface : Colors.white;

      return Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          backgroundColor: background,
          foregroundColor: context.colors.onSurface,
          title: const OxroText('Notifications'),
          leading: const BackButton(),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: context.dark ? Oxro.paleBlue : Oxro.navy,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: unread.isEmpty || controller.busy
                    ? null
                    : () => _markRead(context, unread.map((n) => n.id).toSet()),
                icon: const Icon(Icons.done_all_rounded, size: 18),
                label: const OxroText('Mark all read', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Muted('Stay up to date with your deliveries and rewards.', size: 13),
                          const SizedBox(height: 16),
                          _InboxSummary(unread: unread.length),
                          const SizedBox(height: 18),
                          _InboxTabs(
                            unreadOnly: _unreadOnly,
                            total: notices.length,
                            unread: unread.length,
                            onChanged: (value) => setState(() => _unreadOnly = value),
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final category in <String?>[null, 'Orders', 'Shifts', 'Wallet', 'Incentives'])
                                  Padding(
                                    padding: const EdgeInsets.only(right: 7),
                                    child: _CategoryChip(
                                      label: category == null ? 'All types' : category == 'Wallet' ? 'Earnings' : category,
                                      selected: _category == category,
                                      onTap: () => setState(() => _category = category),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(child: Heading(_unreadOnly ? 'Unread updates' : 'All updates', size: 16)),
                              Muted('${visible.length} ${visible.length == 1 ? 'update' : 'updates'}', size: 12),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                  if (visible.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                      sliver: SliverToBoxAdapter(
                        child: _EmptyInbox(
                          filtered: _category != null,
                          unreadOnly: _unreadOnly,
                          onReset: () => setState(() { _category = null; _unreadOnly = false; }),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final notice = visible[index];
                            final isUnread = !notice.isReadBy(state);
                            return Padding(
                              key: ValueKey(notice.id),
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _NoticeCard(
                                notice: notice,
                                unread: isUnread,
                                now: now,
                                onTap: controller.busy ? null : () => _open(notice, isUnread),
                              ),
                            );
                          },
                          childCount: visible.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Future<bool> _markRead(BuildContext context, Set<String> ids) => runAction(
    context,
    widget.controller,
    () => widget.controller.repository.markNotificationsRead(ids),
  );

  Future<void> _open(RiderNotice notice, bool unread) async {
    // A filter can remove the tapped card after it becomes read. Use the
    // screen's State context, not the disappearing list item's context.
    final screenContext = this.context;
    if (unread && !await _markRead(screenContext, {notice.id})) return;
    if (mounted && ModalRoute.of(screenContext)?.isCurrent == true) {
      Navigator.of(screenContext).pop(notice);
    }
  }
}

class _InboxSummary extends StatelessWidget {
  const _InboxSummary({required this.unread});
  final int unread;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Oxro.navy, Color(0xff123f74), Color(0xff22588b)],
      ),
      borderRadius: BorderRadius.circular(22),
      boxShadow: [BoxShadow(color: Oxro.navy.withValues(alpha: .16), blurRadius: 18, offset: const Offset(0, 7))],
    ),
    child: Stack(
      children: [
        Positioned(right: -35, top: -48, child: _ring(172)),
        Positioned(right: -12, top: -24, child: _ring(126)),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const OxroText('YOUR INBOX', style: TextStyle(color: Oxro.paleBlue, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.7)),
                    const SizedBox(height: 9),
                    OxroText(unread == 0 ? 'All caught up!' : '$unread unread ${unread == 1 ? 'update' : 'updates'}',
                      style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800, height: 1.15)),
                    const SizedBox(height: 7),
                    OxroText(unread == 0 ? 'You’re ready for what’s next.' : 'Check what’s new on OXRO.',
                      style: const TextStyle(color: Color(0xffd4e2f7), fontSize: 12, height: 1.4)),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 66, height: 66,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .13),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: Colors.white.withValues(alpha: .20)),
                    ),
                    child: Icon(unread == 0 ? Icons.notifications_none_rounded : Icons.notifications_active_rounded, color: Colors.white, size: 32),
                  ),
                  if (unread > 0)
                    Positioned(top: -2, right: -2, child: Container(
                      width: 15, height: 15,
                      decoration: BoxDecoration(color: Oxro.orange, shape: BoxShape.circle, border: Border.all(color: const Color(0xff22588b), width: 3)),
                    )),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _ring(double size) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: .09), width: 14)),
  );
}

class _InboxTabs extends StatelessWidget {
  const _InboxTabs({required this.unreadOnly, required this.total, required this.unread, required this.onChanged});
  final bool unreadOnly;
  final int total;
  final int unread;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: context.dark ? context.colors.surfaceContainerLow : const Color(0xfff0f3f8), borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      Expanded(child: _tab(context, 'All', total, !unreadOnly, false)),
      Expanded(child: _tab(context, 'Unread', unread, unreadOnly, true)),
    ]),
  );

  Widget _tab(BuildContext context, String label, int count, bool selected, bool value) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? context.colors.surfaceContainerLowest : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: selected && !context.dark ? [const BoxShadow(color: Color(0x12002046), blurRadius: 8, offset: Offset(0, 2))] : null,
          ),
          child: OxroText('$label ($count)', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: selected ? context.colors.primary : context.colors.onSurfaceVariant)),
        ),
      ),
    ),
  );
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? (context.dark ? Oxro.navyLight : Oxro.navy) : context.colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(30),
        side: BorderSide(color: selected ? Colors.transparent : context.colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: OxroText(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? Colors.white : context.colors.onSurfaceVariant)),
        ),
      ),
    ),
  );
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice, required this.unread, required this.now, required this.onTap});
  final RiderNotice notice;
  final bool unread;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, accent, category, action) = switch (notice.destination) {
      NoticeDestination.home => (Icons.delivery_dining_rounded, const Color(0xffd96419), 'ORDERS', 'View offer'),
      NoticeDestination.activeDelivery => (Icons.route_rounded, const Color(0xff2761b0), 'ORDERS', 'Open delivery'),
      NoticeDestination.receipt => (Icons.task_alt_rounded, const Color(0xff087b55), 'ORDERS', 'View receipt'),
      NoticeDestination.shifts => (Icons.calendar_month_rounded, const Color(0xff2761b0), 'SHIFTS', 'View shifts'),
      NoticeDestination.earnings => (Icons.account_balance_wallet_outlined, const Color(0xff087b55), 'EARNINGS', 'View earnings'),
      NoticeDestination.incentives => (Icons.card_giftcard_rounded, const Color(0xffd96419), 'INCENTIVES', 'View incentives'),
    };
    final ink = context.dark ? Color.lerp(accent, Colors.white, .45)! : accent;
    final fill = Color.alphaBlend(ink.withValues(alpha: context.dark ? .17 : .09), context.colors.surfaceContainerLowest);
    final time = notice.at;
    final timeText = time == null ? null : _timeLabel(time, now);
    final border = unread ? (context.dark ? const Color(0xff3c5270) : const Color(0xffdce6f6)) : context.colors.outlineVariant.withValues(alpha: .65);
    return Semantics(
      label: unread ? 'Unread' : null,
      button: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: context.dark ? null : [BoxShadow(color: Oxro.navy.withValues(alpha: .045), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Material(
          color: unread ? (context.dark ? const Color(0xff202b39) : const Color(0xfff7faff)) : context.colors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: border)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (notice.image case final image?)
                    SizedBox(
                      width: 54, height: 58,
                      child: Stack(
                        children: [
                          AssetPhoto(image, size: 50, radius: 14, fallback: icon),
                          Positioned(right: 0, bottom: 0, child: Container(
                            width: 25, height: 25,
                            decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(9), border: Border.all(color: context.colors.surfaceContainerLowest, width: 2)),
                            child: Icon(icon, size: 14, color: ink),
                          )),
                        ],
                      ),
                    )
                  else
                    Container(
                      width: 52, height: 52,
                      decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(15)),
                      child: Icon(icon, size: 25, color: ink),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 7, runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            OxroText(category, style: TextStyle(color: ink, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: .6)),
                            if (timeText != null) Muted(timeText, size: 10),
                          ],
                        ),
                        const SizedBox(height: 6),
                        OxroText(notice.title, style: TextStyle(fontSize: 15, height: 1.25, fontWeight: unread ? FontWeight.w800 : FontWeight.w700, color: context.colors.onSurface)),
                        const SizedBox(height: 5),
                        Muted(notice.description, size: 12.5),
                        const SizedBox(height: 10),
                        Row(children: [
                          Flexible(child: OxroText(action, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.colors.primary))),
                          const SizedBox(width: 3),
                          Icon(Icons.arrow_forward_rounded, size: 14, color: context.colors.primary),
                        ]),
                      ],
                    ),
                  ),
                  if (unread) ...[
                    const SizedBox(width: 7),
                    const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.circle, size: 8, color: Oxro.orange)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _timeLabel(DateTime time, DateTime now) {
    final local = time.toLocal();
    final today = DateUtils.dateOnly(now.toLocal());
    final date = DateUtils.dateOnly(local);
    if (date == today) return 'Today · ${dateLabel(local, 'h:mm a')}';
    if (date == DateTime(today.year, today.month, today.day - 1)) return 'Yesterday · ${dateLabel(local, 'h:mm a')}';
    return dateLabel(local, 'd MMM · h:mm a');
  }
}

class _EmptyInbox extends StatelessWidget {
  const _EmptyInbox({required this.filtered, required this.unreadOnly, required this.onReset});
  final bool filtered;
  final bool unreadOnly;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 14),
    child: Column(
      children: [
        Container(width: 84, height: 84, decoration: BoxDecoration(color: context.dark ? Oxro.navyLight : const Color(0xffedf3fc), borderRadius: BorderRadius.circular(28)), child: Icon(Icons.notifications_none_rounded, size: 40, color: context.colors.primary)),
        const SizedBox(height: 18),
        Heading(filtered ? 'No matching updates' : 'You’re all caught up', size: 19, align: TextAlign.center),
        const SizedBox(height: 8),
        Muted(filtered ? 'Try another category to see more updates.' : 'New notifications will appear here.', size: 13, align: TextAlign.center),
        if (filtered || unreadOnly) ...[
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onReset, child: const OxroText('View all notifications')),
        ],
      ],
    ),
  );
}
