import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/models.dart';
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';
import 'delivery_help.dart';

class RestaurantClosedReportButton extends StatelessWidget {
  const RestaurantClosedReportButton({
    super.key,
    required this.order,
    required this.stage,
  });

  final DeliveryOrder order;
  final DeliveryStage stage;

  @override
  Widget build(BuildContext context) {
    final controller = context
        .getInheritedWidgetOfExactType<DeliveryHelpScope>()
        ?.controller;
    if (controller == null) return const SizedBox.shrink();

    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => _RestaurantClosedScreen(
              order: order,
              stage: stage,
              controller: controller,
            ),
          ),
        ),
        icon: const Icon(Icons.storefront_outlined),
        label: const OxroText('Report Restaurant Closed'),
      ),
    );
  }
}

class _RestaurantClosedScreen extends StatefulWidget {
  const _RestaurantClosedScreen({
    required this.order,
    required this.stage,
    required this.controller,
  });

  final DeliveryOrder order;
  final DeliveryStage stage;
  final PartnerController controller;

  @override
  State<_RestaurantClosedScreen> createState() =>
      _RestaurantClosedScreenState();
}

class _RestaurantClosedScreenState extends State<_RestaurantClosedScreen> {
  static const _issue = DeliverySupportIssue.restaurantClosed;
  final _note = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  DeliverySupportRequest? get _report => widget
      .controller
      .snapshot
      ?.deliverySupportRequests
      .where(
        (request) =>
            request.orderId == widget.order.id && request.issue == _issue,
      )
      .lastOrNull;

  Future<void> _submit() async {
    final controller = widget.controller;
    if (_saving || controller.busy || _report != null) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final saved = await controller.run(
      () => controller.repository.submitDeliverySupportRequest(
        widget.order.id,
        widget.stage,
        _issue,
        note: _note.text.trim(),
      ),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (!saved) {
        _error = controller.error ?? 'Could not save the report. Try again.';
      }
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final order = widget.order;
      final report = _report;
      return Scaffold(
        appBar: AppBar(title: const OxroText('Restaurant Closed')),
        body: SafeArea(
          top: false,
          child: PageList(
            children: [
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Tag(
                      'Order #${order.id}',
                      icon: Icons.receipt_long_outlined,
                    ),
                    gap12,
                    Heading(order.restaurant, size: 18),
                    gap4,
                    Muted(order.pickupAddress),
                  ],
                ),
              ),
              gap16,
              if (report == null)
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Heading(
                        'Confirm the restaurant is closed',
                        size: 16,
                      ),
                      gap8,
                      const Muted(
                        'Check the entrance and pickup counter before reporting.',
                      ),
                      gap12,
                      TextField(
                        controller: _note,
                        enabled: !_saving,
                        minLines: 2,
                        maxLines: 4,
                        maxLength: 300,
                        decoration: const InputDecoration(
                          label: OxroText('Pickup note (optional)'),
                          hint: OxroText('e.g. The shutters are down.'),
                        ),
                      ),
                      if (_error case final error?)
                        Semantics(
                          liveRegion: true,
                          child: Muted(error, color: context.colors.error),
                        ),
                    ],
                  ),
                )
              else
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Tag(
                        'Report saved',
                        icon: Icons.check_circle_outline,
                        tone: TagTone.green,
                      ),
                      gap8,
                      DetailRow('Report reference', report.id),
                      if (report.note.isNotEmpty)
                        DetailRow('Pickup note', report.note),
                      gap8,
                      const Muted(
                        'This demo report is saved on this device. Your pickup stays active.',
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: BottomAction(
          child: report == null
              ? FilledButton.icon(
                  onPressed: _saving || widget.controller.busy ? null : _submit,
                  icon: const Icon(Icons.flag_outlined),
                  label: OxroText(_saving ? 'Saving…' : 'Submit Report'),
                )
              : FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const OxroText('Back to Pickup'),
                ),
        ),
      );
    },
  );
}
