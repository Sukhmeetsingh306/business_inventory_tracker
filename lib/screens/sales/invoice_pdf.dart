import 'dart:typed_data';
import 'package:flutter/rendering.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

import 'package:printing/printing.dart';
import 'package:business_inventory_app/api/model/sales_model_api.dart';

class InvoicePdfGenerator {
  static pw.Font? _regularFont;
  static pw.Font? _boldFont;

  static Future<void> _loadFonts() async {
    if (_regularFont == null || _boldFont == null) {
      _regularFont = await PdfGoogleFonts.interRegular();
      _boldFont = await PdfGoogleFonts.interBold();
    }
  }

  /// Generate and PRINT invoice
  static Future<void> generateAndPrintInvoice(SaleModelApi sale) async {
    await _loadFonts();
    final pdfBytes = await _generatePdfBytes(sale);

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'Invoice_${sale.invoiceNo}.pdf',
    );
  }

  /// Generate and SHARE invoice
  static Future<void> generateAndShareInvoice(SaleModelApi sale) async {
    await _loadFonts();
    final pdfBytes = await _generatePdfBytes(sale);

    // ✅ Use Printing.sharePdf - works on all platforms
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'Invoice_${sale.invoiceNo}.pdf',
    );
  }

  /// Generate PDF bytes (shared between print and share)
  static Future<Uint8List> _generatePdfBytes(SaleModelApi sale) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(20),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildHeader(sale),
              pw.SizedBox(height: 20),
              _buildBusinessDetails(sale),
              pw.Divider(thickness: 1.5),
              pw.SizedBox(height: 10),
              _buildInvoiceDetailsRow(sale),
              pw.SizedBox(height: 15),
              pw.Container(
                padding: pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(flex: 1, child: _buildDealerDetail(sale)),
                    pw.SizedBox(width: 20),
                    pw.Expanded(flex: 1, child: _buildCustomerDetails(sale)),
                  ],
                ),
              ),

              pw.SizedBox(height: 15),
              _buildItemsTable(sale),
              pw.SizedBox(height: 15),
              _buildTotals(sale),
              pw.SizedBox(height: 15),
              _buildAmountInWords(sale),
              pw.SizedBox(height: 15),
              _buildTaxSummary(sale),
              pw.SizedBox(height: 15),
              if (sale.bankDetails != null) _buildBankDetails(sale),
              pw.SizedBox(height: 15),
              if (sale.termsAndConditions != null)
                _buildTermsAndConditions(sale),
              pw.Spacer(),
              _buildSignature(sale),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  // ✅ Helper to create text style
  static pw.TextStyle _getTextStyle({
    double fontSize = 10,
    pw.FontWeight fontWeight = pw.FontWeight.normal,
    PdfColor? color,
  }) {
    return pw.TextStyle(
      font: fontWeight == pw.FontWeight.bold ? _boldFont : _regularFont,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
  }

  // Example:
  static pw.Widget _buildHeader(SaleModelApi sale) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Container(
          padding: pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: PdfColors.blue900,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Text(
            sale.businessName.substring(0, 3).toUpperCase(),
            style: _getTextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
          ),
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'TAX INVOICE',
              style: _getTextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Duplicate Copy',
              style: _getTextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildBusinessDetails(SaleModelApi sale) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          sale.businessName,
          style: _getTextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        if (sale.businessAddress != null) ...[
          pw.SizedBox(height: 2),
          pw.Text(sale.businessAddress!, style: _getTextStyle(fontSize: 10)),
        ],
        if (sale.gstin != null) ...[
          pw.SizedBox(height: 2),
          pw.Text('GSTIN: ${sale.gstin}', style: _getTextStyle(fontSize: 10)),
        ],
      ],
    );
  }

  static pw.Widget _buildInvoiceDetailsRow(SaleModelApi sale) {
    return pw.Row(
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildInfoRow('Invoice No', sale.invoiceNo ?? ''),
              pw.SizedBox(height: 4),
              _buildInfoRow(
                'Dated',
                sale.invoiceDate != null
                    ? '${sale.invoiceDate!.day.toString().padLeft(2, '0')}-${sale.invoiceDate!.month.toString().padLeft(2, '0')}-${sale.invoiceDate!.year}'
                    : '',
              ),
            ],
          ),
        ),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildInfoRow('Place of Supply', sale.placeOfSupply!),
              pw.SizedBox(height: 4),
              _buildInfoRow('Reverse Charge', sale.reverseCharge),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildInfoRow(String label, String value) {
    return pw.Row(
      children: [
        pw.Text(
          '$label: ',
          style: _getTextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.Text(
          value,
          style: _getTextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }

  static pw.Widget _buildDealerDetail(SaleModelApi sale) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Billed From:',
          style: _getTextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.Text(sale.businessName, style: _getTextStyle(fontSize: 10)),
        if (sale.businessAddress != null) ...[
          pw.SizedBox(height: 2),
          pw.Text(sale.businessAddress!, style: _getTextStyle(fontSize: 9)),
        ],
        if (sale.partyPAN != null) ...[
          pw.SizedBox(height: 2),
          pw.Text('PAN: ${sale.partyPAN}', style: _getTextStyle(fontSize: 9)),
        ],
        if (sale.gstin != null) ...[
          pw.SizedBox(height: 2),
          pw.Text('GSTIN: ${sale.gstin}', style: _getTextStyle(fontSize: 9)),
        ],
      ],
    );
  }

  static pw.Widget _buildCustomerDetails(SaleModelApi sale) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Billed to:',
          style: _getTextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.Text(sale.billedTo, style: _getTextStyle(fontSize: 10)),
        if (sale.customerAddress != null) ...[
          pw.SizedBox(height: 2),
          pw.Text(sale.customerAddress!, style: _getTextStyle(fontSize: 9)),
        ],
        if (sale.customerPhone != null) ...[
          pw.SizedBox(height: 2),
          pw.Text(
            'Ph: ${sale.customerPhone}',
            style: _getTextStyle(fontSize: 9),
          ),
        ],
        if (sale.customerGSTIN != null) ...[
          pw.SizedBox(height: 2),
          pw.Text(
            'GSTIN: ${sale.customerGSTIN}',
            style: _getTextStyle(fontSize: 9),
          ),
        ],
      ],
    );
  }

  static pw.Widget _buildItemsTable(SaleModelApi sale) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      columnWidths: {
        0: pw.FixedColumnWidth(30),
        1: pw.FlexColumnWidth(3),
        2: pw.FixedColumnWidth(40),
        3: pw.FixedColumnWidth(40),
        4: pw.FixedColumnWidth(50),
        5: pw.FixedColumnWidth(35),
        6: pw.FixedColumnWidth(50),
        7: pw.FixedColumnWidth(35),
        8: pw.FixedColumnWidth(50),
        9: pw.FixedColumnWidth(60),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _buildTableHeader('S.N.'),
            _buildTableHeader('Description'),
            _buildTableHeader('HSN/SAC'),
            _buildTableHeader('Qty'),
            _buildTableHeader('Rate'),
            _buildTableHeader('CGST%'),
            _buildTableHeader('CGST Amt'),
            _buildTableHeader('SGST%'),
            _buildTableHeader('SGST Amt'),
            _buildTableHeader('Amount'),
          ],
        ),
        ...sale.items.map((item) {
          return pw.TableRow(
            children: [
              _buildTableCell(item.srNo.toString()),
              _buildTableCell(item.description, align: pw.TextAlign.left),
              _buildTableCell(item.hsnSacCode ?? ''),
              _buildTableCell(
                '${item.quantity.toStringAsFixed(item.quantity == item.quantity.toInt() ? 0 : 2)} ${item.unit}',
              ),
              _buildTableCell(
                'Rs.${item.costRate.toStringAsFixed(2)}',
              ), // ✅ Changed ₹ to Rs.
              _buildTableCell('${item.cgstRate.toStringAsFixed(1)}%'),
              _buildTableCell(
                'Rs.${item.cgstAmount.toStringAsFixed(2)}',
              ), // ✅ Changed ₹ to Rs.
              _buildTableCell('${item.sgstRate.toStringAsFixed(1)}%'),
              _buildTableCell(
                'Rs.${item.sgstAmount.toStringAsFixed(2)}',
              ), // ✅ Changed ₹ to Rs.
              _buildTableCell(
                'Rs.${item.amount.toStringAsFixed(2)}',
              ), // ✅ Changed ₹ to Rs.
            ],
          );
        }).toList(),
      ],
    );
  }

  static pw.Widget _buildTableHeader(String text) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: _getTextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget _buildTableCell(
    String text, {
    pw.TextAlign align = pw.TextAlign.center,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(4),
      child: pw.Text(text, textAlign: align, style: _getTextStyle(fontSize: 8)),
    );
  }

  static pw.Widget _buildTotals(SaleModelApi sale) {
    return pw.Container(
      padding: pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        children: [
          _buildTotalRow('Subtotal', sale.subtotal),
          pw.SizedBox(height: 4),
          _buildTotalRow('CGST', sale.totalCGST),
          pw.SizedBox(height: 4),
          _buildTotalRow('SGST', sale.totalSGST),
          pw.Divider(thickness: 1),
          _buildTotalRow('Grand Total', sale.grandTotal, isBold: true),
        ],
      ),
    );
  }

  static pw.Widget _buildTotalRow(
    String label,
    double amount, {
    bool isBold = false,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: _getTextStyle(
            fontSize: isBold ? 11 : 10,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
        pw.Text(
          'Rs. ${amount.toStringAsFixed(2)}', // ✅ Changed ₹ to Rs.
          style: _getTextStyle(
            fontSize: isBold ? 11 : 10,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildAmountInWords(SaleModelApi sale) {
    return pw.Container(
      padding: pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(
        'Rupees ${sale.amountInWords}',
        style: _getTextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget _buildTaxSummary(SaleModelApi sale) {
    return pw.Container(
      padding: pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Tax Summary',
            style: _getTextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'HSN/SAC: ${sale.items.first.hsnSacCode ?? "N/A"}',
                style: _getTextStyle(fontSize: 9),
              ),
              pw.Text(
                'Tax Rate: ${sale.totalGST > 0 ? (sale.items.first.cgstRate + sale.items.first.sgstRate).toStringAsFixed(0) : "0"}%',
                style: _getTextStyle(fontSize: 9),
              ),
              pw.Text(
                'Total Tax: Rs.${sale.totalGST.toStringAsFixed(2)}', // ✅ Changed ₹ to Rs.
                style: _getTextStyle(fontSize: 9),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildBankDetails(SaleModelApi sale) {
    final bank = sale.bankDetails!;
    return pw.Container(
      padding: pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Bank Details:',
            style: _getTextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Bank: ${bank['bankName'] ?? ""}',
            style: _getTextStyle(fontSize: 9),
          ),
          pw.Text(
            'Branch: ${bank['bankBranch'] ?? ""}',
            style: _getTextStyle(fontSize: 9),
          ),
          pw.Text(
            'A/c No: ${bank['accountNumber'] ?? ""}',
            style: _getTextStyle(fontSize: 9),
          ),
          pw.Text(
            'IFSC: ${bank['ifscCode'] ?? ""}',
            style: _getTextStyle(fontSize: 9),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildTermsAndConditions(SaleModelApi sale) {
    return pw.Container(
      padding: pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Terms & Conditions:',
            style: _getTextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          ...sale.termsAndConditions!.map(
            (term) => pw.Padding(
              padding: pw.EdgeInsets.only(bottom: 2),
              child: pw.Text(term, style: _getTextStyle(fontSize: 8)),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSignature(SaleModelApi sale) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'for ${sale.businessName}',
              style: _getTextStyle(fontSize: 9),
            ),
            pw.SizedBox(height: 30),
            pw.Text(
              sale.authorizedSignatory ?? 'Authorized Signatory',
              style: _getTextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // // ✅ Update share method
  // static Future<void> generateAndShareInvoice(SaleModelApi sale) async {
  //   await _loadFonts(); // ✅ Load fonts first

  //   final pdf = await _generatePdfDocument(sale);
  //   final pdfBytes = await pdf.save();

  //   if (kIsWeb) {
  //     await Printing.sharePdf(
  //       bytes: pdfBytes,
  //       filename: 'Invoice_${sale.invoiceNo}.pdf',
  //     );
  //   } else {
  //     final output = await getTemporaryDirectory();
  //     final fileName =
  //         'Invoice_${sale.invoiceNo}_${DateTime.now().millisecondsSinceEpoch}.pdf';
  //     final file = File('${output.path}/$fileName');

  //     await file.writeAsBytes(pdfBytes);

  //     final params = ShareParams(
  //       text:
  //           'Please find attached invoice #${sale.invoiceNo} for ${sale.billedTo}.\n\nTotal Amount: ₹${sale.grandTotal.toStringAsFixed(2)}\nPayment Status: ${sale.paymentStatus}',
  //       subject: 'Invoice #${sale.invoiceNo}',
  //       files: [XFile(file.path)],
  //     );

  //     final result = await SharePlus.instance.share(params);

  //     if (result.status == ShareResultStatus.success) {
  //       //   print('Thank you for sharing the picture!');
  //     }
  //   }
  // }

  // static Future<pw.Document> _generatePdfDocument(SaleModelApi sale) async {
  //   final pdf = pw.Document();

  //   pdf.addPage(
  //     pw.Page(
  //       pageFormat: PdfPageFormat.a4,
  //       margin: pw.EdgeInsets.all(20),
  //       build: (pw.Context context) {
  //         return pw.Column(
  //           crossAxisAlignment: pw.CrossAxisAlignment.start,
  //           children: [
  //             _buildHeader(sale),
  //             pw.SizedBox(height: 20),
  //             _buildBusinessDetails(sale),
  //             pw.Divider(thickness: 1.5),
  //             pw.SizedBox(height: 10),
  //             _buildInvoiceDetailsRow(sale),
  //             pw.SizedBox(height: 15),
  //             _buildCustomerDetails(sale),
  //             pw.SizedBox(height: 15),
  //             _buildItemsTable(sale),
  //             pw.SizedBox(height: 15),
  //             _buildTotals(sale),
  //             pw.SizedBox(height: 15),
  //             _buildAmountInWords(sale),
  //             pw.SizedBox(height: 15),
  //             _buildTaxSummary(sale),
  //             pw.SizedBox(height: 15),
  //             if (sale.bankDetails != null) _buildBankDetails(sale),
  //             pw.SizedBox(height: 15),
  //             if (sale.termsAndConditions != null)
  //               _buildTermsAndConditions(sale),
  //             pw.Spacer(),
  //             _buildSignature(sale),
  //           ],
  //         );
  //       },
  //     ),
  //   );

  //   return pdf;
  // }
}
