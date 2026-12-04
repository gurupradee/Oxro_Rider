import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb, Uint8List;
import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../data/demo_catalog.dart';
import '../../data/delivery_zones.dart';
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/rider_avatar.dart';
import '../../ui/theme.dart';

class DigitalPartnerIdScreen extends StatefulWidget {
  const DigitalPartnerIdScreen({super.key, required this.controller});
  final PartnerController controller;

  @override
  State<DigitalPartnerIdScreen> createState() => _DigitalPartnerIdScreenState();
}

class _DigitalPartnerIdScreenState extends State<DigitalPartnerIdScreen> {
  final _cardKey = GlobalKey();
  bool _exporting = false;
  bool _downloading = false;

  Future<void> _exportCard({required bool asPdf}) async {
    if (_exporting) return;
    // Ensure the entire card is painted even if the user scrolled to the buttons.
    final cardContext = _cardKey.currentContext;
    if (cardContext == null) return;
    setState(() {
      _exporting = true;
      _downloading = asPdf;
    });
    ui.Image? image;
    try {
      await Scrollable.ensureVisible(cardContext, alignment: .05);
      if (!mounted) return;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary = _cardKey.currentContext?.findRenderObject();
      if (boundary is! RenderRepaintBoundary) {
        throw StateError('Card is not ready');
      }
      final origin = boundary.localToGlobal(Offset.zero) & boundary.size;
      image = await boundary.toImage(pixelRatio: 3);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) throw StateError('Card export failed');
      final bytes = png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
      if (!mounted) return;
      if (asPdf) {
        final pdfBytes = await _buildCardPdf(bytes);
        if (!mounted) return;
        final saved = await FilePicker.platform.saveFile(
          dialogTitle: 'Save OXRO Rider ID',
          fileName: 'OXRO-Rider-ID.pdf',
          type: FileType.custom,
          allowedExtensions: const ['pdf'],
          bytes: pdfBytes,
        );
        if (!mounted) return;
        // Web triggers a browser download and can return null even on success.
        if (kIsWeb) {
          notice(context, 'PDF download requested. Check your browser downloads.');
        } else if (saved != null) {
          notice(context, 'Partner ID PDF saved.');
        }
      } else {
        await Share.shareXFiles([
          XFile.fromData(bytes, mimeType: 'image/png'),
        ], fileNameOverrides: ['OXRO-Rider-ID.png'], sharePositionOrigin: origin);
      }
    } catch (_) {
      if (mounted) {
        notice(context, asPdf ? 'Could not save the PDF. Please try again.' : 'Could not share the card. Please try again.');
      }
    } finally {
      image?.dispose();
      if (mounted) {
        setState(() {
          _exporting = false;
          _downloading = false;
        });
      }
    }
  }

  Future<Uint8List> _buildCardPdf(Uint8List png) async {
    final pdf = pw.Document();
    final card = pw.MemoryImage(png);
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(24),
      build: (_) => pw.Center(
        child: pw.Image(card, fit: pw.BoxFit.contain),
      ),
    ));
    return pdf.save();
  }

  Widget _field(String title, String value, {double size = 16}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Muted(title, color: Oxro.paleBlue), gap4,
      Heading(value, color: Colors.white, size: size),
    ],
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final setup = widget.controller.snapshot!.riderSetup;
      final name = setup.name.trim().isEmpty ? demoRider : setup.name.trim();
      final zone = setup.deliveryZones.isEmpty ? 'Not selected' : deliveryZoneSummary(setup.deliveryZones);
      return Scaffold(
        appBar: AppBar(title: const OxroText('Digital Partner ID')),
        body: SafeArea(top: false, child: PageList(children: [
          const Heading('Your partner identity', size: 23), gap8,
          const Muted('View, download or share your rider ID.'), gap16,
          Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: RepaintBoundary(key: _cardKey, child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xff133b69), Oxro.navy, Color(0xff06162b)]),
              ),
              child: Stack(children: [
                Positioned(top: -85, right: -95, child: Container(width: 240, height: 240, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: .08), width: 32)))),
                Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Row(children: [
                    BrandLogo(), SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Heading(Oxro.appName, color: Colors.white, size: 25),
                      Muted('PARTNER IDENTITY', color: Oxro.paleBlue, size: 10),
                    ])),
                  ]),
                  const Divider(color: Color(0xff395475), height: 30),
                  Center(child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Oxro.orange, Oxro.paleBlue])), child: RiderAvatar(setup.avatarPhoto, size: 106))),
                  gap12, Heading(name, size: 23, color: Colors.white, align: TextAlign.center), gap4,
                  const Muted('DELIVERY PARTNER', color: Oxro.paleBlue, align: TextAlign.center), gap16,
                  Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .09), borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white.withValues(alpha: .12))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _field('PARTNER ID', demoRiderId, size: 20),
                    const Divider(color: Color(0xff395475), height: 26),
                    _field('DELIVERY ZONES', zone), gap12,
                    _field('VEHICLE', setup.vehicle.label),
                  ])),
                  const Divider(color: Color(0xff395475), height: 30),
                  const Muted('Verification pending · Not proof of identity', color: Oxro.paleBlue, size: 10, align: TextAlign.center),
                ])),
              ]),
            )),
          )), gap16,
          FilledButton.icon(
            onPressed: _exporting ? null : () => _exportCard(asPdf: true),
            icon: _exporting && _downloading ? const SizedBox.square(dimension: 17, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download_rounded),
            label: OxroText(_exporting && _downloading ? 'Preparing PDF…' : 'Download ID PDF'),
          ), gap8,
          OutlinedButton.icon(
            onPressed: _exporting ? null : () => _exportCard(asPdf: false),
            icon: _exporting && !_downloading ? const SizedBox.square(dimension: 17, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.ios_share),
            label: OxroText(_exporting && !_downloading ? 'Preparing card…' : 'Share ID image'),
          ), gap12,
          const Muted('Your card uses locally saved profile details. A unique issued ID and verification require backend activation. Phone, bank and document details are excluded from exports.', size: 12, align: TextAlign.center),
        ])),
      );
    },
  );
}
