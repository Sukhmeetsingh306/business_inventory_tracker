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
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),

        /// 🔹 FOOTER
        footer: (context) {
          return pw.Column(
            children: [
              pw.Divider(),

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Invoice from Inventory Manager',
                    style: _text(size: 8, color: PdfColors.grey700),
                  ),

                  pw.Text(
                    'Page ${context.pageNumber} of ${context.pagesCount}',
                    style: _text(size: 8),
                  ),
                ],
              ),
            ],
          );
        },

        /// 🔹 BODY
        build: (context) => [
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

          /// 🔥 TERMS + SIGNATURE
          _buildTermsAndSignature(user),

          pw.SizedBox(height: 15),

          /// 🔥 THANK YOU
          pw.Center(
            child: pw.Text(
              "Thanks for Your Business",
              style: _text(size: 10, bold: true),
            ),
          ),
        ],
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
      width: double.infinity,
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
        3: const pw.FixedColumnWidth(60),
        4: const pw.FixedColumnWidth(50),
        5: const pw.FixedColumnWidth(55),
        6: const pw.FixedColumnWidth(40),
        7: const pw.FixedColumnWidth(55),
        8: const pw.FixedColumnWidth(70),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _cell("S.No"),
            _cell("Item"),
            _cell("Qty"),
            _cell("Rate"),
            _cell('CGST%'),
            _cell('CGST Amt'),
            _cell('SGST%'),
            _cell('SGST Amt'),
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
              _cell("Rs.${item.rate}"),
              _cell('${item.cgstRate.toStringAsFixed(1)}%'),
              _cell(
                'Rs.${item.cgstAmount.toStringAsFixed(2)}',
              ), //    Changed ₹ to Rs.
              _cell('${item.sgstRate.toStringAsFixed(1)}%'),
              _cell('Rs.${item.sgstAmount.toStringAsFixed(2)}'), //    Changed ₹
              _cell("Rs.${item.returnAmount.toStringAsFixed(2)}"),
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
  /// 🔹 TOTALS
  static pw.Widget _buildTotals(SaleReturnModelApi data) {
    double totalBase = 0;
    double totalCgst = 0;
    double totalSgst = 0;
    double total = 0;

    for (var item in data.items) {
      totalBase += item.baseAmount;
      totalCgst += item.cgstAmount;
      totalSgst += item.sgstAmount;
      total += item.returnAmount;
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
      ),
      child: pw.Column(
        children: [
          _row("Return Value (Excl. GST)", totalBase),

          _row("CGST", totalCgst),

          _row("SGST", totalSgst),

          _row("Total Return Value", total),

          _row("Adjusted Against Dues", data.adjustedAgainstDue),

          pw.Divider(thickness: 1.2),

          _row("Net Refund Amount", data.refundAmount, bold: true),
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
  /// 🔹 TERMS + SIGNATURE TABLE
  static pw.Widget _buildTermsAndSignature(dynamic user) {
    final terms = [
      "Goods once returned will not be re-issued.",
      "Refund processed as per company policy.",
      "Subject to jurisdiction.",
    ];

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      columnWidths: {
        0: const pw.FlexColumnWidth(1),
        1: const pw.FlexColumnWidth(1),
      },
      children: [
        /// HEADER
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _cellHeader("Terms & Conditions"),
            _cellHeader("Authorized Signature"),
          ],
        ),

        /// CONTENT
        pw.TableRow(
          children: [
            /// TERMS
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: terms
                    .map(
                      (e) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 4),
                        child: pw.Text(e, style: _text(size: 8)),
                      ),
                    )
                    .toList(),
              ),
            ),

            /// SIGNATURE
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text("For ${user.companyName}", style: _text(size: 10)),

                  pw.SizedBox(height: 35),

                  pw.Text(
                    "Authorized Signatory",
                    style: _text(size: 10, bold: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
