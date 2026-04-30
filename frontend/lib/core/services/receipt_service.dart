import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../providers/app_state.dart';

class ReceiptService {
  static Future<void> downloadReceipt(BuildContext context, AppPayment payment) async {
    final pdf = pw.Document();

    final dateStr = '${payment.date.day.toString().padLeft(2, '0')}/'
        '${payment.date.month.toString().padLeft(2, '0')}/'
        '${payment.date.year}';

    final timeStr = '${payment.date.hour.toString().padLeft(2, '0')}:'
        '${payment.date.minute.toString().padLeft(2, '0')}';

    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(32),
      build: (pw.Context ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Header
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('NyumbaHub',
                    style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#1B5E20'))),
                pw.Text('Property & Rental Management',
                    style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
              ]),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text('PAYMENT RECEIPT',
                    style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700)),
                pw.Text('Ref: ${payment.id}',
                    style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
              ]),
            ],
          ),
          pw.Divider(color: PdfColor.fromHex('#1B5E20'), thickness: 1.5),
          pw.SizedBox(height: 12),

          // Status badge
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#E8F5E9'),
              borderRadius: pw.BorderRadius.circular(20),
              border: pw.Border.all(color: PdfColor.fromHex('#1B5E20'), width: 0.5),
            ),
            child: pw.Row(children: [
              pw.Text('✓  PAYMENT CONFIRMED',
                  style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#1B5E20'))),
            ]),
          ),
          pw.SizedBox(height: 20),

          // Amount
          pw.Center(
            child: pw.Column(children: [
              pw.Text('Amount Paid', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
              pw.SizedBox(height: 4),
              pw.Text('UGX ${_fmt(payment.amount)}',
                  style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#1B5E20'))),
            ]),
          ),
          pw.SizedBox(height: 20),
          pw.Divider(color: PdfColors.grey300),
          pw.SizedBox(height: 12),

          // Details table
          _row('Tenant',         payment.tenantName),
          _row('Unit',           payment.unitName),
          _row('Payment Method', payment.method),
          _row('Date',           '$dateStr at $timeStr'),
          _row('Status',         payment.status),
          pw.SizedBox(height: 20),
          pw.Divider(color: PdfColors.grey300),
          pw.SizedBox(height: 12),

          // Footer
          pw.Center(
            child: pw.Column(children: [
              pw.Text('Thank you for your payment!',
                  style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold,
                      color: PdfColors.grey700)),
              pw.SizedBox(height: 4),
              pw.Text('This is a computer-generated receipt and requires no signature.',
                  style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
              pw.SizedBox(height: 4),
              pw.Text('NyumbaHub · Kampala, Uganda',
                  style: pw.TextStyle(fontSize: 8, color: PdfColors.grey400)),
            ]),
          ),
        ],
      ),
    ));

    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: 'Receipt_${payment.id}_$dateStr.pdf',
    );
  }

  static pw.Widget _row(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label, style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
            pw.Text(value, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      );

  static String _fmt(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}
