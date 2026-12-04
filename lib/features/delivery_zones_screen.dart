import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';

import '../data/delivery_zones.dart';
import '../data/partner_controller.dart';
import '../ui/components.dart';
import '../ui/theme.dart';
import 'demand_zones_screen.dart';

/// Saved preferences, shared by Profile and Home.
class DeliveryZonesScreen extends StatelessWidget {
  const DeliveryZonesScreen({super.key, required this.controller});
  final PartnerController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final state = controller.snapshot!;
      final zones = state.riderSetup.deliveryZones;
      final locked = state.active != null || state.onlineAt(controller.clock.value);
      void edit() => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => EditDeliveryZonesScreen(controller: controller),
      ));
      return Scaffold(
        appBar: AppBar(title: const OxroText('My Delivery Zones')),
        bottomNavigationBar: SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: locked || controller.busy ? null : edit,
            icon: Icon(zones.isEmpty ? Icons.add_location_alt_outlined : Icons.edit_location_alt_outlined),
            label: OxroText(zones.isEmpty ? 'Select delivery zones' : 'Edit / Add zones'),
          ),
        )),
        body: SafeArea(top: false, child: PageList(children: [
          NavyPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [Expanded(child: Muted('YOUR WORK AREA', color: Oxro.paleBlue)), Icon(Icons.map_outlined, color: Oxro.paleBlue)]),
            gap8,
            Heading('${zones.length} selected ${zones.length == 1 ? 'zone' : 'zones'}', size: 26, color: Colors.white),
            gap8,
            Muted('${zones.map((z) => z.district).toSet().length} districts · Tamil Nadu', color: Oxro.paleBlue),
            gap8,
            const Muted('Choose where you prefer to receive deliveries.', color: Oxro.paleBlue),
          ])), gap16,
          if (locked) ...[
            const Panel(child: Muted('Finish the active delivery and go offline before editing your work areas.')),
            gap12,
          ],
          const SectionTitle('Selected zones'), gap8,
          if (zones.isEmpty)
            const EmptyPanel(Icons.location_off_outlined, 'No zones selected', 'Select the areas where you want to deliver.')
          else
            for (final district in tamilNaduDistrictsInCatalog)
              if (zones.any((z) => z.district == district)) ...[
                Panel(padding: EdgeInsets.zero, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 4), child: Heading(district, size: 16)),
                  for (final zone in zones.where((z) => z.district == district))
                    ListTile(
                      leading: Icon(Icons.location_on_outlined, color: context.colors.primary),
                      title: OxroText(zone.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const OxroText('Selected · Demo coverage'),
                      trailing: zone.id == 'Namakkal/Namakkal' ? const Icon(Icons.map_outlined) : const Icon(Icons.check_circle_outline),
                      onTap: zone.id == 'Namakkal/Namakkal' ? () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DemandZonesScreen(controller: controller))) : null,
                    ),
                ])), gap12,
              ],
          const Muted('Demo catalogue only. Actual OXRO service availability and order assignment will be configured by dispatch. Sample orders and the illustrative map boundary are available only for Namakkal town.'),
        ])),
      );
    },
  );
}

final tamilNaduDistrictsInCatalog = deliveryZoneCatalog.keys.toList(growable: false);

class EditDeliveryZonesScreen extends StatefulWidget {
  const EditDeliveryZonesScreen({super.key, required this.controller});
  final PartnerController controller;
  @override
  State<EditDeliveryZonesScreen> createState() => _EditDeliveryZonesScreenState();
}

class _EditDeliveryZonesScreenState extends State<EditDeliveryZonesScreen> {
  late final Set<String> _chosen = widget.controller.snapshot!.riderSetup.deliveryZones.map((z) => z.id).toSet();
  final _search = TextEditingController();
  String? _district;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggle(String id, bool selected) {
    if (_saving) return;
    setState(() {
      if (selected) { _chosen.add(id); } else { _chosen.remove(id); }
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_saving || widget.controller.busy) return;
    FocusScope.of(context).unfocus();
    setState(() { _saving = true; _error = null; });
    final ids = _chosen.toList(growable: false);
    final ok = await widget.controller.run(() => widget.controller.repository.updateDeliveryZones(ids));
    if (!mounted) return;
    setState(() { _saving = false; _error = ok ? null : widget.controller.error ?? 'Please try again.'; });
    if (ok) {
      notice(context, 'Delivery zones updated.');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim();
    final matching = allDeliveryZones.where((z) => (_district == null || z.district == _district) && deliveryZoneMatches(z, q)).toList();
    final groups = <String, List<DeliveryZone>>{};
    for (final zone in matching) { (groups[zone.district] ??= []).add(zone); }
    final initialDistrict = widget.controller.snapshot!.riderSetup.district;
    return Scaffold(
      appBar: AppBar(title: const OxroText('Edit Delivery Zones')),
      bottomNavigationBar: SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_error != null) ...[Muted(_error!, color: context.colors.error), gap8],
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.check_rounded),
            label: OxroText(_saving ? 'Saving…' : 'Save changes (${_chosen.length})'),
          ),
        ]),
      )),
      body: SafeArea(top: false, child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
            controller: _search, enabled: !_saving,
            decoration: InputDecoration(
              hint: OxroText('Search district or town'), prefixIcon: const Icon(Icons.search),
              suffixIcon: q.isEmpty ? null : IconButton(tooltip: 'Clear search', onPressed: _saving ? null : () { _search.clear(); setState(() {}); }, icon: const Icon(Icons.close)),
            ),
            onChanged: (_) => setState(() {}),
          ), gap12,
          DropdownButtonFormField<String>(
            initialValue: _district ?? '',
            isExpanded: true,
            decoration: const InputDecoration(label: OxroText('District'), prefixIcon: Icon(Icons.map_outlined)),
            items: [const DropdownMenuItem(value: '', child: OxroText('All districts')), for (final d in tamilNaduDistrictsInCatalog) DropdownMenuItem(value: d, child: OxroText(d))],
            onChanged: _saving ? null : (d) => setState(() => _district = d == '' ? null : d),
          ),
        ])),
        Expanded(child: PageList(children: [
          Row(children: [Expanded(child: Heading('Selected (${_chosen.length})', size: 18)), TextButton(onPressed: _saving || _chosen.isEmpty ? null : () => setState(_chosen.clear), child: const OxroText('Clear all'))]),
          if (_chosen.isEmpty) const Muted('No selected zones. Add zones from the list below.')
          else Wrap(spacing: 8, runSpacing: 4, children: [
            for (final id in _chosen)
              if (deliveryZonesById[id] case final zone?)
                InputChip(label: OxroText('${zone.name} · ${zone.district}'), onDeleted: _saving ? null : () => _toggle(id, false)),
          ]), gap16,
          Heading('${groups.length} districts · ${matching.length} matching zones', size: 15), gap4,
          const Muted('Select any number of preferred work areas. At least one is needed to go online. Demo catalogue only.'), gap12,
          if (groups.isEmpty) const EmptyPanel(Icons.search_off, 'No zones found', 'Try a different town or district name, or choose All districts.'),
          for (final entry in groups.entries) ...[
            Panel(padding: EdgeInsets.zero, child: ExpansionTile(
              key: ValueKey('${entry.key}|$q|$_district'),
              initiallyExpanded: q.isNotEmpty || _district != null || entry.key == initialDistrict,
              leading: const Icon(Icons.location_city_outlined),
              title: OxroText(entry.key, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: OxroText('${entry.value.length} matching · ${entry.value.where((z) => _chosen.contains(z.id)).length} selected'),
              children: [
                for (final zone in entry.value)
                  CheckboxListTile(
                    key: ValueKey(zone.id), value: _chosen.contains(zone.id),
                    title: OxroText(zone.name), subtitle: OxroText(zone.district),
                    controlAffinity: ListTileControlAffinity.trailing,
                    onChanged: _saving ? null : (checked) => _toggle(zone.id, checked ?? false),
                  ),
              ],
            )), gap8,
          ],
        ])),
      ])),
    );
  }
}
