import 'dart:typed_data';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../api/model/sale_return_model_api.dart';

class ReturnInvoicePrinter {
  static pw.Font? _regularFont;
  static pw.Font? _boldFont;

  static Future<void> _loadFonts() async {
    _regularFont ??= await PdfGoogleFonts.interRegular();
    _boldFont ??= await PdfGoogleFonts.interBold();
  }

  static pw.TextStyle _text({
    double size = 10,
    bool bold = false,
    PdfColor? color,
  }) {
    return pw.TextStyle(
      font: bold ? _boldFont : _regularFont,
      fontSize: size,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: color,
    );
  }

  static Future<void> print(SaleReturnModelApi data, dynamic user) async {
    await _loadFonts();

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        margin: const pw.EdgeInsets.all(20),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              /// 🔥 HEADER
              _buildHeader(data, user),

              pw.SizedBox(height: 15),

              /// 🔥 BUSINESS + CUSTOMER
              _buildDetailsTable(data, user),

              pw.SizedBox(height: 15),

              /// 🔥 RETURN INFO
              _buildReturnInfo(data),

              pw.SizedBox(height: 15),

              /// 🔥 ITEMS TABLE
              _buildItemsTable(data),

              pw.SizedBox(height: 15),

              /// 🔥 TOTALS
              _buildTotals(data),

              pw.SizedBox(height: 15),

              /// 🔥 TERMS
              _buildTerms(),

              pw.SizedBox(height: 20),

              /// 🔥 SIGNATURE
              _buildSignature(user),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  /// 🔹 HEADER
  static pw.Widget _buildHeader(SaleReturnModelApi data, dynamic user) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(user.companyName ?? "", style: _text(size: 18, bold: true)),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text("RETURN INVOICE", style: _text(size: 12, bold: true)),
            pw.Text("CR No: ${data.returnInvoiceNo}"),
            pw.Text("Against Invoice: ${data.originalInvoiceNo}"),
          ],
        ),
      ],
    );
  }

  /// 🔹 DETAILS TABLE
  static pw.Widget _buildDetailsTable(SaleReturnModelApi data, dynamic user) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [_cellHeader("Bill From"), _cellHeader("Return From")],
        ),
        pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(user.companyName ?? "", style: _text(bold: true)),
                  if (data.businessAddress != null)
                    pw.Text(data.businessAddress!, style: _text(size: 9)),
                  if (data.gstin != null)
                    pw.Text("GSTIN: ${data.gstin}", style: _text(size: 9)),
                ],
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(data.customerName, style: _text(bold: true)),
                  if (data.customerPhone != null)
                    pw.Text(
                      "Phone: ${data.customerPhone}",
                      style: _text(size: 9),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _cellHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text, style: _text(bold: true)),
    );
  }

  /// 🔹 RETURN INFO
  static pw.Widget _buildReturnInfo(SaleReturnModelApi data) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text("Refund Type: ${data.refundType}"),
          if (data.refundMethod != null)
            pw.Text("Method: ${data.refundMethod}"),
          pw.Text("Status: ${data.refundStatus}"),
        ],
      ),
    );
  }

  /// 🔹 ITEMS TABLE
  static pw.Widget _buildItemsTable(SaleReturnModelApi data) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      columnWidths: {
        0: const pw.FixedColumnWidth(30),
        1: const pw.FlexColumnWidth(),
        2: const pw.FixedColumnWidth(50),
        3: const pw.FixedColumnWidth(50),
        4: const pw.FixedColumnWidth(60),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _cell("S.No"),
            _cell("Item"),
            _cell("Qty"),
            _cell("Rate"),
            _cell("Amount"),
          ],
        ),
        ...data.items.asMap().entries.map((e) {
          final i = e.key;
          final item = e.value;

          return pw.TableRow(
            children: [
              _cell("${i + 1}"),
              _cell(item.description, align: pw.TextAlign.left),
              _cell(item.quantity.toString()),
              _cell("₹${item.rate}"),
              _cell("₹${item.returnAmount}"),
            ],
          );
        }),
      ],
    );
  }

  static pw.Widget _cell(
    String text, {
    pw.TextAlign align = pw.TextAlign.center,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text, textAlign: align, style: _text(size: 9)),
    );
  }

  /// 🔹 TOTALS
  static pw.Widget _buildTotals(SaleReturnModelApi data) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
      ),
      child: pw.Column(
        children: [
          _row("Total Return", data.totalReturnAmount),
          _row("Adjusted", data.adjustedAgainstDue),
          _row("Refund", data.refundAmount, bold: true),
        ],
      ),
    );
  }

  static pw.Widget _row(String label, double value, {bool bold = false}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: _text(bold: bold)),
        pw.Text("₹${value.toStringAsFixed(2)}", style: _text(bold: bold)),
      ],
    );
  }

  /// 🔹 TERMS
  static pw.Widget _buildTerms() {
    final terms = [
      "Goods once returned will not be re-issued.",
      "Refund processed as per company policy.",
      "Subject to jurisdiction.",
    ];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: terms.map((e) => pw.Text(e, style: _text(size: 8))).toList(),
    );
  }

  /// 🔹 SIGNATURE
  static pw.Widget _buildSignature(dynamic user) {
    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Column(
        children: [
          pw.Text("For ${user.companyName}"),
          pw.SizedBox(height: 30),
          pw.Text("Authorized Signatory", style: _text(bold: true)),
        ],
      ),
    );
  }
}
