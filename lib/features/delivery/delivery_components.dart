import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/models.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';
import 'delivery_help.dart';

class DeliveryAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DeliveryAppBar(
    this.order,
    this.label,
    this.subtitle, {
    super.key,
    required this.stage,
  });
  final DeliveryOrder order;
  final String label;
  final String subtitle;
  final DeliveryStage stage;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) => AppBar(
    toolbarHeight: 68,
    titleSpacing: 4,
    backgroundColor: Oxro.navy,
    foregroundColor: Colors.white,
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OxroText(
          'Order #${order.id}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        gap4,
        OxroText(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: Oxro.paleBlue),
        ),
      ],
    ),
    actions: [
      Tag(label),
      DeliveryHelpButton(order: order, stage: stage),
    ],
  );
}

class DeliverySteps extends StatelessWidget {
  const DeliverySteps(this.index, {super.key});
  final int index;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (position, title) in [
        'Reach',
        'Pick Up',
        'Deliver',
      ].indexed) ...[
        if (position != 0) const SizedBox(width: 6),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: position == index
                  ? context.colors.primary
                  : position < index
                  ? context.successFill
                  : context.colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 3),
              child: Muted(
                '${position + 1}. $title',
                align: TextAlign.center,
                color: position == index
                    ? context.colors.onPrimary
                    : position < index
                    ? context.success
                    : null,
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class DeliveryStopHeading extends StatelessWidget {
  const DeliveryStopHeading({
    super.key,
    required this.name,
    required this.image,
    required this.fallback,
    this.detail,
    this.imageZoom = 1,
  });

  final String name;
  final String image;
  final IconData fallback;
  final Widget? detail;
  final double imageZoom;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Transform.scale(
          scale: imageZoom,
          alignment: Alignment.bottomCenter,
          child: AssetPhoto(image, size: 80, radius: 0, fallback: fallback),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Heading(name, size: 20),
            if (detail != null) ...[gap8, detail!],
          ],
        ),
      ),
    ],
  );
}

class RestaurantRating extends StatelessWidget {
  const RestaurantRating(this.rating, {super.key});

  final String rating;

  @override
  Widget build(BuildContext context) {
    final value = double.tryParse(rating);
    if (value == null || !value.isFinite || value < 0 || value > 5) {
      return const SizedBox.shrink();
    }
    final score = value.toStringAsFixed(1);
    return Semantics(
      label: 'Restaurant rating $score out of 5',
      excludeSemantics: true,
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var index = 0; index < 5; index++)
                Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Icon(
                      Icons.star_border_rounded,
                      color: context.colors.outline,
                      size: 15,
                    ),
                    ClipRect(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: (value - index).clamp(0.0, 1.0).toDouble(),
                        child: Icon(
                          Icons.star_rounded,
                          color: context.warningAccent,
                          size: 15,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          Mono(score, size: 13, color: context.warning),
        ],
      ),
    );
  }
}
