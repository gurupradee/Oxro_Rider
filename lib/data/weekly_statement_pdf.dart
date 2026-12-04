import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../ui/theme.dart' show Oxro;
import 'models.dart';

/// Read-only export of the immutable saved settlement, never today's balances.
Future<Uint8List> buildWeeklyStatementPdf(WeeklySettlement record) async {
  final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-400.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-700.ttf'));
  final logoBytes = await rootBundle.load(Oxro.logoAsset);
  final logo = pw.MemoryImage(Uint8List.sublistView(logoBytes));
  final pdf = pw.Document(theme: pw.ThemeData.withFont(base: regular, bold: bold));
  final navy = PdfColor.fromInt(0xff002046);
  final orange = PdfColor.fromInt(0xffff781f);
  final amounts = record.amounts;
  final cutoff = walletIst(record.cutoff);
  final period = record.demoClose ? 'Manual demo settlement' : '${dateLabel(cutoff.subtract(const Duration(days: 7)), 'd MMM yyyy')} - ${dateLabel(cutoff.subtract(const Duration(days: 1)), 'd MMM yyyy')}';
  String money(int value) => 'INR ${rupees(value).replaceAll('₹', '')}';
  String description(SettlementEarningLine row) => row.orderId == null ? row.label : '${row.label} (#${row.orderId})';
  final status = switch(record.status) {
    PayoutStatus.paid => 'Marked paid (demo)', PayoutStatus.pending => 'Pending', PayoutStatus.failed => 'Failed', PayoutStatus.noPayout => 'No bank payout',
  };
  pw.Widget line(String label, String value, {bool emphasis = false}) => pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 6), child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
    pw.Expanded(child: pw.Text(label)), pw.SizedBox(width: 12), pw.Flexible(child: pw.Text(value, textAlign: pw.TextAlign.right, style: pw.TextStyle(fontWeight: emphasis ? pw.FontWeight.bold : pw.FontWeight.normal))),
  ]));
  pdf.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(36),
    maxPages: 200,
    header: (_) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 12),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Row(children: [
            pw.Image(logo, width: 26, height: 26),
            pw.SizedBox(width: 8),
            pw.Text(Oxro.appName, style: pw.TextStyle(
              fontSize: 18, color: navy, fontWeight: pw.FontWeight.bold,
            )),
          ]),
          pw.Text('DEMO STATEMENT', style: pw.TextStyle(
            color: orange, fontWeight: pw.FontWeight.bold,
          )),
        ],
      ),
    ),
    footer: (context) => pw.Container(padding: const pw.EdgeInsets.only(top: 10), decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300))), child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Text('Local demo record - not a bank receipt', style: const pw.TextStyle(fontSize: 9)), pw.Text('Page ${context.pageNumber} of ${context.pagesCount}', style: const pw.TextStyle(fontSize: 9))])),
    build: (_) => [
      pw.Text('Weekly payout statement', style: pw.TextStyle(fontSize: 24, color: navy, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 8), pw.Text(period),
      pw.SizedBox(height: 12),
      line('Settlement reference (UTC)', record.id),
      line('Cutoff (IST)', dateLabel(cutoff, 'd MMM yyyy, h:mm a')),
      line('Status', status),
      line('Saved destination', record.destination),
      if (record.paidAt case final paidAt?) line('Marked paid (IST)', dateLabel(walletIst(paidAt), 'd MMM yyyy, h:mm a')),
      pw.SizedBox(height: 12),
      pw.Container(color: PdfColors.grey100, padding: const pw.EdgeInsets.all(14), child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        line('Gross earnings', money(amounts.earnings)),
        line('COD cash offset', money(-amounts.cashOffset)),
        line('Other adjustments', money(-amounts.adjustmentOffset)),
        pw.Divider(color: PdfColors.grey400),
        line('Net scheduled payout', money(amounts.payout), emphasis: true),
        line('Marked paid to bank', money(record.status == PayoutStatus.paid ? amounts.payout : 0)),
        if (amounts.cashCarried > 0) line('COD carried forward', money(amounts.cashCarried)),
        if (amounts.adjustmentsCarried > 0) line('Adjustments carried forward', money(amounts.adjustmentsCarried)),
      ])),
      pw.SizedBox(height: 20),
      pw.Text('Recorded order & credit breakdown', style: pw.TextStyle(fontSize: 16, color: navy, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 8),
      if (record.earningsLines.isEmpty) pw.Text('No itemised earning lines were saved for this settlement.') else
        pw.TableHelper.fromTextArray(headers: const ['Description / reference', 'Date (IST)', 'Amount'], data: [
          for (final row in record.earningsLines) [ description(row), row.at == null ? '-' : dateLabel(walletIst(row.at!), 'd MMM yyyy'), money(row.amount) ],
        ], headerDecoration: pw.BoxDecoration(color: navy), headerStyle: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 10), cellStyle: const pw.TextStyle(fontSize: 10), cellAlignment: pw.Alignment.centerLeft, cellAlignments: const {2: pw.Alignment.centerRight}, columnWidths: const {0: pw.FlexColumnWidth(3), 1: pw.FlexColumnWidth(1.5), 2: pw.FlexColumnWidth(1.5)}, border: pw.TableBorder.all(color: PdfColors.grey300, width: .5)),
      pw.SizedBox(height: 12), pw.Text('This statement reflects saved local demo settlement records only. It does not confirm a real transfer, invoice, or tax document.', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
    ],
  ));
  return pdf.save();
}
