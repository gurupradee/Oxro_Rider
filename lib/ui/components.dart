import 'package:flutter/material.dart';
import 'oxro_localization.dart';

import '../data/models.dart';
import '../data/partner_controller.dart';
import 'theme.dart';

const gap4 = SizedBox(height: 4);
const gap8 = SizedBox(height: 8);
const gap12 = SizedBox(height: 12);
const gap16 = SizedBox(height: 16);
const gap24 = SizedBox(height: 24);

class PageList extends StatelessWidget {
  const PageList({
    super.key,
    required this.children,
    this.bottom = 24,
    this.header,
  });
  final List<Widget> children;
  final double bottom;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    // Ordinary standalone pages retain their original ListView layout.
    if (header == null) {
      return ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, bottom),
        children: children,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      );
    }

    // Main tabs: header and cards are slivers of one scrollable. No pinned bar.
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(child: header!),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, bottom),
          sliver: SliverList(delegate: SliverChildListDelegate(children)),
        ),
      ],
    );
  }
}

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key, this.size = 20, this.color, this.align});
  final String text;
  final double size;
  final Color? color;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => OxroText(
    text,
    textAlign: align,
    style: TextStyle(
      fontWeight: FontWeight.w700,
      color: color,
      fontSize: size,
      height: 1.18,
    ),
  );
}

class Muted extends StatelessWidget {
  const Muted(this.text, {super.key, this.color, this.size = 12, this.align});
  final String text;
  final Color? color;
  final double size;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => OxroText(
    text,
    textAlign: align,
    style: TextStyle(
      color: color ?? context.colors.onSurfaceVariant,
      fontSize: size,
      height: 1.35,
    ),
  );
}

class Mono extends StatelessWidget {
  const Mono(this.text, {super.key, this.size = 14, this.color, this.align});
  final String text;
  final double size;
  final Color? color;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => OxroText(
    text,
    textAlign: align,
    style: TextStyle(
      fontFeatures: Oxro.numericFontFeatures,
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: color ?? context.colors.primary,
      height: 1.22,
    ),
  );
}

enum TagTone { blue, green, amber, neutral }

class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.tone = TagTone.blue, this.icon});
  final String label;
  final TagTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (fill, ink) = switch (tone) {
      TagTone.blue => (
        context.dark ? Oxro.navyLight : const Color(0xffe6edfa),
        context.colors.primary,
      ),
      TagTone.green => (context.successFill, context.success),
      TagTone.amber => (context.warningFill, context.warning),
      TagTone.neutral => (
        context.colors.surfaceContainerLow,
        context.colors.onSurfaceVariant,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: ink),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: OxroText(
              label,
              style: TextStyle(
                color: ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.outline,
    this.borderWidth = 1,
    this.onTap,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? outline;
  final double borderWidth;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    clipBehavior: Clip.antiAlias,
    color: color ?? context.colors.surfaceContainerLowest,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: outline ?? context.colors.outlineVariant,
        width: borderWidth,
      ),
    ),
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class NavyPanel extends StatelessWidget {
  const NavyPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Oxro.navy, Oxro.navyLight],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(16),
    ),
    child: DefaultTextStyle.merge(
      style: const TextStyle(color: Colors.white),
      child: child,
    ),
  );
}

class AssetPhoto extends StatelessWidget {
  const AssetPhoto(
    this.name, {
    super.key,
    this.size = 52,
    this.radius = 12,
    this.fallback = Icons.image_outlined,
  });
  final String name;
  final double size;
  final double radius;
  final IconData fallback;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Image.asset(
      'assets/images/$name.webp',
      width: size,
      height: size,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => Container(
        color: context.colors.surfaceContainerLow,
        width: size,
        height: size,
        child: Icon(fallback, color: context.colors.primary),
      ),
    ),
  );
}

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 50});
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * .23),
    child: Image.asset(
      Oxro.logoAsset,
      width: size,
      height: size,
      fit: BoxFit.cover,
      semanticLabel: Oxro.appName,
    ),
  );
}

/// Places the app branding over the original photo banner.
class RiderAuthHeader extends StatelessWidget {
  const RiderAuthHeader({
    super.key,
    required this.height,
    required this.artwork,
    required this.logoBounds,
  });

  final double height;
  final String artwork;

  /// Badge bounds as fractions of the original banner's width and height.
  final Rect logoBounds;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: height,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final width = bounds.maxWidth;
        final originalSize = width * logoBounds.width;
        final logoSize = originalSize * 1.30;
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(artwork, fit: BoxFit.contain, excludeFromSemantics: true),
            Positioned(
              left: width * logoBounds.left,
              right: width * .42,
              top: height * logoBounds.center.dy - logoSize / 2,
              height: logoSize,
              child: Semantics(
                label: Oxro.appName,
                header: true,
                excludeSemantics: true,
                child: Row(
                  children: [
                    BrandLogo(size: logoSize),
                    SizedBox(width: width * .022),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          Oxro.appName,
                          maxLines: 1,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: logoSize * .46,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(child: Heading(title, size: 18)),
      if (trailing != null) ...[const SizedBox(width: 8), trailing!],
    ],
  );
}

class DetailRow extends StatelessWidget {
  const DetailRow(
    this.label,
    this.value, {
    super.key,
    this.color,
    this.emphasis = false,
  });
  final String label;
  final String value;
  final Color? color;
  final bool emphasis;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Muted(label, size: 13)),
        const SizedBox(width: 10),
        Flexible(
          flex: 2,
          child: OxroText(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: emphasis ? FontWeight.w700 : FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    ),
  );
}

class IconTile extends StatelessWidget {
  const IconTile(
    this.icon,
    this.title,
    this.subtitle, {
    super.key,
    this.onTap,
    this.trailing,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
    leading: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: context.colors.primary, size: 21),
    ),
    title: OxroText(
      title,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
    ),
    subtitle: Muted(subtitle),
    trailing:
        trailing ?? (onTap == null ? null : const Icon(Icons.chevron_right)),
    onTap: onTap,
  );
}

class RouteStops extends StatelessWidget {
  const RouteStops({
    super.key,
    required this.pickupTitle,
    required this.pickup,
    required this.dropTitle,
    required this.drop,
    this.compact = false,
  });
  final String pickupTitle;
  final String pickup;
  final String dropTitle;
  final String drop;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(compact ? 8 : 11),
    decoration: BoxDecoration(
      color: context.colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      children: [
        _RouteStop(
          Icons.storefront_outlined,
          pickupTitle,
          pickup,
          context.colors.primary,
          compact: compact,
        ),
        Padding(
          padding: EdgeInsets.only(left: compact ? 25 : 31),
          child: Divider(
            height: compact ? 8 : null,
            color: context.colors.outlineVariant,
          ),
        ),
        _RouteStop(
          Icons.location_on_outlined,
          dropTitle,
          drop,
          context.success,
          compact: compact,
        ),
      ],
    ),
  );
}

class _RouteStop extends StatelessWidget {
  const _RouteStop(
    this.icon,
    this.title,
    this.address,
    this.color, {
    required this.compact,
  });
  final IconData icon;
  final String title;
  final String address;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: compact ? 17 : 20, color: color),
      SizedBox(width: compact ? 8 : 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OxroText(
              title,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (!compact) gap4,
            Muted(address),
          ],
        ),
      ),
    ],
  );
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel(
    this.icon,
    this.title,
    this.message, {
    super.key,
    this.action,
  });
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      children: [
        Icon(icon, color: context.colors.primary, size: 32),
        gap8,
        Heading(title, size: 18, align: TextAlign.center),
        gap8,
        Muted(message, align: TextAlign.center),
        if (action != null) ...[gap12, action!],
      ],
    ),
  );
}

class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.surfaceContainerLowest,
      border: Border(top: BorderSide(color: context.colors.outlineVariant)),
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

void notice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: OxroText(message)));
}

Future<bool> runAction(
  BuildContext context,
  PartnerController controller,
  Future<PartnerSnapshot> Function() action, {
  String? success,
}) async {
  final result = await controller.run(action);
  if (context.mounted &&
      (result ? success != null : controller.error != null)) {
    notice(context, result ? success! : controller.error!);
  }
  return result;
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String description,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Heading(title),
        content: OxroText(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const OxroText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: OxroText(action),
          ),
        ],
      ),
    ) ??
    false;

Future<T?> oxroSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: child,
        ),
      ),
    );

String timeLeft(Duration duration, {bool hours = false}) {
  final seconds = duration.inMilliseconds <= 0
      ? 0
      : (duration.inMilliseconds / 1000).ceil();
  String pad(int value) => value.toString().padLeft(2, '0');
  return '${hours ? '${pad(seconds ~/ 3600)}:' : ''}${pad((seconds ~/ 60) % 60)}:${pad(seconds % 60)}';
}
